import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'pending_last_message_at.dart';
import '../services/app_functions.dart';
import 'package:collection/collection.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show ValueChanged, kIsWeb;
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../utils/resilient_rooms_stream.dart';
import '../utils/reserve_sent_at.dart';
import '../models/app_user.dart';
import '../models/group.dart';
import '../models/group_emoji.dart';
import '../models/standard_emoji.dart';
import '../models/group_invite_link.dart';
import '../models/group_purpose.dart';
import '../models/group_invite_preview.dart';
import '../models/public_plaza.dart';
import '../models/group_join_request.dart';
import '../models/group_profile_card.dart';
import '../models/group_role.dart';
import '../models/image_send_quality.dart';
import '../models/message.dart';
import '../utils/last_message_update.dart';
import '../utils/scheduled_send.dart';
import '../models/message_cursor.dart';
import '../utils/attachment_upload.dart';
import '../utils/image_format.dart';

abstract class GroupRepository {
  /// 広場を作成する。作成者がowner、他のメンバーはmemberとして登録され、
  /// 会話用のお部屋（デフォルトルーム）を1つ自動で作成する。
  Future<Group> createGroup({
    required String name,
    required AppUser owner,
    required List<AppUser> members,
    required bool roomsEnabled,
    GroupPurpose purpose = GroupPurpose.none,
  });

  /// 自分が参加している広場一覧を取得する。
  Stream<List<Group>> watchGroups(String userId);

  /// 広場を1件取得する。メンバーでない場合はFirestoreルールにより
  /// permission-deniedとなる為、その場合はnullを返す
  /// （招待リンクを開いた相手が「既にメンバーかどうか」を判定するのに使う）。
  Future<Group?> getGroup(String groupId);

  /// 広場1件をリアルタイムに購読する（`GroupRoleListPopup`等、開いている間も
  /// `rolePriority`等の変更を反映する必要がある画面で使う、2026-07-29追加）。
  Stream<Group?> watchGroup(String groupId);

  /// [visibleFrom]が非nullなら`sentAt >= visibleFrom`のメッセージだけを
  /// 購読する（新規加入者に加入前のメッセージを見せない設定、2026-10-08追加。
  /// `messageVisibleFrom`参照。firestore.rulesの`list`はクエリ自体にこの絞り込み
  /// が無いと拒否する為、取得系は全て同じ[visibleFrom]を渡す）。
  Stream<List<Message>> watchRoomMessages(
    String groupId,
    String roomId, {
    Timestamp? visibleFrom,
  });

  /// [before]（[watchRoomMessages]のライブ窓、又は前回の続き）より古い
  /// メッセージを最大[limit]件、新しい順に1回だけ取得する（2026-10-06追加、
  /// 件数ベースのページネーション。従来の日単位から変更）。ライブ購読は
  /// せず、過去分は静的なスナップショットのまま。
  Future<List<Message>> loadOlderRoomMessages({
    required String groupId,
    required String roomId,
    required MessageCursor before,
    int limit = kMessagePageSize,
    Timestamp? visibleFrom,
  });

  /// この広場の寄合（テキストチャンネル）一覧を作成順に購読する。[userId]は
  /// 呼び出し元本人のuserId（firestore.rulesの`list`操作は、クエリ自体に
  /// ルールと同じ条件の`where`句が無いと「結果に含まれ得る全ドキュメントが
  /// ルールを満たすと証明出来ない」として要求全体を拒否する為、
  /// クエリ側にも`memberIds`のarray-contains条件を付ける必要がある）。
  Stream<List<Room>> watchRooms({
    required String groupId,
    required String userId,
  });

  /// 新しい寄合を作成する（manageRooms権限を持つメンバーのみ、firestore.rulesで強制）。
  /// [isPrivate]がtrueなら内寄合で、[memberIds]に入れた人（作成者を含める）だけが見られる
  /// （2026-12-02追加）。falseの時は広場の全員。
  Future<Room> createRoom({
    required String groupId,
    required String name,
    bool isPrivate = false,
    List<String>? memberIds,
  });

  /// 内寄合の、見られる人を置き換える（manageRooms権限を持つメンバーのみ、2026-12-02追加）。
  /// 広場のメンバーでない人は取り除く。
  Future<void> setRoomMembers({
    required String groupId,
    required String roomId,
    required List<String> memberIds,
  });

  /// 寄合の名前を変更する（manageRooms権限を持つメンバーのみ、
  /// firestore.rulesで強制）。
  Future<void> renameRoom({
    required String groupId,
    required String roomId,
    required String name,
  });

  /// 単一モードの広場を複数モードに切り替える、又は複数モードの広場を
  /// 単一モードに戻す（どちらもmanageRooms権限を持つメンバーのみ、
  /// firestore.rulesで強制）。単一に戻す場合（[enabled] == false）は
  /// 寄合が1つだけの場合に限り許可し、それ以外では[StateError]を投げる
  /// （[requestedBy]必須、全体設定から呼ぶ、2026-07-29追加。以前はtrueへの
  /// 変更しかできなかった）。
  Future<void> setRoomsEnabled({
    required String groupId,
    required bool enabled,
    String? requestedBy,
  });

  /// 寄合を削除する。全メッセージも物理削除する（長・モデレーターのみ、
  /// firestore.rulesで強制）。その広場の最後の1つの寄合は削除出来ない
  /// （[StateError]を投げる）。
  Future<void> deleteRoom({
    required String groupId,
    required String roomId,
    required String requestedBy,
  });

  /// この広場のカスタムロール一覧を作成順に購読する。長のみ持つ全権限は
  /// ロールとは別枠（[Group.ownerId]）で扱う。基準ロール（[GroupRole.isEveryone]）
  /// が必ず1件含まれる。
  Stream<List<GroupRole>> watchRoles(String groupId);

  /// ロールを作成する（`GroupPermission.manageRoles`を持つメンバーのみ、
  /// firestore.rulesで強制）。成功後、広場全体の優先順位（[Group.rolePriority]）の
  /// 最後尾に自動で追加される。
  Future<GroupRole> createRole({
    required String groupId,
    required String name,
    required int? color,
    required Set<String> permissions,
  });

  /// ロールの名前・色・権限を編集する（`GroupPermission.manageRoles`が必要）。
  /// 基準ロール（[GroupRole.isEveryone]）も名前以外は編集出来る（呼び出し側で
  /// 名前欄自体を無効化する）。
  Future<void> updateRole({
    required String groupId,
    required String roleId,
    required String name,
    required int? color,
    required Set<String> permissions,
  });

  /// ロールを削除する（`GroupPermission.manageRoles`が必要）。基準ロールは
  /// 削除出来ない（呼び出し側で削除ボタン自体を無効化する）。このロールを
  /// 付与されていた全メンバーから外し、広場全体・寄合毎の優先順位からも除去する。
  /// [requestedBy]は削除実行者本人のuserId（`rooms`サブコレクションの絞り込み
  /// 無し`.get()`が`list`操作としてfirestore.rulesにpermission-deniedされる
  /// 問題を避けるため必要）。
  Future<void> deleteRole({
    required String groupId,
    required String roleId,
    required String requestedBy,
  });

  /// メンバーにロールを1つ付与する（同時に複数付与可、`GroupPermission.
  /// manageRoles`が必要）。
  Future<void> assignRole({
    required String groupId,
    required String userId,
    required String roleId,
  });

  /// メンバーからロールを1つ外す（`GroupPermission.manageRoles`が必要）。
  Future<void> unassignRole({
    required String groupId,
    required String userId,
    required String roleId,
  });

  /// 参加した人に自動で付けるロールを設定する。[roleId]がnullなら、付けない（2026-12-22。
  /// `GroupPermission.manageRoles`が必要）。基準ロールは指定できない。
  Future<void> setJoinRole({required String groupId, required String? roleId});

  /// 広場全体でのロール優先順位（呼び名の色を決める順序、先頭が最優先）を
  /// 設定する（`GroupPermission.manageRoles`が必要）。基準ロールは含めない。
  Future<void> setRolePriority({
    required String groupId,
    required List<String> roleIds,
  });

  /// 特定の寄合限定でのロール優先順位の上書きを設定する（[roleIds]がnullなら
  /// 上書きを解除し、広場全体の優先順位に戻す。`GroupPermission.manageRoles`が必要）。
  Future<void> setRoomRolePriorityOverride({
    required String groupId,
    required String roomId,
    required List<String>? roleIds,
  });

  /// 寄合一覧（サイドバー）の表示順を設定する（寄合idの並び、
  /// `GroupPermission.manageRooms`が必要、2026-09-08追加）。
  Future<void> setRoomOrder({
    required String groupId,
    required List<String> roomIds,
  });

  /// 談論・内談論の表示順を設定する（談論idの並び、`GroupPermission.manageBoards`が
  /// 必要、2026-12-02追加）。
  Future<void> setBoardOrder({
    required String groupId,
    required List<String> boardIds,
  });

  /// 寄合・談論・お触れを、種別をまたいで1本に並べた順を保存する（項目idの並び、2026-12-02追加）。
  /// 項目idは、寄合はそのid、談論は`board:`＋id、お触れは`notice:`＋id。`itemOrder`に加えて、
  /// 種別ごとの`roomOrder`・`boardOrder`・`noticeOrder`も、同じ並びから導いて一緒に書く
  /// （他の画面がそちらを使う為）。寄合・談論・お触れのどれかの管理権限が必要。
  Future<void> setItemOrder({
    required String groupId,
    required List<String> itemIds,
  });

  /// 「この寄合独自の設定」トグルを切り替える（`GroupPermission.manageRooms`
  /// が必要）。trueの間、この寄合の`rolePriorityOverride`・
  /// `readReceiptsEnabledOverride`・自分の通知オフ上書きが広場全体の設定より
  /// 優先される（2026-07-29追加）。falseに戻しても、保存済みの上書き値は
  /// 消さずそのまま残す（再度trueにした時に復元されるようにする為）。
  Future<void> setRoomCustomSettingsEnabled({
    required String groupId,
    required String roomId,
    required bool enabled,
  });

  /// 特定の寄合限定での既読機能オン/オフの上書きを設定する（[enabled]が
  /// nullなら上書きを解除し、広場全体の設定に戻す。`GroupPermission.
  /// manageReadReceipts`が必要、`Room.customSettingsEnabled`がtrueの間のみ
  /// 効果を持つ、2026-07-29追加）。オフにする場合は、この寄合の既読履歴を
  /// サーバーから削除する（[setReadReceiptsEnabled]と同じ挙動）。
  Future<void> setRoomReadReceiptsEnabledOverride({
    required String groupId,
    required String roomId,
    required bool? enabled,
  });

  /// 特定の寄合限定での「既読は人数のみ表示」の上書きを設定する（[countOnly]が
  /// nullなら解除、`manageReadReceipts`権限、2026-11-14）。既読履歴は消さない。
  Future<void> setRoomReadReceiptsCountOnlyOverride({
    required String groupId,
    required String roomId,
    required bool? countOnly,
  });

  /// 長（オーナー）を別のメンバーに譲渡する（長のみ実行可、firestore.rulesで
  /// 強制）。譲渡後、旧オーナーは通常のメンバーになる。
  Future<void> transferOwnership({
    required String groupId,
    required String newOwnerId,
  });

  /// 広場を丸ごと削除する（長のみ実行可、firestore.rulesで強制）。全ての
  /// 寄合・メッセージ・ロールを物理削除してから広場自体を削除する。他の
  /// 削除系操作（[deleteRoom]等）と同じく猶予期間は設けず、呼び出し側の
  /// 確認ダイアログを経て即時実行する（2026-08-02追加）。参加リクエスト
  /// （`joinRequests`サブコレクション）はfirestore.rulesが物理削除自体を
  /// 常に禁止しているため削除出来ず残るが、親の広場ドキュメントが消えた
  /// 時点でread権限の判定（`hasGroupPermission`のget()）が失敗しどのみち
  /// 誰からも参照できなくなる。
  Future<void> deleteGroup({
    required String groupId,
    required String requestedBy,
  });

  /// [watchRoomMessages]の直近50件に含まれない古い返信先へジャンプする際に
  /// 使う。指定した[messageId]を含む前後合わせて最大[contextSize]*2件を
  /// 1回だけ取得する（購読はしない）。対象メッセージが既に削除済みの場合は
  /// 空を返す（`DirectMessageRepository.getMessagesAround`と同じ設計）。
  Future<List<Message>> getRoomMessagesAround({
    required String groupId,
    required String roomId,
    required String messageId,
    int contextSize = 25,
    Timestamp? visibleFrom,
  });

  /// 語らい検索（`talks_search.dart`）のメッセージ内容検索用に、直近
  /// [limit]件のメッセージを1回だけ取得する（2026-09-12追加、
  /// `DirectMessageRepository.getRecentMessagesForSearch`と同じ設計）。
  Future<List<Message>> getRoomRecentMessagesForSearch({
    required String groupId,
    required String roomId,
    int limit = 200,
    Timestamp? visibleFrom,
  });

  /// 指定した1件のメッセージの最新状態を1回だけ取得する（2026-08-21追加、
  /// `DirectMessageRepository.getMessage`と同じ設計）。[loadOlderRoomMessages]
  /// で読み込んだ過去日はライブ購読しない静的なスナップショットの為、
  /// その中のメッセージへ編集・リアクション等を行った直後にローカル側の
  /// 表示を更新する目的で使う。既に物理削除済み（送信取り消し等）なら
  /// nullを返す。
  Future<Message?> getRoomMessage({
    required String groupId,
    required String roomId,
    required String messageId,
  });

  Future<void> sendRoomMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String content,
    bool silent = false,
    Message? replyTo,
    MessageMentions mentions = MessageMentions.none,
    DateTime? sendAt,
  });

  /// ファイル・画像・動画を添付したメッセージを送信する（技術仕様書5.2参照、
  /// 2026-08-10追加）。[contentType]はfile|image|videoのいずれか。
  /// 拡張子ブロックリスト・容量上限（[kMaxAttachmentSizeBytes]）はUI側でも
  /// 事前に弾くが、`uploadMessageAttachment`側でも再検証する。画像は
  /// WebPへの圧縮を試みる（失敗時は元のまま）。
  Future<void> sendAttachmentMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    bool silent = false,
    Message? replyTo,
    ValueChanged<double>? onProgress,
    String? caption,
    DateTime? sendAt,
    ImageSendQuality quality = ImageSendQuality.standard,
  });

  /// 複数の添付（画像・動画・ファイル、最大[kMaxMultiAttachments]件）を1つの
  /// メッセージ（`contentType: 'multi'`）にまとめて送る（2026-10-16追加）。
  /// 1件でも失敗したら何も送らず、アップロード済み分も削除して例外を投げる。
  Future<void> sendMultiAttachmentMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required List<AttachmentUploadInput> items,
    bool silent = false,
    Message? replyTo,
    ValueChanged<double>? onProgress,
    String? caption,
    DateTime? sendAt,
  });

  /// ぺったん（スタンプ）を送る。既にStorageにアップロード済みの画像を
  /// 参照するだけなので、[sendAttachmentMessage]と異なりバイトデータの
  /// アップロードを伴わない（技術仕様書7.4参照、2026-08-11追加）。
  Future<void> sendStickerMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String stickerId,
    required String stickerName,
    required String stickerUrl,
    bool silent = false,
    Message? replyTo,
    DateTime? sendAt,
  });

  /// カレンダーの予定を追加した際、その寄合に通知メッセージを送る
  /// （2026-09-04追加）。タップすると`showCalendarEventDetailDialog`で
  /// 出欠確認ポップアップを開けるよう[eventId]を持たせる。
  Future<void> sendCalendarEventCreatedMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String eventId,
    required String eventTitle,
  });

  /// 日程調整を開始した際、その寄合に通知メッセージを送る（2026-09-05追加）。
  /// タップすると`showScheduleCoordinationDetailDialog`で投票ダイアログを
  /// 開けるよう[coordinationId]を持たせる。
  Future<void> sendScheduleCoordinationCreatedMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String coordinationId,
    required String coordinationTitle,
  });

  /// 投票を開始した際、その寄合に通知メッセージを送る（2026-09-06追加）。
  /// タップすると`showPollDetailDialog`で投票ダイアログを開けるよう[pollId]を
  /// 持たせる。
  Future<void> sendPollCreatedMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String pollId,
    required String pollQuestion,
  });

  /// 共有ノートを作成した際、その寄合に通知メッセージを送る（2026-09-06
  /// 追加）。タップするとノートの全画面エディタを開けるよう[noteId]を持たせる。
  Future<void> sendNoteCreatedMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String noteId,
    required String noteTitle,
  });

  /// 送信済みテキストメッセージの本文を編集する（本文編集のみ・時間制限なし）。
  Future<void> editRoomMessage({
    required String groupId,
    required String roomId,
    required String messageId,
    required String newContent,
  });

  /// 自分が送ったメッセージを、他のメンバーにも痕跡を残さず完全に削除する
  /// （物理削除）。このメッセージを引用返信している他のメッセージがあれば、
  /// それらのreplyTo系フィールドも同時にクリアする。
  ///
  /// [userId]は取り消す本人。最終メッセージの表示を直す時に、自分が入っている寄合だけを
  /// 調べるために使う（寄合の一覧取得は`memberIds`の絞り込み条件が無いと権限エラーになる）。
  Future<void> unsendRoomMessage({
    required String groupId,
    required String roomId,
    required String messageId,
    required String userId,
  });

  /// 自分のこのメッセージへのリアクションを、呼び出し側が計算済みの
  /// 完全な絵文字リストで上書きする（空リストなら解除。2026-08-05変更、
  /// 以前は単一絵文字の設定/解除だったが、複数の異なる絵文字を同時に
  /// 持てるようになった為、差分ではなく完全なリストを渡す形にした）。
  Future<void> setRoomMessageReaction({
    required String groupId,
    required String roomId,
    required String messageId,
    required String userId,
    required List<String> emojis,
  });

  /// メッセージをピン留めする（メンバーなら誰でも実行可能）。
  Future<void> pinMessage({
    required String groupId,
    required String roomId,
    required String messageId,
  });

  /// メッセージのピン留めを解除する（メンバーなら誰でも実行可能）。
  Future<void> unpinMessage({
    required String groupId,
    required String roomId,
    required String messageId,
  });

  /// 指定したメッセージ群に、自分（[userId]）が読んだ記録を追加する。
  Future<void> markRoomMessagesRead({
    required String groupId,
    required String roomId,
    required String userId,
    required List<String> messageIds,
  });

  /// 選択したメッセージ群を、自分（[userId]）のアカウントから見えなくする
  /// （実際にはサーバーから削除せず、他のメンバーには引き続き見える）。
  /// お部屋のメンバー全員が同じメッセージを削除し終えた時点で、この呼び出しの
  /// 中でサーバーからも物理削除する（`DirectMessageRepository.hideMessagesForMe`
  /// と同じ設計）。
  Future<void> hideRoomMessagesForMe({
    required String groupId,
    required String roomId,
    required String userId,
    required List<String> messageIds,
  });

  /// 既読機能のオン/オフを切り替える（長のみ実行可能、firestore.rulesで
  /// 強制）。オフにする場合は、全ての寄合の全メッセージ・全メンバー分の
  /// 既読履歴をサーバーから削除する。再度オンにした場合は新規メッセージの
  /// 既読記録が新たに始まる（過去分の復元はしない）。
  /// [userId]は呼び出し元本人のuserId（`rooms`サブコレクションの絞り込み無し
  /// `.get()`が`list`操作としてfirestore.rulesにpermission-deniedされる問題を
  /// 避ける為、`GroupRepository.watchRooms`と同じ理由で必要）。
  Future<void> setReadReceiptsEnabled({
    required String groupId,
    required bool enabled,
    required String userId,
  });

  /// 既読を「人数のみ」表示にするかの広場全体の既定値を変更する（`manageReadReceipts`
  /// 権限、2026-11-14）。既読履歴は消さない（表示だけを切り替える）。
  Future<void> setReadReceiptsCountOnly({
    required String groupId,
    required bool countOnly,
  });

  /// 新しく加入した人に、加入前のメッセージを見せるかの広場全体の既定値を変更する
  /// （manageRooms権限を持つメンバーのみ、firestore.rulesで強制、2026-10-08追加）。
  Future<void> setHistoryVisibleToNewMembers({
    required String groupId,
    required bool enabled,
  });

  /// [setHistoryVisibleToNewMembers]の寄合毎の上書き。nullで広場の既定に戻す。
  /// 「この寄合独自の設定」（`Room.customSettingsEnabled`）がオンの間だけ有効。
  Future<void> setRoomHistoryVisibleOverride({
    required String groupId,
    required String roomId,
    required bool? enabled,
  });

  /// この寄合への投稿を、ロール単位で禁止・許可する上書きを設定する（2026-12-22追加）。
  /// 基準ロール（全員）は[kEveryonePostOverrideId]で表す。`GroupPermission.managePermissions`
  /// が必要で、`Room.customSettingsEnabled`がtrueの間だけ効く。同じロールを両方に入れない。
  Future<void> setRoomPostOverrides({
    required String groupId,
    required String roomId,
    required List<String> denyRoleIds,
    required List<String> allowRoleIds,
  });

  /// 広場のプロフィールカードを作成・更新する。メンバー全員が実行出来る。
  Future<void> updateProfileCard({
    required String groupId,
    required GroupProfileCard card,
  });

  /// 広場のプロフィールカード用アイコンをアップロードする。
  Future<GroupProfileCard> uploadProfileCardIcon({
    required String groupId,
    required GroupProfileCard card,
    required Uint8List bytes,
  });

  /// 広場のプロフィールカード用背景画像をアップロードする。
  Future<GroupProfileCard> uploadProfileCardBackground({
    required String groupId,
    required GroupProfileCard card,
    required Uint8List bytes,
  });

  /// 招待リンク・QRコードから開いた相手に見せる、広場の公開プレビュー
  /// （名前・アイコン・説明のみ。メンバー一覧やメッセージは含まない）。
  /// ログイン前・非メンバーでも読み取れる。
  Future<GroupInvitePreview?> getInvitePreview(String groupId);

  /// 広場への参加をリクエストする（長・モデレーターの承認待ちになる）。
  /// [token]が有れば招待リンクを検証して申請する。無ければ公開の広場に限る
  /// （非公開の広場は招待リンクが要る、2026-12-04）。申請の作成はCloud Functions
  /// の`requestToJoinGroup`が行う。
  Future<void> requestToJoin({
    required String groupId,
    required AppUser requester,
    String? token,
  });

  /// 招待リンクを発行する（`createInvite`権限、2026-12-04）。[expiryDays]の
  /// nullは無期限、[maxUses]のnullは回数無制限。発行したtokenを返す。
  Future<String> createInviteLink({
    required String groupId,
    int? expiryDays,
    int? maxUses,
  });

  /// 招待リンクを無効化する（発行者・長・`manageRoles`権限者）。
  Future<void> revokeInviteLink(String token);

  /// 広場の招待リンク一覧（新しい順）。`createInvite`権限者だけが読める。
  Stream<List<GroupInviteLink>> watchInviteLinks(String groupId);

  /// tokenから招待リンクを取得する。無ければnull。ログイン前でも読める。
  Future<GroupInviteLink?> getInviteLink(String token);

  /// 参加に承認が必要かを切り替える（2026-10-11追加、長・`manageJoinRequests`
  /// 権限者のみ。firestore.rulesで強制）。`groups`と、参加画面が読む公開
  /// プレビュー`groupInvites`を同時に更新する。
  Future<void> setRequiresApproval({
    required String groupId,
    required bool requiresApproval,
  });

  /// 承認不要の広場に、承認を待たずに参加する（2026-10-11追加）。追加は
  /// Cloud Functionsの`joinGroup`が行う（非メンバーが自分でメンバーに
  /// なれる書き込みをルールで許さない為）。承認必須の広場では
  /// `failed-precondition`で失敗する。
  ///
  /// [token]が有れば招待リンクを検証する。無ければ公開の広場に限る（2026-12-04）。
  Future<void> joinGroupWithoutApproval(String groupId, {String? token});

  /// 自分が送った参加リクエストの状態を取得する（未送信ならnull）。
  Future<GroupJoinRequest?> getJoinRequest({
    required String groupId,
    required String requesterId,
  });

  /// 承認待ちの参加リクエスト一覧（長・モデレーターが見る）。
  Stream<List<GroupJoinRequest>> watchJoinRequests(String groupId);

  /// 自分が送った、承認待ち・却下済みの参加リクエスト一覧（広場をまたいだ
  /// collection group検索）。語らいタブの広場一覧に「申請中」「承認されませんでした」
  /// として表示する為に使う（却下された側にも結果を伝え、自分で削除出来るよう
  /// 却下済みも含める、2026-10-13）。
  Stream<List<GroupJoinRequest>> watchMyJoinRequests(String userId);

  /// 却下された自分の参加リクエストを削除する（語らい一覧から消す）。
  /// 却下済み（declined）のものだけ、申請者本人が削除出来る（firestore.rules）。
  Future<void> dismissJoinRequest(GroupJoinRequest request);

  /// 参加リクエストに応答する。承認の場合はメンバーとして追加する。
  /// [respondedBy]は応答する本人（長・manageJoinRequests権限保持者）の
  /// userId（`rooms`サブコレクションの絞り込み無し`.get()`が`list`操作として
  /// firestore.rulesにpermission-deniedされる問題を避けるため必要）。
  Future<void> respondToJoinRequest({
    required GroupJoinRequest request,
    required bool accept,
    required String respondedBy,
  });

  /// 広場から退会する。オーナーは退会出来ない。
  Future<void> leaveGroup({required String groupId, required String userId});

  /// 公開の広場の一覧（2026-12-02）。[language]がnullなら全言語。最大200件を
  /// 取得し、検索はクライアントで絞る（`filterPublicPlazas`）。
  Future<List<PublicPlaza>> listPublicPlazas({
    PublicPlazaLanguage? language,
    required PublicPlazaSort sort,
  });

  /// 広場を公開・内広場へ切り替える（長のみ。Cloud Functionsの`setGroupPublic`）。
  /// 公開にする時は[language]と、広場のカードの説明文が要る。
  Future<void> setGroupPublic({
    required String groupId,
    required bool isPublic,
    PublicPlazaLanguage? language,
  });

  /// メンバーを広場から外す（長のみ。Cloud Functionsの`removeGroupMember`）。
  /// [ban]が真なら、再参加も禁じる。
  Future<void> removeMember({
    required String groupId,
    required String userId,
    required bool ban,
  });

  /// BANを解除する（長のみ）。
  Future<void> unbanMember({required String groupId, required String userId});

  /// BANされた住人のid（長だけが読める）。
  Stream<List<String>> watchBannedUserIds(String groupId);

  /// メンバーのタイムアウトの期限（無ければnull、2026-12-22追加）。期限を過ぎても
  /// 書類は残るので、呼び出し側が`isTimedOut`で判定する。
  Stream<DateTime?> watchMemberTimeout({
    required String groupId,
    required String userId,
  });

  /// メンバーを、[duration]の間、広場の全寄合で送信できなくする
  /// （`GroupPermission.moderateMembers`が必要。長と自分自身は対象外。最長7日）。
  Future<void> setMemberTimeout({
    required String groupId,
    required String userId,
    required String byUserId,
    required Duration duration,
  });

  /// メンバーのタイムアウトを解除する（`GroupPermission.moderateMembers`が必要）。
  Future<void> clearMemberTimeout({
    required String groupId,
    required String userId,
  });
}

class FirestoreGroupRepository implements GroupRepository {
  FirestoreGroupRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    AppFunctions? functions,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance,
       _functions =
           functions ?? AppFunctions.instanceFor(region: 'asia-northeast1');

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final AppFunctions _functions;

  CollectionReference<Map<String, dynamic>> get _groups =>
      _firestore.collection('groups');

  CollectionReference<Map<String, dynamic>> get _groupInvites =>
      _firestore.collection('groupInvites');

  CollectionReference<Map<String, dynamic>> _joinRequestsOf(String groupId) =>
      _groups.doc(groupId).collection('joinRequests');

  @override
  Future<Group> createGroup({
    required String name,
    required AppUser owner,
    required List<AppUser> members,
    required bool roomsEnabled,
    GroupPurpose purpose = GroupPurpose.none,
  }) async {
    final groupRef = _groups.doc();
    final roomRef = groupRef.collection('rooms').doc();

    final memberIds = [owner.userId, ...members.map((m) => m.userId)];
    final memberRoles = <String, String>{
      owner.userId: 'owner',
      for (final member in members) member.userId: 'member',
    };

    final group = Group(
      groupId: groupRef.id,
      name: name,
      ownerId: owner.userId,
      memberIds: memberIds,
      memberRoles: memberRoles,
      roomsEnabled: roomsEnabled,
    );

    final room = Room(
      roomId: roomRef.id,
      groupId: groupRef.id,
      name: 'メイン',
      memberIds: memberIds,
    );

    final invitePreview = GroupInvitePreview(name: name);

    await groupRef.set(group.toJson());

    // 直前まで`roomRef`もgroupRefと同じbatchに含めていたが、
    // `groups/{groupId}/rooms/{roomId}`のcreateルールは
    // `hasGroupPermission(groupId, 'manageRooms')`（＝groups/{groupId}を
    // `get()`して判定）を要求する為、下記のgroupInvites・rolesと全く同じ
    // 「同一バッチ内だとget()が未コミットのgroupsを見られずpermission-denied
    // になる」問題が起きていた（2026-08-13発覚・修正。groupInvites/roles側は
    // 既に別書き込みに分離済みだったが、roomRefだけ対応漏れだった）。
    // groupsのコミット完了後に別書き込みとして実行する。
    await roomRef.set(room.toJson());

    // groupInvites・roles/{everyoneRole}のセキュリティルールはgroups/{groupId}を
    // `get()`で参照してmemberIds/ownerId等を判定する為、groupsのコミット完了後に
    // 別書き込みとして実行する必要がある（同一バッチ内だとget()が未コミットの
    // groupsを見られずpermission-deniedになる）。
    await _groupInvites.doc(groupRef.id).set(invitePreview.toJson());

    // 全メンバーに自動適用される基準ロール（Discordの@everyone相当）。
    // 招待リンク作成はこれまで誰でも可能だった為、その挙動を再現する
    // デフォルト権限にする。色は付けない（他のロールの色を邪魔しないよう、
    // 常に最下位優先度扱いにする、`resolveSenderColor`参照）。
    final everyoneRoleRef = _rolesOf(groupRef.id).doc();
    await everyoneRoleRef.set(
      GroupRole(
        roleId: everyoneRoleRef.id,
        groupId: groupRef.id,
        name: '全員',
        color: null,
        // 用途ごとの初期値（2026-12-04）。指定しない時は、従来の4つ。
        permissions: purpose.permissions,
        isEveryone: true,
      ).toJson(),
    );
    await _recomputeMemberPermissions(groupRef.id);

    return group;
  }

  @override
  Stream<List<Group>> watchGroups(String userId) {
    // direct_message_repository.dartのwatchDirectMessagesと同じ理由で
    // orderBy('lastMessageAt')は使わない。まだメッセージが1件も送られて
    // いない作成直後の広場はlastMessageAtが常にnullのままの為、orderByを
    // 付けるとFirestoreのクエリ結果から恒久的に除外されてしまう
    // （2026-09-02、語らい一覧の並べ替え機能追加に伴いlastMessageAt順ソートを
    // 追加した際に同じ罠を踏まないよう最初からクライアント側ソートにする）。
    return _groups.where('memberIds', arrayContains: userId).snapshots().map((
      snapshot,
    ) {
      final groups = snapshot.docs
          .map(
            (doc) => Group.fromJson(doc.id, dataWithPendingLastMessageAt(doc)),
          )
          .toList();
      groups.sort(
        (a, b) => (b.lastMessageAt?.millisecondsSinceEpoch ?? 0).compareTo(
          a.lastMessageAt?.millisecondsSinceEpoch ?? 0,
        ),
      );
      return groups;
    });
  }

  @override
  Future<Group?> getGroup(String groupId) async {
    try {
      final doc = await _groups.doc(groupId).get();
      if (!doc.exists) return null;
      return Group.fromJson(doc.id, doc.data()!);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
  }

  @override
  Stream<Group?> watchGroup(String groupId) {
    return _groups
        .doc(groupId)
        .snapshots()
        .map((doc) => doc.exists ? Group.fromJson(doc.id, doc.data()!) : null);
  }

  DocumentReference<Map<String, dynamic>> _roomRef(
    String groupId,
    String roomId,
  ) {
    return _groups.doc(groupId).collection('rooms').doc(roomId);
  }

  @override
  Stream<List<Room>> watchRooms({
    required String groupId,
    required String userId,
  }) {
    // Firestoreの`orderBy`はソート対象フィールドを持たないドキュメントを
    // 結果から除外してしまう。この機能を追加する前に作られた「メイン」室
    // には`createdAt`が無い為、`orderBy('createdAt')`を使うと表示されなく
    // なる不具合があった。クライアント側ソート（`createdAt`が無い場合は
    // 最古扱い）に変更して回避する。
    //
    // where('memberIds', arrayContains: userId)は結果を絞り込むためではなく
    // （この寄合一覧のメンバーは常に広場のメンバーと同一のため実質絞り込み
    // 効果は無い）、firestore.rulesを満たすために必須。`list`操作では
    // クエリ自体にルールと同じ条件のwhere句が無いと、Firestoreは「返り得る
    // 全ドキュメントがルールを満たすと証明出来ない」として要求全体を
    // permission-deniedで拒否する（各ドキュメントを個別に評価してから
    // 結果をフィルタする、という動作はしない）。これが原因で、この機能を
    // 実装した当初からサイドバーの寄合一覧が一切表示されない不具合があった。
    final query = _groups
        .doc(groupId)
        .collection('rooms')
        .where('memberIds', arrayContains: userId);
    List<Room> parse(QuerySnapshot<Map<String, dynamic>> snapshot) =>
        snapshot.docs.map((doc) => Room.fromJson(doc.id, doc.data())).toList()
          ..sort(_compareByCreatedAt);
    // キャッシュ由来の0件で空のまま止まらないよう、サーバー由来を待つ
    // （`resilientRooms`、2026-11-17）。
    return resilientRooms<Room>(
      tag: 'group=$groupId',
      open: () => query
          .snapshots(includeMetadataChanges: true)
          .map(
            (snapshot) => RoomsSnapshot(
              parse(snapshot),
              fromCache: snapshot.metadata.isFromCache,
            ),
          ),
      fetchServer: () async =>
          parse(await query.get(const GetOptions(source: Source.server))),
    );
  }

  int _compareByCreatedAt(Room a, Room b) {
    return (a.createdAt?.millisecondsSinceEpoch ?? 0).compareTo(
      b.createdAt?.millisecondsSinceEpoch ?? 0,
    );
  }

  @override
  Future<Room> createRoom({
    required String groupId,
    required String name,
    bool isPrivate = false,
    List<String>? memberIds,
  }) async {
    final group = await getGroup(groupId);
    if (group == null) throw StateError('広場が見つかりません');
    final roomRef = _groups.doc(groupId).collection('rooms').doc();
    final room = Room(
      roomId: roomRef.id,
      groupId: groupId,
      name: name,
      isPrivate: isPrivate,
      memberIds: isPrivate
          ? [
              for (final id in memberIds ?? const <String>[])
                if (group.memberIds.contains(id)) id,
            ]
          : group.memberIds,
    );
    await roomRef.set(room.toJson());
    return room;
  }

  @override
  Future<void> setRoomMembers({
    required String groupId,
    required String roomId,
    required List<String> memberIds,
  }) async {
    final group = await getGroup(groupId);
    if (group == null) throw StateError('広場が見つかりません');
    await _roomRef(groupId, roomId).update({
      'memberIds': [
        for (final id in memberIds.toSet())
          if (group.memberIds.contains(id)) id,
      ],
    });
  }

  @override
  Future<void> renameRoom({
    required String groupId,
    required String roomId,
    required String name,
  }) async {
    await _groups.doc(groupId).collection('rooms').doc(roomId).update({
      'name': name,
    });
  }

  @override
  Future<void> setRoomsEnabled({
    required String groupId,
    required bool enabled,
    String? requestedBy,
  }) async {
    if (!enabled) {
      // watchRooms/deleteRoomと同じ理由でwhere句が必須（list操作の
      // firestore.rules要求を満たすため）。
      final roomsSnapshot = await _groups
          .doc(groupId)
          .collection('rooms')
          .where('memberIds', arrayContains: requestedBy)
          .get();
      if (roomsSnapshot.docs.length > 1) {
        throw StateError('寄合が複数あるため単一モードに戻せません');
      }
    }
    await _groups.doc(groupId).update({'roomsEnabled': enabled});
  }

  @override
  Future<void> deleteRoom({
    required String groupId,
    required String roomId,
    required String requestedBy,
  }) async {
    // watchRoomsと同じ理由でorderBy('createdAt')は使わない
    // （createdAtが無い古い「メイン」室が数から漏れてしまうため）。where句は
    // ソートではなくfirestore.rulesの`list`要求を満たすために必須
    // （このwhere句が無いと、rooms=0のpermission-deniedによりこのメソッド
    // 全体が最初のget()で例外を投げ、寄合が削除されないまま残り続けて
    // いた不具合の原因、2026-07-29発覚・修正）。
    final roomsSnapshot = await _groups
        .doc(groupId)
        .collection('rooms')
        .where('memberIds', arrayContains: requestedBy)
        .get();
    if (roomsSnapshot.docs.length <= 1) {
      throw StateError('最後の1つの寄合は削除出来ません');
    }

    final roomRef = _roomRef(groupId, roomId);
    // 削除の実行者を記録するマーカーを立てる。これを根拠に、以降の
    // メッセージ物理削除がfirestore.rules上許可される
    // （severance/既読オフと同じ「マーカー→カスケード削除」パターン）。
    await roomRef.update({'roomDeletionRequestedBy': requestedBy});

    final messagesRef = roomRef.collection('messages');
    while (true) {
      final snapshot = await messagesRef.limit(400).get();
      if (snapshot.docs.isEmpty) break;
      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
    await roomRef.delete();
  }

  /// [visibleFrom]が非nullなら`sentAt >= visibleFrom`で絞り込む
  /// （新規加入者に加入前のメッセージを見せない設定、2026-10-08追加）。
  Query<Map<String, dynamic>> _visibleMessages(
    CollectionReference<Map<String, dynamic>> messagesRef,
    Timestamp? visibleFrom,
  ) => visibleFrom == null
      ? messagesRef
      : messagesRef.where('sentAt', isGreaterThanOrEqualTo: visibleFrom);

  @override
  Stream<List<Message>> watchRoomMessages(
    String groupId,
    String roomId, {
    Timestamp? visibleFrom,
  }) {
    return _visibleMessages(
          _roomRef(groupId, roomId).collection('messages'),
          visibleFrom,
        )
        .orderBy('sentAt', descending: true)
        .limit(kMessagePageSize)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Message.fromJson(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Future<List<Message>> loadOlderRoomMessages({
    required String groupId,
    required String roomId,
    required MessageCursor before,
    int limit = kMessagePageSize,
    Timestamp? visibleFrom,
  }) async {
    final snapshot =
        await _visibleMessages(
              _roomRef(groupId, roomId).collection('messages'),
              visibleFrom,
            )
            .orderBy('sentAt', descending: true)
            .orderBy(FieldPath.documentId, descending: true)
            .startAfter([before.sentAt, before.messageId])
            .limit(limit)
            .get();
    return [
      for (final doc in snapshot.docs) Message.fromJson(doc.id, doc.data()),
    ];
  }

  @override
  Future<List<Message>> getRoomMessagesAround({
    required String groupId,
    required String roomId,
    required String messageId,
    int contextSize = 25,
    Timestamp? visibleFrom,
  }) async {
    final messagesRef = _roomRef(groupId, roomId).collection('messages');
    final DocumentSnapshot<Map<String, dynamic>> targetDoc;
    try {
      targetDoc = await messagesRef.doc(messageId).get();
    } on FirebaseException catch (e) {
      // 加入前のメッセージ（見せない設定）は読めない。見つからない扱いにする。
      if (e.code == 'permission-denied') return [];
      rethrow;
    }
    final targetData = targetDoc.data();
    if (targetData == null) return [];
    final targetSentAt = targetData['sentAt'] as Timestamp?;
    if (targetSentAt == null) return [];
    if (visibleFrom != null && targetSentAt.compareTo(visibleFrom) < 0) {
      return [];
    }

    final olderAndTarget = await _visibleMessages(messagesRef, visibleFrom)
        .orderBy('sentAt', descending: true)
        .where('sentAt', isLessThanOrEqualTo: targetSentAt)
        .limit(contextSize)
        .get();
    final newer = await _visibleMessages(messagesRef, visibleFrom)
        .orderBy('sentAt')
        .where('sentAt', isGreaterThan: targetSentAt)
        .limit(contextSize)
        .get();

    return [
      for (final doc in olderAndTarget.docs)
        Message.fromJson(doc.id, doc.data()),
      for (final doc in newer.docs) Message.fromJson(doc.id, doc.data()),
    ];
  }

  @override
  Future<List<Message>> getRoomRecentMessagesForSearch({
    required String groupId,
    required String roomId,
    int limit = 200,
    Timestamp? visibleFrom,
  }) async {
    final snapshot = await _visibleMessages(
      _roomRef(groupId, roomId).collection('messages'),
      visibleFrom,
    ).orderBy('sentAt', descending: true).limit(limit).get();
    return [
      for (final doc in snapshot.docs) Message.fromJson(doc.id, doc.data()),
    ];
  }

  @override
  Future<Message?> getRoomMessage({
    required String groupId,
    required String roomId,
    required String messageId,
  }) async {
    final DocumentSnapshot<Map<String, dynamic>> doc;
    try {
      doc = await _roomRef(
        groupId,
        roomId,
      ).collection('messages').doc(messageId).get();
    } on FirebaseException catch (e) {
      // 加入前のメッセージ（見せない設定）は読めない。見つからない扱いにする
      // （2026-10-08）。
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
    final data = doc.data();
    if (data == null) return null;
    return Message.fromJson(doc.id, data);
  }

  @override
  Future<void> sendRoomMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String content,
    bool silent = false,
    Message? replyTo,
    MessageMentions mentions = MessageMentions.none,
    DateTime? sendAt,
  }) async {
    final roomRef = _roomRef(groupId, roomId);
    final messageRef = roomRef.collection('messages').doc();

    // 本文の`:名前:`が、この広場のカスタム絵文字なら、写し（名前→パス）を持たせる
    // （2026-12-01）。後で絵文字を変えても消しても、このメッセージは表示できる。
    var customEmojis = const <String, String>{};
    if (kEmojiTokenPattern.hasMatch(content)) {
      try {
        final snapshot = await _groups.doc(groupId).collection('emojis').get();
        customEmojis = collectCustomEmojis(content, {
          // 同梱の標準の絵文字（広場の絵文字が同じ名前なら、そちらが勝つ）。
          ...kStandardEmojiPaths,
          for (final doc in snapshot.docs)
            if (doc.data()['name'] is String &&
                doc.data()['storagePath'] is String)
              doc.data()['name'] as String: doc.data()['storagePath'] as String,
        });
      } catch (_) {
        // 広場の絵文字が引けなくても、本文は送る。標準の絵文字だけは写しを持たせる。
        customEmojis = collectCustomEmojis(content, kStandardEmojiPaths);
      }
    }

    final message = Message(
      messageId: messageRef.id,
      conversationId: roomId,
      conversationType: 'room',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: content,
      contentType: 'text',
      silent: silent,
      customEmojis: customEmojis,
      mentionedUserIds: mentions.userIds,
      mentionedRoleIds: mentions.roleIds,
      mentionEveryone: mentions.everyone,
      mentionLabels: mentions.labels,
      replyToMessageId: replyTo?.messageId,
      replyToSenderId: replyTo?.senderId,
      replyToSenderRhingSeed: replyTo?.senderRhingSeed,
      replyToSnippet: replyTo == null
          ? null
          : messageSnippetOf(replyTo.content),
      replyTo2MessageId: secondReplyOf(replyTo)?.messageId,
      replyTo2SenderId: secondReplyOf(replyTo)?.senderId,
      replyTo2SenderRhingSeed: secondReplyOf(replyTo)?.senderRhingSeed,
      replyTo2Snippet: secondReplyOf(replyTo) == null
          ? null
          : messageSnippetOf(secondReplyOf(replyTo)!.content),
    );

    await commitOrScheduleMessage(
      firestore: _firestore,
      sendAt: sendAt,
      scope: 'group',
      conversationId: groupId,
      roomId: roomId,
      roomRef: roomRef,
      conversationRef: _groups.doc(groupId),
      messageRef: messageRef,
      message: message,
      senderId: senderId,
      lastMessageContentType: 'text',
      lastMessagePreview: messageSnippetOf(content),
    );
  }

  /// 文字（本文・添付に添えた文字）の`:名前:`が、この広場のカスタム絵文字か標準の絵文字なら、
  /// 写し（名前→パス）を返す。後で絵文字を変えても消しても、そのメッセージは表示できる。
  Future<Map<String, String>> _customEmojisFor(
    String groupId,
    String? text,
  ) async {
    if (text == null || !kEmojiTokenPattern.hasMatch(text)) return const {};
    try {
      final snapshot = await _groups.doc(groupId).collection('emojis').get();
      return collectCustomEmojis(text, {
        ...kStandardEmojiPaths,
        for (final doc in snapshot.docs)
          if (doc.data()['name'] is String &&
              doc.data()['storagePath'] is String)
            doc.data()['name'] as String: doc.data()['storagePath'] as String,
      });
    } catch (_) {
      return collectCustomEmojis(text, kStandardEmojiPaths);
    }
  }

  @override
  Future<void> sendAttachmentMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    bool silent = false,
    Message? replyTo,
    ValueChanged<double>? onProgress,
    String? caption,
    DateTime? sendAt,
    ImageSendQuality quality = ImageSendQuality.standard,
  }) async {
    final roomRef = _roomRef(groupId, roomId);
    final messageRef = roomRef.collection('messages').doc();

    final reservedSentAt = sendAt == null
        ? reserveSentAt(
            _firestore,
            userId: senderId,
            conversationId: groupId,
            messageId: messageRef.id,
          )
        : null;
    final fileMetadata = await uploadMessageAttachment(
      storage: _storage,
      storagePathPrefix: 'groupFiles/$groupId',
      attachmentId: messageRef.id,
      bytes: bytes,
      onProgress: onProgress,
      fileName: fileName,
      contentType: contentType,
      quality: quality,
    );

    final message = Message(
      messageId: messageRef.id,
      sentAt: await reservedSentAt,
      conversationId: roomId,
      conversationType: 'room',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: fileName,
      contentType: contentType,
      silent: silent,
      replyToMessageId: replyTo?.messageId,
      replyToSenderId: replyTo?.senderId,
      replyToSenderRhingSeed: replyTo?.senderRhingSeed,
      replyToSnippet: replyTo == null
          ? null
          : messageSnippetOf(replyTo.content),
      replyTo2MessageId: secondReplyOf(replyTo)?.messageId,
      replyTo2SenderId: secondReplyOf(replyTo)?.senderId,
      replyTo2SenderRhingSeed: secondReplyOf(replyTo)?.senderRhingSeed,
      replyTo2Snippet: secondReplyOf(replyTo) == null
          ? null
          : messageSnippetOf(secondReplyOf(replyTo)!.content),
      fileMetadata: fileMetadata,
      caption: caption,
      customEmojis: await _customEmojisFor(groupId, caption),
    );

    await commitOrScheduleMessage(
      firestore: _firestore,
      sendAt: sendAt,
      scope: 'group',
      conversationId: groupId,
      roomId: roomId,
      roomRef: roomRef,
      conversationRef: _groups.doc(groupId),
      messageRef: messageRef,
      message: message,
      senderId: senderId,
      lastMessageContentType: contentType,
      lastMessagePreview: null,
    );
  }

  @override
  Future<void> sendMultiAttachmentMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required List<AttachmentUploadInput> items,
    bool silent = false,
    Message? replyTo,
    ValueChanged<double>? onProgress,
    String? caption,
    DateTime? sendAt,
  }) async {
    if (items.isEmpty || items.length > kMaxMultiAttachments) {
      throw ArgumentError.value(items.length, 'items');
    }
    final roomRef = _roomRef(groupId, roomId);
    final messageRef = roomRef.collection('messages').doc();

    final reservedSentAt = sendAt == null
        ? reserveSentAt(
            _firestore,
            userId: senderId,
            conversationId: groupId,
            messageId: messageRef.id,
          )
        : null;
    final attachments = await uploadMultiMessageAttachments(
      storage: _storage,
      storagePathPrefix: 'groupFiles/$groupId',
      messageId: messageRef.id,
      items: items,
      onProgress: onProgress,
    );

    final message = Message(
      messageId: messageRef.id,
      sentAt: await reservedSentAt,
      conversationId: roomId,
      conversationType: 'room',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: multiAttachmentContent(attachments),
      contentType: 'multi',
      silent: silent,
      replyToMessageId: replyTo?.messageId,
      replyToSenderId: replyTo?.senderId,
      replyToSenderRhingSeed: replyTo?.senderRhingSeed,
      replyToSnippet: replyTo == null
          ? null
          : messageSnippetOf(replyTo.content),
      replyTo2MessageId: secondReplyOf(replyTo)?.messageId,
      replyTo2SenderId: secondReplyOf(replyTo)?.senderId,
      replyTo2SenderRhingSeed: secondReplyOf(replyTo)?.senderRhingSeed,
      replyTo2Snippet: secondReplyOf(replyTo) == null
          ? null
          : messageSnippetOf(secondReplyOf(replyTo)!.content),
      fileMetadata: attachments.first,
      attachments: attachments,
      caption: caption,
      customEmojis: await _customEmojisFor(groupId, caption),
    );

    await commitOrScheduleMessage(
      firestore: _firestore,
      sendAt: sendAt,
      scope: 'group',
      conversationId: groupId,
      roomId: roomId,
      roomRef: roomRef,
      conversationRef: _groups.doc(groupId),
      messageRef: messageRef,
      message: message,
      senderId: senderId,
      lastMessageContentType: 'multi',
      lastMessagePreview: null,
    );
  }

  @override
  Future<void> sendStickerMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String stickerId,
    required String stickerName,
    required String stickerUrl,
    bool silent = false,
    Message? replyTo,
    DateTime? sendAt,
  }) async {
    final roomRef = _roomRef(groupId, roomId);
    final messageRef = roomRef.collection('messages').doc();

    final message = Message(
      messageId: messageRef.id,
      conversationId: roomId,
      conversationType: 'room',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: stickerName,
      contentType: 'sticker',
      silent: silent,
      replyToMessageId: replyTo?.messageId,
      replyToSenderId: replyTo?.senderId,
      replyToSenderRhingSeed: replyTo?.senderRhingSeed,
      replyToSnippet: replyTo == null
          ? null
          : messageSnippetOf(replyTo.content),
      replyTo2MessageId: secondReplyOf(replyTo)?.messageId,
      replyTo2SenderId: secondReplyOf(replyTo)?.senderId,
      replyTo2SenderRhingSeed: secondReplyOf(replyTo)?.senderRhingSeed,
      replyTo2Snippet: secondReplyOf(replyTo) == null
          ? null
          : messageSnippetOf(secondReplyOf(replyTo)!.content),
      stickerData: MessageStickerData(
        stickerId: stickerId,
        stickerUrl: stickerUrl,
      ),
    );

    await commitOrScheduleMessage(
      firestore: _firestore,
      sendAt: sendAt,
      scope: 'group',
      conversationId: groupId,
      roomId: roomId,
      roomRef: roomRef,
      conversationRef: _groups.doc(groupId),
      messageRef: messageRef,
      message: message,
      senderId: senderId,
      lastMessageContentType: 'sticker',
      // 語らい一覧で、ぺったんを絵で出す為に、画像のURLを入れる（2026-12-02。メッセージの
      // `stickerData.stickerUrl`と同じ値）。無い古いデータは、文字の「[ぺったん]」で出す。
      lastMessagePreview: stickerUrl,
    );
  }

  @override
  Future<void> sendCalendarEventCreatedMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String eventId,
    required String eventTitle,
  }) async {
    final roomRef = _roomRef(groupId, roomId);
    final messageRef = roomRef.collection('messages').doc();

    final message = Message(
      messageId: messageRef.id,
      conversationId: roomId,
      conversationType: 'room',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: eventTitle,
      contentType: 'calendarEventCreated',
      calendarEventId: eventId,
    );

    final batch = _firestore.batch();
    batch.set(messageRef, message.toJson());
    batch.update(roomRef, {'lastMessageAt': FieldValue.serverTimestamp()});
    batch.update(_groups.doc(groupId), {
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastMessageSenderId': senderId,
      'lastMessageContentType': 'calendarEventCreated',
      'lastMessagePreview': messageSnippetOf(message.content),
    });
    await batch.commit();
  }

  @override
  Future<void> sendScheduleCoordinationCreatedMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String coordinationId,
    required String coordinationTitle,
  }) async {
    final roomRef = _roomRef(groupId, roomId);
    final messageRef = roomRef.collection('messages').doc();

    final message = Message(
      messageId: messageRef.id,
      conversationId: roomId,
      conversationType: 'room',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: coordinationTitle,
      contentType: 'scheduleCoordinationCreated',
      scheduleCoordinationId: coordinationId,
    );

    final batch = _firestore.batch();
    batch.set(messageRef, message.toJson());
    batch.update(roomRef, {'lastMessageAt': FieldValue.serverTimestamp()});
    batch.update(_groups.doc(groupId), {
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastMessageSenderId': senderId,
      'lastMessageContentType': 'scheduleCoordinationCreated',
      'lastMessagePreview': messageSnippetOf(message.content),
    });
    await batch.commit();
  }

  @override
  Future<void> sendPollCreatedMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String pollId,
    required String pollQuestion,
  }) async {
    final roomRef = _roomRef(groupId, roomId);
    final messageRef = roomRef.collection('messages').doc();

    final message = Message(
      messageId: messageRef.id,
      conversationId: roomId,
      conversationType: 'room',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: pollQuestion,
      contentType: 'pollCreated',
      pollId: pollId,
    );

    final batch = _firestore.batch();
    batch.set(messageRef, message.toJson());
    batch.update(roomRef, {'lastMessageAt': FieldValue.serverTimestamp()});
    batch.update(_groups.doc(groupId), {
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastMessageSenderId': senderId,
      'lastMessageContentType': 'pollCreated',
      'lastMessagePreview': messageSnippetOf(message.content),
    });
    await batch.commit();
  }

  @override
  Future<void> sendNoteCreatedMessage({
    required String groupId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String noteId,
    required String noteTitle,
  }) async {
    final roomRef = _roomRef(groupId, roomId);
    final messageRef = roomRef.collection('messages').doc();

    final message = Message(
      messageId: messageRef.id,
      conversationId: roomId,
      conversationType: 'room',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: noteTitle,
      contentType: 'noteCreated',
      noteId: noteId,
    );

    final batch = _firestore.batch();
    batch.set(messageRef, message.toJson());
    batch.update(roomRef, {'lastMessageAt': FieldValue.serverTimestamp()});
    batch.update(_groups.doc(groupId), {
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastMessageSenderId': senderId,
      'lastMessageContentType': 'noteCreated',
      'lastMessagePreview': messageSnippetOf(message.content),
    });
    await batch.commit();
  }

  @override
  Future<void> editRoomMessage({
    required String groupId,
    required String roomId,
    required String messageId,
    required String newContent,
  }) async {
    await _roomRef(
      groupId,
      roomId,
    ).collection('messages').doc(messageId).update({
      'content': newContent,
      'editedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> unsendRoomMessage({
    required String groupId,
    required String roomId,
    required String messageId,
    required String userId,
  }) async {
    final messagesRef = _roomRef(groupId, roomId).collection('messages');
    final quoting = await messagesRef
        .where('replyToMessageId', isEqualTo: messageId)
        .get();
    final quoting2 = await messagesRef
        .where('replyTo2MessageId', isEqualTo: messageId)
        .get();
    // 取り消すのが最終メッセージなら、削除後に語らい一覧のプレビューも直す。
    final targetDoc = await messagesRef.doc(messageId).get();
    final groupDoc = await _groups.doc(groupId).get();
    Map<String, Object?>? lastFix;
    if (targetDoc.exists && groupDoc.exists) {
      final target = Message.fromJson(targetDoc.id, targetDoc.data()!);
      final groupData = groupDoc.data()!;
      if (LastMessageUpdate.isLast(
        target: target,
        conversationLastAt: groupData['lastMessageAt'] as Timestamp?,
        conversationLastSenderId: groupData['lastMessageSenderId'] as String?,
      )) {
        // 寄合の一覧は`memberIds`の絞り込み付きで取得する（無いと権限エラー）。
        final rooms = await _groups
            .doc(groupId)
            .collection('rooms')
            .where('memberIds', arrayContains: userId)
            .get();
        final candidates = <Message>[];
        for (final room in rooms.docs) {
          final recent = await room.reference
              .collection('messages')
              .orderBy('sentAt', descending: true)
              .limit(2)
              .get();
          for (final doc in recent.docs) {
            if (room.id == roomId && doc.id == messageId) continue;
            candidates.add(Message.fromJson(doc.id, doc.data()));
          }
        }
        lastFix = LastMessageUpdate.fieldsFor(
          LastMessageUpdate.newest(candidates),
        );
      }
    }

    // 1件のメッセージへの引用返信が499件を超えることは現実的に想定しない
    // ため、500件のバッチ上限に収まる範囲でまとめて処理する
    // （本体の削除1件＋引用側の更新最大499件）。
    final batch = _firestore.batch();
    batch.delete(messagesRef.doc(messageId));
    for (final doc in quoting.docs.take(499)) {
      batch.update(doc.reference, {
        'replyToMessageId': FieldValue.delete(),
        'replyToSenderId': FieldValue.delete(),
        'replyToSenderRhingSeed': FieldValue.delete(),
        'replyToSnippet': FieldValue.delete(),
      });
    }
    // 二重返信の2件目として引用していたメッセージ側は、2件目だけをクリアする。
    for (final doc in quoting2.docs.take(499)) {
      batch.update(doc.reference, {
        'replyTo2MessageId': FieldValue.delete(),
        'replyTo2SenderId': FieldValue.delete(),
        'replyTo2SenderRhingSeed': FieldValue.delete(),
        'replyTo2Snippet': FieldValue.delete(),
      });
    }
    // ピン留めされていた場合、寄合側のpinnedMessageIdsからも取り除く
    // （存在しないメッセージへのピン参照が残らないようにする）。
    batch.update(_roomRef(groupId, roomId), {
      'pinnedMessageIds': FieldValue.arrayRemove([messageId]),
    });
    if (lastFix != null) batch.update(_groups.doc(groupId), lastFix);
    await batch.commit();
  }

  @override
  Future<void> setRoomMessageReaction({
    required String groupId,
    required String roomId,
    required String messageId,
    required String userId,
    required List<String> emojis,
  }) async {
    final ref = _roomRef(groupId, roomId).collection('messages').doc(messageId);
    await ref.update({
      'reactions.$userId': emojis.isEmpty ? FieldValue.delete() : emojis,
    });
  }

  @override
  Future<void> pinMessage({
    required String groupId,
    required String roomId,
    required String messageId,
  }) async {
    await _roomRef(groupId, roomId).update({
      'pinnedMessageIds': FieldValue.arrayUnion([messageId]),
    });
  }

  @override
  Future<void> unpinMessage({
    required String groupId,
    required String roomId,
    required String messageId,
  }) async {
    await _roomRef(groupId, roomId).update({
      'pinnedMessageIds': FieldValue.arrayRemove([messageId]),
    });
  }

  @override
  Future<void> markRoomMessagesRead({
    required String groupId,
    required String roomId,
    required String userId,
    required List<String> messageIds,
  }) async {
    if (messageIds.isEmpty) return;
    final messagesRef = _roomRef(groupId, roomId).collection('messages');
    final batch = _firestore.batch();
    // FieldValue.serverTimestamp()は配列要素の中では使えない（nullになる）ため、
    // クライアント側の時刻をそのまま記録する。
    final readAt = Timestamp.now();
    for (final messageId in messageIds) {
      batch.update(messagesRef.doc(messageId), {
        'readBy': FieldValue.arrayUnion([
          {'userId': userId, 'readAt': readAt},
        ]),
      });
    }
    await batch.commit();
  }

  @override
  Future<void> hideRoomMessagesForMe({
    required String groupId,
    required String roomId,
    required String userId,
    required List<String> messageIds,
  }) async {
    if (messageIds.isEmpty) return;
    final roomRef = _roomRef(groupId, roomId);
    final roomSnapshot = await roomRef.get();
    final memberIds = List<String>.from(
      roomSnapshot.data()?['memberIds'] as List? ?? const [],
    );
    final messagesRef = roomRef.collection('messages');

    // DirectMessageRepository.hideMessagesForMeと同じ設計（1件ずつgetして
    // 各メッセージのhiddenForを確認し、メンバー全員をカバーするなら物理削除、
    // そうでなければ自分を追加する更新に留める）。
    final docs = await Future.wait(
      messageIds.map((id) => messagesRef.doc(id).get()),
    );

    final attachmentUrlsToDelete = <String>[];
    for (var i = 0; i < docs.length; i += 400) {
      final chunk = docs.sublist(
        i,
        i + 400 > docs.length ? docs.length : i + 400,
      );
      final batch = _firestore.batch();
      final deletedMessageIds = <String>[];
      for (final doc in chunk) {
        if (!doc.exists) continue;
        final hiddenFor = {
          ...?(doc.data()?['hiddenFor'] as List?)?.cast<String>(),
          userId,
        };
        if (memberIds.every(hiddenFor.contains)) {
          batch.delete(doc.reference);
          deletedMessageIds.add(doc.id);
          attachmentUrlsToDelete.addAll(
            attachmentUrlsOfMessageData(doc.data()),
          );
        } else {
          batch.update(doc.reference, {
            'hiddenFor': FieldValue.arrayUnion([userId]),
          });
        }
      }
      // 物理削除されたメッセージがピン留めされていた場合、寄合側の
      // pinnedMessageIdsからも取り除く。
      if (deletedMessageIds.isNotEmpty) {
        batch.update(roomRef, {
          'pinnedMessageIds': FieldValue.arrayRemove(deletedMessageIds),
        });
      }
      await batch.commit();
    }

    // メンバー全員が削除し終え物理削除されたメッセージの添付ファイルは、
    // Firestore上には残らないがFirebase Storage上には実体が残る為、
    // ストレージの肥大化防止のためあわせて削除する（削除失敗は無視）。
    await Future.wait(
      attachmentUrlsToDelete.map((url) async {
        try {
          await _storage.refFromURL(url).delete();
        } catch (_) {}
      }),
    );
  }

  @override
  Future<void> setReadReceiptsEnabled({
    required String groupId,
    required bool enabled,
    required String userId,
  }) async {
    final group = await getGroup(groupId);
    if (group == null) return;
    await _groups.doc(groupId).update({'readReceiptsEnabled': enabled});
    if (!enabled) {
      // where句はfirestore.rulesの`list`要求を満たすために必須
      // （`deleteRoom`と同じ、2026-07-29追加）。
      final roomsSnapshot = await _groups
          .doc(groupId)
          .collection('rooms')
          .where('memberIds', arrayContains: userId)
          .get();
      for (final roomDoc in roomsSnapshot.docs) {
        await _clearAllReadReceipts(roomDoc.reference.collection('messages'));
      }
    }
  }

  @override
  Future<void> setReadReceiptsCountOnly({
    required String groupId,
    required bool countOnly,
  }) async {
    await _groups.doc(groupId).update({'readReceiptsCountOnly': countOnly});
  }

  /// [messagesRef]配下の全メッセージの既読履歴（readBy）を空にする。
  /// 更新後もドキュメントは残り続ける為、`acceptSeverance`の
  /// （削除により毎回別集合が返ってくる）`.limit(400)`繰り返し取得とは
  /// 異なり、カーソルで明示的にページを進める必要がある。
  Future<void> _clearAllReadReceipts(
    CollectionReference<Map<String, dynamic>> messagesRef,
  ) async {
    DocumentSnapshot<Map<String, dynamic>>? cursor;
    while (true) {
      var query = messagesRef.orderBy(FieldPath.documentId).limit(400);
      if (cursor != null) query = query.startAfterDocument(cursor);
      final snapshot = await query.get();
      if (snapshot.docs.isEmpty) break;
      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        final readBy = doc.data()['readBy'] as List<dynamic>? ?? const [];
        if (readBy.isNotEmpty) {
          batch.update(doc.reference, {'readBy': <Map<String, dynamic>>[]});
        }
      }
      await batch.commit();
      cursor = snapshot.docs.last;
      if (snapshot.docs.length < 400) break;
    }
  }

  @override
  Future<void> updateProfileCard({
    required String groupId,
    required GroupProfileCard card,
  }) async {
    final preview = GroupInvitePreview(
      name: card.name,
      description: card.description,
      iconUrl: card.iconUrl,
      backgroundImageUrl: card.backgroundImageUrl,
      iconFocal: card.iconFocal,
      backgroundFocal: card.backgroundFocal,
    );
    final batch = _firestore.batch();
    // カード名は広場の実際の名前（Group.name）と同一の値として扱う。
    // カード編集画面から名前を変更したら、実際の広場名にも反映する
    // （firestore.rulesのgroups更新許可もprofileCardと同時のnameの変更を
    // 許すよう対応済み）。
    batch.update(_groups.doc(groupId), {
      'profileCard': card.toJson(),
      'name': card.name,
    });
    // 承認要否（requiresApproval）は別の設定なので上書きしない（merge）。
    batch.set(
      _groupInvites.doc(groupId),
      preview.toJson()
        ..remove('requiresApproval')
        // mergeでは省いたキーが前の値のまま残る為、未設定はnullで明示する。
        ..['iconFocal'] = card.iconFocal?.toJson()
        ..['backgroundFocal'] = card.backgroundFocal?.toJson(),
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  @override
  Future<GroupProfileCard> uploadProfileCardIcon({
    required String groupId,
    required GroupProfileCard card,
    required Uint8List bytes,
  }) async {
    final id = _groups.doc().id;
    // GIFはWebPに圧縮するとアニメーションが失われる為、圧縮をスキップして
    // 元のバイトのままアップロードする（user_repository.dartの同様の処理を参照）。
    final isGif = isGifBytes(bytes);
    final compressed = isGif ? null : await _tryCompressToWebp(bytes);
    final String extension;
    final String contentType;
    if (isGif) {
      extension = 'gif';
      contentType = 'image/gif';
    } else if (compressed != null) {
      extension = 'webp';
      contentType = 'image/webp';
    } else {
      final format = rawUploadFormatFor(bytes);
      extension = format.extension;
      contentType = format.contentType;
    }
    final path = 'groupIcons/$groupId/$id.$extension';
    final ref = _storage.ref(path);
    await ref.putData(
      compressed ?? bytes,
      SettableMetadata(contentType: contentType),
    );
    final url = await ref.getDownloadURL();

    // 差し替え前のアイコンが残っていれば削除する（ストレージの肥大化防止）。
    final previousPath = card.iconStoragePath;
    if (previousPath != null) {
      try {
        await _storage.ref(previousPath).delete();
      } catch (_) {
        // 削除失敗はアップロード自体の成否に影響させない。
      }
    }

    return card.copyWith(
      iconUrl: url,
      iconStoragePath: path,
      clearIconFocal: true,
    );
  }

  @override
  Future<GroupProfileCard> uploadProfileCardBackground({
    required String groupId,
    required GroupProfileCard card,
    required Uint8List bytes,
  }) async {
    final id = _groups.doc().id;
    final isGif = isGifBytes(bytes);
    final compressed = isGif ? null : await _tryCompressToWebp(bytes);
    final String extension;
    final String contentType;
    if (isGif) {
      extension = 'gif';
      contentType = 'image/gif';
    } else if (compressed != null) {
      extension = 'webp';
      contentType = 'image/webp';
    } else {
      final format = rawUploadFormatFor(bytes);
      extension = format.extension;
      contentType = format.contentType;
    }
    final path = 'groupBackgrounds/$groupId/$id.$extension';
    final ref = _storage.ref(path);
    await ref.putData(
      compressed ?? bytes,
      SettableMetadata(contentType: contentType),
    );
    final url = await ref.getDownloadURL();

    // 差し替え前の背景画像が残っていれば削除する（ストレージの肥大化防止）。
    final previousPath = card.backgroundImageStoragePath;
    if (previousPath != null) {
      try {
        await _storage.ref(previousPath).delete();
      } catch (_) {
        // 削除失敗はアップロード自体の成否に影響させない。
      }
    }

    return card.copyWith(
      backgroundImageUrl: url,
      backgroundImageStoragePath: path,
      clearBackgroundFocal: true,
    );
  }

  Future<Uint8List?> _tryCompressToWebp(Uint8List bytes) async {
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) return null;
    try {
      return await FlutterImageCompress.compressWithList(
        bytes,
        minWidth: 512,
        minHeight: 512,
        quality: 85,
        format: CompressFormat.webp,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<GroupInvitePreview?> getInvitePreview(String groupId) async {
    final doc = await _groupInvites.doc(groupId).get();
    if (!doc.exists) return null;
    return GroupInvitePreview.fromJson(doc.data()!);
  }

  @override
  Future<void> requestToJoin({
    required String groupId,
    required AppUser requester,
    String? token,
  }) async {
    await _functions.httpsCallable('requestToJoinGroup').call({
      'groupId': groupId,
      'token': ?token,
    });
  }

  @override
  Future<String> createInviteLink({
    required String groupId,
    int? expiryDays,
    int? maxUses,
  }) async {
    final result = await _functions.httpsCallable('createGroupInviteLink').call(
      {'groupId': groupId, 'expiryDays': expiryDays, 'maxUses': maxUses},
    );
    return (result.data as Map)['token'] as String;
  }

  @override
  Future<void> revokeInviteLink(String token) async {
    await _functions.httpsCallable('revokeGroupInviteLink').call({
      'token': token,
    });
  }

  @override
  Stream<List<GroupInviteLink>> watchInviteLinks(String groupId) {
    return _firestore
        .collection('groupInviteLinks')
        .where('groupId', isEqualTo: groupId)
        .snapshots()
        .map((snapshot) {
          final links = [
            for (final doc in snapshot.docs)
              GroupInviteLink.fromJson(doc.id, doc.data()),
          ];
          // 新しい順。並べ替えを索引に頼らず、端末側で行う。
          links.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return links;
        });
  }

  @override
  Future<GroupInviteLink?> getInviteLink(String token) async {
    final doc = await _firestore
        .collection('groupInviteLinks')
        .doc(token)
        .get();
    final data = doc.data();
    if (!doc.exists || data == null) return null;
    return GroupInviteLink.fromJson(doc.id, data);
  }

  @override
  Future<void> setRequiresApproval({
    required String groupId,
    required bool requiresApproval,
  }) async {
    final batch = _firestore.batch();
    batch.update(_groups.doc(groupId), {'requiresApproval': requiresApproval});
    batch.update(_groupInvites.doc(groupId), {
      'requiresApproval': requiresApproval,
    });
    await batch.commit();
  }

  @override
  Future<void> joinGroupWithoutApproval(String groupId, {String? token}) async {
    await _functions.httpsCallable('joinGroup').call({
      'groupId': groupId,
      'token': ?token,
    });
  }

  @override
  Future<GroupJoinRequest?> getJoinRequest({
    required String groupId,
    required String requesterId,
  }) async {
    final doc = await _joinRequestsOf(groupId).doc(requesterId).get();
    if (!doc.exists) return null;
    return GroupJoinRequest.fromJson(doc.id, doc.data()!);
  }

  @override
  Stream<List<GroupJoinRequest>> watchJoinRequests(String groupId) {
    return _joinRequestsOf(groupId)
        .where('status', isEqualTo: GroupJoinRequestStatus.pending.name)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => GroupJoinRequest.fromJson(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Future<void> dismissJoinRequest(GroupJoinRequest request) async {
    final ref = _joinRequestsOf(request.groupId).doc(request.requestId);
    // 既に削除済み（二重操作・別端末での削除）なら目的は達成済み。存在しない
    // ドキュメントのdeleteはルールの評価エラー（permission-denied）になる為、
    // 先に存在を確認する。本当に権限が無い場合のエラーは握りつぶさず、画面に出す
    // （以前は`permission-denied`を一律で握っていて、削除に失敗したのに何も
    // 表示されず一覧にも残り続けた、2026-10-13）。
    final snapshot = await ref.get();
    if (!snapshot.exists) return;
    await ref.delete();
  }

  @override
  Stream<List<GroupJoinRequest>> watchMyJoinRequests(String userId) {
    return _firestore
        .collectionGroup('joinRequests')
        .where('requesterId', isEqualTo: userId)
        .where(
          'status',
          whereIn: [
            GroupJoinRequestStatus.pending.name,
            GroupJoinRequestStatus.declined.name,
          ],
        )
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => GroupJoinRequest.fromJson(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Future<void> respondToJoinRequest({
    required GroupJoinRequest request,
    required bool accept,
    required String respondedBy,
  }) async {
    final requestRef = _joinRequestsOf(request.groupId).doc(request.requestId);

    if (!accept) {
      await requestRef.update({
        'status': GroupJoinRequestStatus.declined.name,
        'respondedAt': FieldValue.serverTimestamp(),
      });
      return;
    }

    final groupRef = _groups.doc(request.groupId);
    final groupDoc = await groupRef.get();
    final group = Group.fromJson(groupRef.id, groupDoc.data()!);
    if (group.memberIds.contains(request.requesterId)) {
      // 既にメンバー（重複承認）。リクエストの状態だけ確定させる。
      await requestRef.update({
        'status': GroupJoinRequestStatus.accepted.name,
        'respondedAt': FieldValue.serverTimestamp(),
      });
      return;
    }

    // where句はfirestore.rulesの`list`要求を満たすために必須
    // （`deleteRoom`と同じ、2026-07-29追加）。
    final roomsSnapshot = await _groups
        .doc(request.groupId)
        .collection('rooms')
        .where('memberIds', arrayContains: respondedBy)
        .get();

    // 参加時に付けるロールが有り、まだ有効（消されておらず、基準ロールでもない）なら、
    // 承認と同じ書き込みで付ける（2026-12-22）。
    String? joinRoleId = group.joinRoleId;
    if (joinRoleId != null) {
      final roleDoc = await _rolesOf(request.groupId).doc(joinRoleId).get();
      if (!roleDoc.exists || roleDoc.data()?['isEveryone'] == true) {
        joinRoleId = null;
      }
    }

    final batch = _firestore.batch();
    batch.update(requestRef, {
      'status': GroupJoinRequestStatus.accepted.name,
      'respondedAt': FieldValue.serverTimestamp(),
    });
    batch.update(groupRef, {
      'memberIds': FieldValue.arrayUnion([request.requesterId]),
      'memberRoles': {...group.memberRoles, request.requesterId: 'member'},
      // 加入前のメッセージを見せない設定の根拠になる加入時刻（2026-10-08追加、
      // firestore.rulesが`sentAt >= この値`でメッセージの読み取りを制限する）。
      'memberJoinedAt.${request.requesterId}': FieldValue.serverTimestamp(),
      if (joinRoleId != null)
        'roleAssignments.${request.requesterId}': [joinRoleId],
    });
    for (final roomDoc in roomsSnapshot.docs) {
      // 内寄合は、長が選んだ人だけが見られる為、新しいメンバーは足さない（2026-12-02）。
      if (roomDoc.data()['isPrivate'] == true) continue;
      batch.update(roomDoc.reference, {
        'memberIds': FieldValue.arrayUnion([request.requesterId]),
      });
    }
    // 談論（公開）も、広場の全員が見られる。内談論は個別に指定した人だけなので足さない
    // （2026-12-02）。
    final boardsSnapshot = await _groups
        .doc(request.groupId)
        .collection('boards')
        .where('memberIds', arrayContains: respondedBy)
        .get();
    for (final boardDoc in boardsSnapshot.docs) {
      if (boardDoc.data()['isPrivate'] == true) continue;
      batch.update(boardDoc.reference, {
        'memberIds': FieldValue.arrayUnion([request.requesterId]),
      });
    }
    // お触れ（公開）も同様（2026-12-02）。
    final noticesSnapshot = await _groups
        .doc(request.groupId)
        .collection('notices')
        .where('memberIds', arrayContains: respondedBy)
        .get();
    for (final noticeDoc in noticesSnapshot.docs) {
      if (noticeDoc.data()['isPrivate'] == true) continue;
      batch.update(noticeDoc.reference, {
        'memberIds': FieldValue.arrayUnion([request.requesterId]),
      });
    }
    await batch.commit();
    // 新規メンバーにも基準ロールの権限を反映する。
    await _recomputeMemberPermissions(request.groupId);
  }

  @override
  Future<void> leaveGroup({
    required String groupId,
    required String userId,
  }) async {
    final groupRef = _groups.doc(groupId);
    final groupDoc = await groupRef.get();
    final group = Group.fromJson(groupRef.id, groupDoc.data()!);
    if (group.ownerId == userId) {
      throw StateError('オーナーは退会出来ません');
    }

    final updatedRoles = {...group.memberRoles}..remove(userId);
    // where句はfirestore.rulesの`list`要求を満たすために必須
    // （`deleteRoom`と同じ、2026-07-29追加）。退会実行前なので、userIdは
    // まだmemberIdsに含まれている。
    final roomsSnapshot = await _groups
        .doc(groupId)
        .collection('rooms')
        .where('memberIds', arrayContains: userId)
        .get();

    final batch = _firestore.batch();
    batch.update(groupRef, {
      'memberIds': FieldValue.arrayRemove([userId]),
      'memberRoles': updatedRoles,
      'roleAssignments.$userId': FieldValue.delete(),
      'memberPermissions.$userId': FieldValue.delete(),
      'memberJoinedAt.$userId': FieldValue.delete(),
    });
    for (final roomDoc in roomsSnapshot.docs) {
      batch.update(roomDoc.reference, {
        'memberIds': FieldValue.arrayRemove([userId]),
      });
    }
    // 談論・内談論からも外れる（2026-12-02）。外れないと、退会後も読めてしまう。
    final boardsSnapshot = await groupRef
        .collection('boards')
        .where('memberIds', arrayContains: userId)
        .get();
    for (final boardDoc in boardsSnapshot.docs) {
      batch.update(boardDoc.reference, {
        'memberIds': FieldValue.arrayRemove([userId]),
      });
    }
    // お触れ・内お触れからも外れる（2026-12-02）。
    final noticesSnapshot = await groupRef
        .collection('notices')
        .where('memberIds', arrayContains: userId)
        .get();
    for (final noticeDoc in noticesSnapshot.docs) {
      batch.update(noticeDoc.reference, {
        'memberIds': FieldValue.arrayRemove([userId]),
      });
    }
    await batch.commit();
  }

  @override
  Future<List<PublicPlaza>> listPublicPlazas({
    PublicPlazaLanguage? language,
    required PublicPlazaSort sort,
  }) async {
    Query<Map<String, dynamic>> query = _firestore.collection('publicPlazas');
    if (language != null) {
      query = query.where('language', isEqualTo: language.name);
    }
    query = query
        .orderBy(
          sort == PublicPlazaSort.popular ? 'memberCount' : 'publishedAt',
          descending: true,
        )
        .limit(200);
    final snapshot = await query.get();
    return [
      for (final doc in snapshot.docs) PublicPlaza.fromJson(doc.id, doc.data()),
    ];
  }

  @override
  Future<void> setGroupPublic({
    required String groupId,
    required bool isPublic,
    PublicPlazaLanguage? language,
  }) async {
    await _functions.httpsCallable('setGroupPublic').call({
      'groupId': groupId,
      'isPublic': isPublic,
      if (language != null) 'language': language.name,
    });
  }

  @override
  Future<void> removeMember({
    required String groupId,
    required String userId,
    required bool ban,
  }) async {
    await _functions.httpsCallable('removeGroupMember').call({
      'groupId': groupId,
      'userId': userId,
      'ban': ban,
    });
  }

  @override
  Future<void> unbanMember({
    required String groupId,
    required String userId,
  }) async {
    await _functions.httpsCallable('unbanGroupMember').call({
      'groupId': groupId,
      'userId': userId,
    });
  }

  @override
  Stream<List<String>> watchBannedUserIds(String groupId) {
    return _groups
        .doc(groupId)
        .collection('bans')
        .snapshots()
        .map((snapshot) => [for (final doc in snapshot.docs) doc.id]);
  }

  DocumentReference<Map<String, dynamic>> _timeoutRef(
    String groupId,
    String userId,
  ) => _groups.doc(groupId).collection('timeouts').doc(userId);

  @override
  Stream<DateTime?> watchMemberTimeout({
    required String groupId,
    required String userId,
  }) {
    return _timeoutRef(groupId, userId).snapshots().map((doc) {
      final until = doc.data()?['until'];
      return until is Timestamp ? until.toDate() : null;
    });
  }

  @override
  Future<void> setMemberTimeout({
    required String groupId,
    required String userId,
    required String byUserId,
    required Duration duration,
  }) async {
    await _timeoutRef(groupId, userId).set({
      'until': Timestamp.fromDate(DateTime.now().add(duration)),
      'by': byUserId,
      'at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> clearMemberTimeout({
    required String groupId,
    required String userId,
  }) async {
    await _timeoutRef(groupId, userId).delete();
  }

  CollectionReference<Map<String, dynamic>> _rolesOf(String groupId) =>
      _groups.doc(groupId).collection('roles');

  @override
  Stream<List<GroupRole>> watchRoles(String groupId) {
    // watchRoomsと同じ理由でorderBy('createdAt')は使わない（作成直後、
    // サーバー側でserverTimestamp()が解決するまでの一瞬、ローカルの
    // 保留中書き込みがcreatedAt=nullとして扱われ、orderByクエリの結果から
    // 除外されてしまうため）。
    return _rolesOf(groupId).snapshots().map((snapshot) {
      final roles =
          snapshot.docs
              .map((doc) => GroupRole.fromJson(doc.id, doc.data()))
              .toList()
            ..sort(
              (a, b) => (a.createdAt?.millisecondsSinceEpoch ?? 0).compareTo(
                b.createdAt?.millisecondsSinceEpoch ?? 0,
              ),
            );
      return roles;
    });
  }

  @override
  Future<GroupRole> createRole({
    required String groupId,
    required String name,
    required int? color,
    required Set<String> permissions,
  }) async {
    final roleRef = _rolesOf(groupId).doc();
    final role = GroupRole(
      roleId: roleRef.id,
      groupId: groupId,
      name: name,
      color: color,
      permissions: permissions,
    );
    await roleRef.set(role.toJson());
    // 新規ロールを優先順位（色の適用順）の最後尾に追加する。
    await _groups.doc(groupId).update({
      'rolePriority': FieldValue.arrayUnion([roleRef.id]),
    });
    return role;
  }

  @override
  Future<void> updateRole({
    required String groupId,
    required String roleId,
    required String name,
    required int? color,
    required Set<String> permissions,
  }) async {
    await _rolesOf(groupId).doc(roleId).update({
      'name': name,
      'color': color,
      'permissions': permissions.toList(),
    });
    // 権限が変わった可能性がある為、このロールを持つメンバー（基準ロール
    // なら全メンバー）の実効権限を再計算する。
    await _recomputeMemberPermissions(groupId);
  }

  @override
  Future<void> deleteRole({
    required String groupId,
    required String roleId,
    required String requestedBy,
  }) async {
    await _rolesOf(groupId).doc(roleId).delete();

    final groupRef = _groups.doc(groupId);
    final groupDoc = await groupRef.get();
    final group = Group.fromJson(groupRef.id, groupDoc.data()!);

    // このロールを付与されていたメンバーから外し、広場全体の優先順位からも除去する。
    final groupUpdate = <String, dynamic>{
      'rolePriority': FieldValue.arrayRemove([roleId]),
      // 参加時に付けるロールだった時は、指定も外す（2026-12-22）。
      if (group.joinRoleId == roleId) 'joinRoleId': FieldValue.delete(),
    };
    for (final entry in group.roleAssignments.entries) {
      if (entry.value.contains(roleId)) {
        groupUpdate['roleAssignments.${entry.key}'] = FieldValue.arrayRemove([
          roleId,
        ]);
      }
    }
    await groupRef.update(groupUpdate);

    // 寄合毎の優先順位上書きからも除去する。where句はfirestore.rulesの
    // `list`要求を満たすために必須（`deleteRoom`と同じ、2026-07-29追加）。
    final roomsSnapshot = await groupRef
        .collection('rooms')
        .where('memberIds', arrayContains: requestedBy)
        .get();
    for (final roomDoc in roomsSnapshot.docs) {
      final override = roomDoc.data()['rolePriorityOverride'];
      if (override is List && override.contains(roleId)) {
        await roomDoc.reference.update({
          'rolePriorityOverride': FieldValue.arrayRemove([roleId]),
        });
      }
    }

    await _recomputeMemberPermissions(groupId);
  }

  @override
  Future<void> assignRole({
    required String groupId,
    required String userId,
    required String roleId,
  }) async {
    await _groups.doc(groupId).update({
      'roleAssignments.$userId': FieldValue.arrayUnion([roleId]),
    });
    await _recomputeMemberPermissions(groupId);
  }

  @override
  Future<void> unassignRole({
    required String groupId,
    required String userId,
    required String roleId,
  }) async {
    await _groups.doc(groupId).update({
      'roleAssignments.$userId': FieldValue.arrayRemove([roleId]),
    });
    await _recomputeMemberPermissions(groupId);
  }

  @override
  Future<void> setJoinRole({
    required String groupId,
    required String? roleId,
  }) => _groups.doc(groupId).update({
    'joinRoleId': roleId ?? FieldValue.delete(),
  });

  @override
  Future<void> setRolePriority({
    required String groupId,
    required List<String> roleIds,
  }) async {
    await _groups.doc(groupId).update({'rolePriority': roleIds});
  }

  @override
  Future<void> setRoomRolePriorityOverride({
    required String groupId,
    required String roomId,
    required List<String>? roleIds,
  }) async {
    await _roomRef(groupId, roomId).update({'rolePriorityOverride': roleIds});
  }

  @override
  Future<void> setRoomOrder({
    required String groupId,
    required List<String> roomIds,
  }) async {
    await _groups.doc(groupId).update({'roomOrder': roomIds});
  }

  @override
  Future<void> setBoardOrder({
    required String groupId,
    required List<String> boardIds,
  }) async {
    await _groups.doc(groupId).update({'boardOrder': boardIds});
  }

  @override
  Future<void> setItemOrder({
    required String groupId,
    required List<String> itemIds,
  }) async {
    await _groups.doc(groupId).update({
      'itemOrder': itemIds,
      'roomOrder': [
        for (final id in itemIds)
          if (!id.startsWith('board:') && !id.startsWith('notice:')) id,
      ],
      'boardOrder': [
        for (final id in itemIds)
          if (id.startsWith('board:')) id.substring('board:'.length),
      ],
      'noticeOrder': [
        for (final id in itemIds)
          if (id.startsWith('notice:')) id.substring('notice:'.length),
      ],
    });
  }

  @override
  Future<void> setRoomCustomSettingsEnabled({
    required String groupId,
    required String roomId,
    required bool enabled,
  }) async {
    await _roomRef(groupId, roomId).update({'customSettingsEnabled': enabled});
  }

  @override
  Future<void> setHistoryVisibleToNewMembers({
    required String groupId,
    required bool enabled,
  }) async {
    await _groups.doc(groupId).update({'historyVisibleToNewMembers': enabled});
  }

  @override
  Future<void> setRoomHistoryVisibleOverride({
    required String groupId,
    required String roomId,
    required bool? enabled,
  }) async {
    await _roomRef(groupId, roomId).update({'historyVisibleOverride': enabled});
  }

  @override
  Future<void> setRoomPostOverrides({
    required String groupId,
    required String roomId,
    required List<String> denyRoleIds,
    required List<String> allowRoleIds,
  }) async {
    // 同じロールが両方に入っていたら、許可を残す（許可が禁止に勝つ規則と同じ）。
    final deny = [
      for (final id in denyRoleIds.toSet())
        if (!allowRoleIds.contains(id)) id,
    ];
    await _roomRef(groupId, roomId).update({
      'postDenyRoleIds': deny,
      'postAllowRoleIds': allowRoleIds.toSet().toList(),
    });
  }

  @override
  Future<void> setRoomReadReceiptsEnabledOverride({
    required String groupId,
    required String roomId,
    required bool? enabled,
  }) async {
    await _roomRef(
      groupId,
      roomId,
    ).update({'readReceiptsEnabledOverride': enabled});
    if (enabled == false) {
      final messagesRef = _roomRef(groupId, roomId).collection('messages');
      await _clearAllReadReceipts(messagesRef);
    }
  }

  @override
  Future<void> setRoomReadReceiptsCountOnlyOverride({
    required String groupId,
    required String roomId,
    required bool? countOnly,
  }) async {
    await _roomRef(
      groupId,
      roomId,
    ).update({'readReceiptsCountOnlyOverride': countOnly});
  }

  @override
  Future<void> transferOwnership({
    required String groupId,
    required String newOwnerId,
  }) async {
    await _groups.doc(groupId).update({'ownerId': newOwnerId});
  }

  @override
  Future<void> deleteGroup({
    required String groupId,
    required String requestedBy,
  }) async {
    final groupRef = _groups.doc(groupId);
    final groupDoc = await groupRef.get();
    final data = groupDoc.data();
    if (data == null) return;
    final group = Group.fromJson(groupRef.id, data);
    if (group.ownerId != requestedBy) {
      throw StateError('広場の削除は長のみ実行出来ます');
    }

    // watchRooms/deleteRoomと同じ理由でwhere句が必須（list操作の
    // firestore.rules要求を満たすため）。長は必ず全ての寄合のmemberIdsに
    // 含まれる（createRoomが作成時点のgroup.memberIds全員を登録する為）。
    final roomsSnapshot = await groupRef
        .collection('rooms')
        .where('memberIds', arrayContains: requestedBy)
        .get();
    for (final roomDoc in roomsSnapshot.docs) {
      // deleteRoomと同じ「マーカー→カスケード削除」パターン。このマーカーが
      // 無いとメッセージの物理削除がfirestore.rulesで許可されない。
      await roomDoc.reference.update({'roomDeletionRequestedBy': requestedBy});
      final messagesRef = roomDoc.reference.collection('messages');
      while (true) {
        final snapshot = await messagesRef.limit(400).get();
        if (snapshot.docs.isEmpty) break;
        final batch = _firestore.batch();
        for (final doc in snapshot.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
      await roomDoc.reference.delete();
    }

    final rolesSnapshot = await _rolesOf(groupId).get();
    if (rolesSnapshot.docs.isNotEmpty) {
      final batch = _firestore.batch();
      for (final doc in rolesSnapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }

    // カスタム絵文字（2026-12-01）。文書と画像を消す。画像が消せなくても、広場の削除は続ける。
    final emojisSnapshot = await groupRef.collection('emojis').get();
    for (final doc in emojisSnapshot.docs) {
      final path = doc.data()['storagePath'];
      await doc.reference.delete();
      if (path is String && path.isNotEmpty) {
        try {
          await _storage.ref(path).delete();
        } catch (_) {}
      }
    }

    await groupRef.delete();
  }

  /// [Group.memberPermissions]（userId -> 有効な権限文字列のリスト）を、
  /// 現在のロール定義・付与状況から再計算して書き込む。firestore.rulesが
  /// ロールドキュメントを跨いで動的に権限を判定出来ない為の非正規化
  /// （`Room.memberIds`が`Group.memberIds`を非正規化して持つのと同じ設計）。
  /// 対象人数が小規模な想定の為、常に全メンバー分をまとめて再計算する。
  Future<void> _recomputeMemberPermissions(String groupId) async {
    final groupRef = _groups.doc(groupId);
    final groupDoc = await groupRef.get();
    if (!groupDoc.exists) return;
    final group = Group.fromJson(groupRef.id, groupDoc.data()!);

    final rolesSnapshot = await _rolesOf(groupId).get();
    final roles = rolesSnapshot.docs
        .map((d) => GroupRole.fromJson(d.id, d.data()))
        .toList();
    final rolesById = {for (final role in roles) role.roleId: role};
    final everyoneRole = roles.firstWhereOrNull((r) => r.isEveryone);

    final memberPermissions = <String, List<String>>{
      for (final userId in group.memberIds)
        userId: {
          ...?everyoneRole?.permissions,
          for (final roleId
              in group.roleAssignments[userId] ?? const <String>[])
            ...?rolesById[roleId]?.permissions,
        }.toList(),
    };

    await groupRef.update({'memberPermissions': memberPermissions});
  }
}
