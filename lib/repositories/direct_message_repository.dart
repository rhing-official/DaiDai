import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'pending_last_message_at.dart';
import '../utils/user_watch_log.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show ValueChanged;

import '../utils/resilient_rooms_stream.dart';
import '../utils/reserve_sent_at.dart';
import '../models/app_user.dart';
import '../models/direct_message.dart';
import '../models/dm_room.dart';
import '../models/group_emoji.dart';
import '../models/standard_emoji.dart';
import '../models/image_send_quality.dart';
import '../models/message.dart';
import '../models/message_cursor.dart';
import '../utils/attachment_upload.dart';
import '../utils/scheduled_send.dart';
import '../utils/last_message_update.dart';

/// 一対の一覧の並び（寄合・談論・お触れ）を、保存するフィールドへ分ける。
Map<String, List<String>> dmItemOrderFields(List<String> itemIds) => {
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
};

abstract class DirectMessageRepository {
  /// 2人のuserから一対を取得する。無ければ作成する
  /// （既定の寄合「メイン」も同時に1件作る）。
  Future<DirectMessage> getOrCreateDirectMessage(AppUser a, AppUser b);

  /// dmId単体からDirectMessageを取得する（プッシュ通知タップでの
  /// ディープリンク等、IDしか持たない場面向け。参加者でない/存在しない場合
  /// はnull、2026-09-02追加）。
  Future<DirectMessage?> getDirectMessage(String dmId);

  /// dmId単体のDirectMessageドキュメントをリアルタイムに購読する
  /// （`DmSettingsPopup`等、開いている間も`roomsEnabled`等の変更を反映する
  /// 必要がある画面で使う。`GroupRepository.watchGroup`と同じ設計、
  /// 2026-09-14追加）。
  Stream<DirectMessage?> watchDirectMessage(String dmId);

  /// 自分が参加している一対一覧を、最終メッセージが新しい順に取得する。
  Stream<List<DirectMessage>> watchDirectMessages(String userId);

  /// この一対の寄合（テキストチャンネル）一覧を作成順に購読する。[userId]は
  /// 呼び出し元本人のuserId（firestore.rulesの`list`操作はクエリ自体に
  /// ルールと同じ条件の`where`句が無いと要求全体を拒否する為、クエリ側にも
  /// `participants`のarray-contains条件を付ける必要がある。
  /// `GroupRepository.watchRooms`参照）。
  Stream<List<DmRoom>> watchRooms({
    required String dmId,
    required String userId,
  });

  /// 新しい寄合を作成する（参加者ならどちらでも実行可能、確認不要）。
  Future<DmRoom> createRoom({required String dmId, required String name});

  /// 寄合の名前を変更する（参加者ならどちらでも実行可能）。
  Future<void> renameRoom({
    required String dmId,
    required String roomId,
    required String name,
  });

  /// 一対の寄合機能（複数寄合）をオン/オフする（参加者ならどちらでも実行
  /// 可能、双方向）。オフにする場合は寄合が1つだけの時のみ許可し、複数
  /// 残っている場合は[StateError]を投げる（`GroupRepository.setRoomsEnabled`
  /// と同じ設計、2026-09-14変更。以前はオンへの変更のみ許可する一方向
  /// 仕様で、加えて独立した`roomFeatureDisabled`という3択目のフィールドも
  /// あったが、この1つのオン/オフに統合した）。
  Future<void> setRoomsEnabled(
    String dmId, {
    required bool enabled,
    required String requestedBy,
  });

  /// 寄合一覧（サイドバー）の表示順を設定する（寄合idの並び、
  /// 参加者ならどちらでも実行可能、2026-09-08追加）。
  Future<void> setRoomOrder({
    required String dmId,
    required List<String> roomIds,
  });

  /// 談論の表示順を設定する（談論idの並び、参加者ならどちらでも、2026-12-02追加）。
  Future<void> setBoardOrder({
    required String dmId,
    required List<String> boardIds,
  });

  /// 寄合と談論を、種別をまたいで1本に並べた順を保存する（項目idの並び、2026-12-02追加）。
  /// 項目idは、寄合はそのid、談論は`board:`＋id、お触れは`notice:`＋id。`roomOrder`・
  /// `boardOrder`・`noticeOrder`も一緒に書く。
  Future<void> setItemOrder({
    required String dmId,
    required List<String> itemIds,
  });

  /// 寄合を削除する。全メッセージも物理削除する。この一対の最後の1つの
  /// 寄合は削除出来ない（[StateError]を投げる）。
  Future<void> deleteRoom({
    required String dmId,
    required String roomId,
    required String requestedBy,
  });

  Stream<List<Message>> watchMessages(String dmId, String roomId);

  /// [before]（[watchMessages]のライブ窓、又は前回の続き）より古い
  /// メッセージを最大[limit]件、新しい順に1回だけ取得する（2026-10-06追加、
  /// 件数ベースのページネーション。従来の日単位から変更）。ライブ購読は
  /// せず、過去分は静的なスナップショットのまま（編集・リアクション等の
  /// 反映は`ChatRoomMessageCacheEntry.afterMutation`が再取得で補う）。
  Future<List<Message>> loadOlderMessages({
    required String dmId,
    required String roomId,
    required MessageCursor before,
    int limit = kMessagePageSize,
  });

  /// [watchMessages]の直近50件に含まれない古い返信先へジャンプする際に使う。
  /// 指定した[messageId]を含む前後合わせて最大[contextSize]*2件を1回だけ
  /// 取得する（購読はしない）。対象メッセージが既に削除済みの場合は空を返す。
  Future<List<Message>> getMessagesAround({
    required String dmId,
    required String roomId,
    required String messageId,
    int contextSize = 25,
  });

  /// 語らい検索（`talks_search.dart`）のメッセージ内容検索用に、直近
  /// [limit]件のメッセージを1回だけ取得する（2026-09-12追加、購読はしない）。
  /// サーバー側の全文検索インデックスは持たない方針（プライバシーファースト
  /// ＋フェーズ2のE2E暗号化方針と矛盾する為）の為、ここでFirestoreから
  /// バルク取得した結果をクライアント側で`content`の部分一致フィルタに
  /// かける（`TalksMessageSearchSession`参照）。
  Future<List<Message>> getRecentMessagesForSearch({
    required String dmId,
    required String roomId,
    int limit = 200,
  });

  /// 指定した1件のメッセージの最新状態を1回だけ取得する（2026-08-21追加）。
  /// [loadOlderMessages]で読み込んだ過去分はライブ購読しない静的な
  /// スナップショットの為、その中のメッセージへ編集・リアクション等を
  /// 行った直後にローカル側の表示を更新する目的で使う。既に物理削除済み
  /// （送信取り消し等）ならnullを返す。
  Future<Message?> getMessage({
    required String dmId,
    required String roomId,
    required String messageId,
  });

  Future<void> sendTextMessage({
    required String dmId,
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
    required String dmId,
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
    required String dmId,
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
    required String dmId,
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
    required String dmId,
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
    required String dmId,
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
    required String dmId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String pollId,
    required String pollQuestion,
  });

  /// 共有ノートを作成した際、その寄合に通知メッセージを送る（2026-09-06
  /// 追加）。タップするとノートの全画面エディタを開けるよう[noteId]を持たせる。
  Future<void> sendNoteCreatedMessage({
    required String dmId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String noteId,
    required String noteTitle,
  });

  /// 送信済みテキストメッセージの本文を編集する（本文編集のみ・時間制限なし）。
  Future<void> editMessage({
    required String dmId,
    required String roomId,
    required String messageId,
    required String newContent,
  });

  /// 自分が送ったメッセージを、相手側にも痕跡を残さず完全に削除する
  /// （物理削除）。このメッセージを引用返信している他のメッセージがあれば、
  /// それらのreplyTo系フィールドも同時にクリアする。
  ///
  /// [userId]は取り消す本人。最終メッセージの表示を直す時に、自分が参加している寄合だけを
  /// 調べるために使う（寄合の一覧取得は`participants`の絞り込み条件が無いと権限エラーになる）。
  Future<void> unsendMessage({
    required String dmId,
    required String roomId,
    required String messageId,
    required String userId,
  });

  /// 自分のこのメッセージへのリアクションを、呼び出し側が計算済みの
  /// 完全な絵文字リストで上書きする（空リストなら解除。2026-08-05変更、
  /// 以前は単一絵文字の設定/解除だったが、複数の異なる絵文字を同時に
  /// 持てるようになった為、差分ではなく完全なリストを渡す形にした）。
  Future<void> setReaction({
    required String dmId,
    required String roomId,
    required String messageId,
    required String userId,
    required List<String> emojis,
  });

  /// メッセージをピン留めする（参加者ならどちらでも実行可能）。
  Future<void> pinMessage({
    required String dmId,
    required String roomId,
    required String messageId,
  });

  /// メッセージのピン留めを解除する（参加者ならどちらでも実行可能）。
  Future<void> unpinMessage({
    required String dmId,
    required String roomId,
    required String messageId,
  });

  /// 指定したメッセージ群に、自分（[userId]）が読んだ記録を追加する。
  Future<void> markMessagesRead({
    required String dmId,
    required String roomId,
    required String userId,
    required List<String> messageIds,
  });

  /// 選択したメッセージ群を、自分（[userId]）のアカウントから見えなくする
  /// （実際にはサーバーから削除せず、相手には引き続き見える）。会話履歴が
  /// 増えすぎた場合の整理を助ける機能。一対の参加者（2人）両方が同じ
  /// メッセージを削除し終えた時点で、この呼び出しの中でサーバーからも
  /// 物理削除する。
  Future<void> hideMessagesForMe({
    required String dmId,
    required String roomId,
    required String userId,
    required List<String> messageIds,
  });

  /// 絶縁（友達関係の解消・会話履歴の完全削除）を提案し、相手の同意待ちにする。
  Future<void> proposeSeverance({required String dmId, required String userId});

  /// 自分が出した絶縁の提案を取り消す。
  Future<void> cancelSeverance(String dmId);

  /// 相手からの絶縁の提案を拒否（辞退）する（2026-10-11追加）。提案を
  /// クリアし、提案者に「拒否された」と伝えるため[userId]を拒否者として
  /// 記録する（[DirectMessage.severanceDeclinedBy]）。
  Future<void> declineSeverance({required String dmId, required String userId});

  /// 提案者が「相手が絶縁を拒否しました」バナーを確認して閉じる（2026-10-11）。
  Future<void> dismissSeveranceDeclined(String dmId);

  /// 相手からの絶縁の提案に同意し、実際に絶縁を実行する。全寄合・全メッセージ・
  /// 双方のfriends関係・friendRequests・この一対自体を物理削除する
  /// （復元不可）。[proposeSeverance]した本人以外の参加者のみ呼べる
  /// （Firestoreルールで強制、詳細はfirestore.rules参照）。
  Future<void> acceptSeverance({
    required String dmId,
    required String currentUserId,
    required String otherUserId,
  });

  /// 既読機能のオン/オフの変更を提案する（一対共有の1つの設定。個人毎の
  /// 非公開設定ではない）。提案は常に現在の値を反転させることを意味する。
  /// 相手が[acceptReadReceiptsToggle]で承認するまで反映されない。
  Future<void> proposeReadReceiptsToggle({
    required String dmId,
    required String userId,
  });

  /// 既読オン/オフの変更提案を取り消す（自分が提案した場合）、又は
  /// 辞退する（相手からの提案に同意しない場合）。どちらも同じくフラグを
  /// クリアするだけ。
  Future<void> cancelReadReceiptsToggleProposal(String dmId);

  /// 相手からの既読オン/オフの変更提案に同意し、実際に反映する。オフに
  /// する提案だった場合は、続けてこの一対の全寄合・両参加者分の既読履歴を
  /// サーバーから削除する。[proposeReadReceiptsToggle]した本人以外の
  /// 参加者のみ呼べる（firestore.rulesで強制）。
  Future<void> acceptReadReceiptsToggle({
    required String dmId,
    required String currentUserId,
  });

  /// アカウント削除通知メッセージの「いいえ」。以後はい/いいえボタンを
  /// 表示しないようにするだけで、他には何もしない。
  Future<void> declineAccountDeletionNotice({
    required String dmId,
    required String roomId,
    required String messageId,
  });

  /// アカウント削除通知メッセージの「はい」（確認ダイアログの上で呼ばれる）。
  /// 相手のアカウントが既に削除されている場合のみ実行出来る
  /// （[DirectMessage.accountDeletedUserId]、firestore.rulesで強制）。
  /// この一対の全寄合・全メッセージとドキュメント自体を物理削除する。
  /// [userId]は呼び出し元本人のuserId（`rooms`サブコレクションの
  /// 絞り込み無し`.get()`が`list`操作としてfirestore.rulesにpermission-denied
  /// される問題を避ける為、`DirectMessageRepository.watchRooms`と同じ
  /// 理由で必要。他の`rooms`一括操作系メソッド全般に共通する制約）。
  Future<void> deleteDmAfterAccountDeletion(
    String dmId, {
    required String userId,
  });
}

class FirestoreDirectMessageRepository implements DirectMessageRepository {
  FirestoreDirectMessageRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  CollectionReference<Map<String, dynamic>> get _directMessages =>
      _firestore.collection('directMessages');

  DocumentReference<Map<String, dynamic>> _dmRoomRef(
    String dmId,
    String roomId,
  ) {
    return _directMessages.doc(dmId).collection('rooms').doc(roomId);
  }

  @override
  Future<DirectMessage> getOrCreateDirectMessage(AppUser a, AppUser b) async {
    final dmId = DirectMessage.idFor(a.userId, b.userId);
    final ref = _directMessages.doc(dmId);
    final doc = await ref.get();

    if (doc.exists) {
      final data = doc.data()!;
      // 絞り込み無しの一覧取得は、firestore.rulesの`rooms`の読み取り条件（参加者であること）を
      // クエリ自体が満たすと証明できず`permission-denied`になる。自分が参加する寄合に絞る
      // （`watchRooms`と同じ、2026-11-07修正。プロフィールカードの飛行機ボタンが失敗していた）。
      final existingRooms = await ref
          .collection('rooms')
          .where('participants', arrayContains: a.userId)
          .limit(1)
          .get();
      if (existingRooms.docs.isNotEmpty) {
        return DirectMessage.fromJson(dmId, data);
      }
      // 複数寄合機能移行時（migrateDirectMessagesToRoomsOnce、実行後ソースから
      // 削除済み）は、当時メッセージが1件も無かった一対を移行対象から漏らして
      // おり、寄合が1件も無今ま取り残されたドキュメントが存在した
      // （一対の一覧が丸ごと表示されなくなる不具合の原因、watchDirectMessages
      // 参照）。ここで気付いた時点で「メイン」寄合を作って補修する。
      final repairedRoomRef = ref.collection('rooms').doc();
      final existingParticipants = List<String>.from(
        data['participants'] as List? ?? [a.userId, b.userId],
      );
      final repairedRoom = DmRoom(
        roomId: repairedRoomRef.id,
        dmId: dmId,
        name: 'メイン',
        participants: existingParticipants,
      );
      await repairedRoomRef.set(repairedRoom.toJson());
      return DirectMessage.fromJson(dmId, data);
    }

    final roomRef = ref.collection('rooms').doc();
    final participants = [a.userId, b.userId];
    final dm = DirectMessage(
      dmId: dmId,
      participants: participants,
      participantRhingSeeds: {a.userId: a.rhingSeed, b.userId: b.rhingSeed},
      // 一対は常に単一モードで作られる（FriendRepository.respondと同じ、
      // 2026-07-29追加）。
      roomsEnabled: false,
    );
    final room = DmRoom(
      roomId: roomRef.id,
      dmId: dmId,
      name: 'メイン',
      participants: participants,
    );

    final batch = _firestore.batch();
    batch.set(ref, dm.toJson());
    batch.set(roomRef, room.toJson());
    await batch.commit();
    return dm;
  }

  @override
  Future<DirectMessage?> getDirectMessage(String dmId) async {
    try {
      final doc = await _directMessages.doc(dmId).get();
      if (!doc.exists) return null;
      return DirectMessage.fromJson(doc.id, doc.data()!);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
  }

  @override
  Stream<DirectMessage?> watchDirectMessage(String dmId) {
    return _directMessages
        .doc(dmId)
        .snapshots()
        .map(
          (doc) =>
              doc.exists ? DirectMessage.fromJson(doc.id, doc.data()!) : null,
        );
  }

  @override
  Stream<List<DirectMessage>> watchDirectMessages(String userId) {
    // watchRoomsと同じ理由でorderBy('lastMessageAt')は使わない。まだ
    // メッセージを1件も送っていない作成直後の一対はlastMessageAtが
    // 常にnullのままの為、orderByを付けるとFirestoreのクエリ結果から
    // 恒久的に除外され、一対の一覧に一切表示されなくなってしまっていた。
    // 診断（2026-12-22）: 一覧の通知が届いたかを、最初の4件だけ残す。
    // 相手の名前・アイコンが出ない件で、一覧そのものが届いていないのかを見分ける為。
    final startedAt = DateTime.now();
    var seen = 0;
    UserWatchLog.instance.record('dmList listen');
    return _directMessages
        .where('participants', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
          if (seen < 4) {
            seen++;
            UserWatchLog.instance.record(
              'dmList snapshot',
              detail:
                  'docs=${snapshot.docs.length} fromCache=${snapshot.metadata.isFromCache} afterMs=${DateTime.now().difference(startedAt).inMilliseconds}',
            );
          }
          final dms = <DirectMessage>[];
          for (final doc in snapshot.docs) {
            try {
              dms.add(
                DirectMessage.fromJson(
                  doc.id,
                  dataWithPendingLastMessageAt(doc),
                ),
              );
            } catch (_) {
              // 過去の移行漏れで不完全なドキュメントが混ざっていても一覧全体を
              // 巻き込まないよう、その1件だけ読み飛ばす
              // （getOrCreateDirectMessageが次に開かれた際に自己修復する）。
            }
          }
          dms.sort(
            (a, b) => (b.lastMessageAt?.millisecondsSinceEpoch ?? 0).compareTo(
              a.lastMessageAt?.millisecondsSinceEpoch ?? 0,
            ),
          );
          return dms;
        });
  }

  @override
  Stream<List<DmRoom>> watchRooms({
    required String dmId,
    required String userId,
  }) {
    // Firestoreの`orderBy`はソート対象フィールドを持たないドキュメントを
    // 結果から除外してしまう（作成直後、serverTimestamp()がサーバー側で
    // 解決するまでの一瞬もローカルではcreatedAt=null扱いになり同様に除外
    // される）。`GroupRepository.watchRooms`と同じくクライアント側ソート
    // に変更して回避する。
    //
    // where('participants', arrayContains: userId)はfirestore.rulesの`list`
    // 要求を満たすために必須（`GroupRepository.watchRooms`のコメント参照）。
    final query = _directMessages
        .doc(dmId)
        .collection('rooms')
        .where('participants', arrayContains: userId);
    List<DmRoom> parse(QuerySnapshot<Map<String, dynamic>> snapshot) =>
        snapshot.docs.map((doc) => DmRoom.fromJson(doc.id, doc.data())).toList()
          ..sort(
            (a, b) => (a.createdAt?.millisecondsSinceEpoch ?? 0).compareTo(
              b.createdAt?.millisecondsSinceEpoch ?? 0,
            ),
          );
    // キャッシュ由来の0件で空のまま止まらないよう、サーバー由来を待つ
    // （`resilientRooms`、2026-11-17。Androidで承認直後の一対が開けなかった件の防御）。
    return resilientRooms<DmRoom>(
      tag: 'dm=$dmId',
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

  @override
  Future<DmRoom> createRoom({
    required String dmId,
    required String name,
  }) async {
    final dmDoc = await _directMessages.doc(dmId).get();
    final participants = List<String>.from(
      dmDoc.data()?['participants'] as List? ?? const [],
    );
    final roomRef = _directMessages.doc(dmId).collection('rooms').doc();
    final room = DmRoom(
      roomId: roomRef.id,
      dmId: dmId,
      name: name,
      participants: participants,
    );
    await roomRef.set(room.toJson());
    return room;
  }

  @override
  Future<void> renameRoom({
    required String dmId,
    required String roomId,
    required String name,
  }) async {
    await _directMessages.doc(dmId).collection('rooms').doc(roomId).update({
      'name': name,
    });
  }

  @override
  Future<void> setRoomsEnabled(
    String dmId, {
    required bool enabled,
    required String requestedBy,
  }) async {
    if (!enabled) {
      // watchRooms/deleteRoomと同じ理由でwhere句が必須（list操作の
      // firestore.rules要求を満たすため、`GroupRepository.setRoomsEnabled`
      // 参照）。
      final roomsSnapshot = await _directMessages
          .doc(dmId)
          .collection('rooms')
          .where('participants', arrayContains: requestedBy)
          .get();
      if (roomsSnapshot.docs.length > 1) {
        throw StateError('寄合が複数あるため単一モードに戻せません');
      }
    }
    await _directMessages.doc(dmId).update({'roomsEnabled': enabled});
  }

  @override
  Future<void> setRoomOrder({
    required String dmId,
    required List<String> roomIds,
  }) async {
    await _directMessages.doc(dmId).update({'roomOrder': roomIds});
  }

  @override
  Future<void> setBoardOrder({
    required String dmId,
    required List<String> boardIds,
  }) async {
    await _directMessages.doc(dmId).update({'boardOrder': boardIds});
  }

  @override
  Future<void> setItemOrder({
    required String dmId,
    required List<String> itemIds,
  }) async {
    await _directMessages.doc(dmId).update(dmItemOrderFields(itemIds));
  }

  @override
  Future<void> deleteRoom({
    required String dmId,
    required String roomId,
    required String requestedBy,
  }) async {
    // watchRoomsと同じ理由でorderBy('createdAt')は使わない。where句は
    // ソートではなくfirestore.rulesの`list`要求を満たすために必須
    // （このwhere句が無いと、rooms=0のpermission-deniedによりこのメソッド
    // 全体が最初のget()で例外を投げ、寄合が削除されないまま残り続けて
    // いた不具合の原因、2026-07-29発覚・修正）。
    final roomsSnapshot = await _directMessages
        .doc(dmId)
        .collection('rooms')
        .where('participants', arrayContains: requestedBy)
        .get();
    if (roomsSnapshot.docs.length <= 1) {
      throw StateError('最後の1つの寄合は削除出来ません');
    }

    final roomRef = _dmRoomRef(dmId, roomId);
    // 削除の実行者を記録するマーカーを立てる。これを根拠に、以降の
    // メッセージ物理削除がfirestore.rules上許可される
    // （severance/既読オフと同じ「マーカー→カスケード削除」パターン）。
    await roomRef.update({'deletionRequestedBy': requestedBy});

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

  @override
  Stream<List<Message>> watchMessages(String dmId, String roomId) {
    return _dmRoomRef(dmId, roomId)
        .collection('messages')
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
  Future<List<Message>> loadOlderMessages({
    required String dmId,
    required String roomId,
    required MessageCursor before,
    int limit = kMessagePageSize,
  }) async {
    final snapshot = await _dmRoomRef(dmId, roomId)
        .collection('messages')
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
  Future<List<Message>> getMessagesAround({
    required String dmId,
    required String roomId,
    required String messageId,
    int contextSize = 25,
  }) async {
    final messagesRef = _dmRoomRef(dmId, roomId).collection('messages');
    final targetDoc = await messagesRef.doc(messageId).get();
    final targetData = targetDoc.data();
    if (targetData == null) return [];
    final targetSentAt = targetData['sentAt'] as Timestamp?;
    if (targetSentAt == null) return [];

    final olderAndTarget = await messagesRef
        .orderBy('sentAt', descending: true)
        .where('sentAt', isLessThanOrEqualTo: targetSentAt)
        .limit(contextSize)
        .get();
    final newer = await messagesRef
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
  Future<List<Message>> getRecentMessagesForSearch({
    required String dmId,
    required String roomId,
    int limit = 200,
  }) async {
    final snapshot = await _dmRoomRef(dmId, roomId)
        .collection('messages')
        .orderBy('sentAt', descending: true)
        .limit(limit)
        .get();
    return [
      for (final doc in snapshot.docs) Message.fromJson(doc.id, doc.data()),
    ];
  }

  @override
  Future<Message?> getMessage({
    required String dmId,
    required String roomId,
    required String messageId,
  }) async {
    final doc = await _dmRoomRef(
      dmId,
      roomId,
    ).collection('messages').doc(messageId).get();
    final data = doc.data();
    if (data == null) return null;
    return Message.fromJson(doc.id, data);
  }

  @override
  Future<void> sendTextMessage({
    required String dmId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String content,
    bool silent = false,
    Message? replyTo,
    MessageMentions mentions = MessageMentions.none,
    DateTime? sendAt,
  }) async {
    final roomRef = _dmRoomRef(dmId, roomId);
    final messageRef = roomRef.collection('messages').doc();

    final message = Message(
      messageId: messageRef.id,
      conversationId: roomId,
      conversationType: 'dm',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: content,
      contentType: 'text',
      silent: silent,
      // 本文の`:名前:`が標準の絵文字なら、写し（名前→パス）を持たせる。一対には広場の
      // 絵文字は無いので、標準だけ。
      customEmojis: kEmojiTokenPattern.hasMatch(content)
          ? collectCustomEmojis(content, kStandardEmojiPaths)
          : const {},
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
      scope: 'dm',
      conversationId: dmId,
      roomId: roomId,
      roomRef: roomRef,
      conversationRef: _directMessages.doc(dmId),
      messageRef: messageRef,
      message: message,
      senderId: senderId,
      lastMessageContentType: 'text',
      lastMessagePreview: messageSnippetOf(content),
    );
  }

  @override
  Future<void> sendAttachmentMessage({
    required String dmId,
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
    final roomRef = _dmRoomRef(dmId, roomId);
    final messageRef = roomRef.collection('messages').doc();

    final reservedSentAt = sendAt == null
        ? reserveSentAt(
            _firestore,
            userId: senderId,
            conversationId: dmId,
            messageId: messageRef.id,
          )
        : null;
    final fileMetadata = await uploadMessageAttachment(
      storage: _storage,
      storagePathPrefix: 'dmFiles/$dmId',
      attachmentId: messageRef.id,
      bytes: bytes,
      fileName: fileName,
      contentType: contentType,
      onProgress: onProgress,
      quality: quality,
    );

    final message = Message(
      messageId: messageRef.id,
      sentAt: await reservedSentAt,
      conversationId: roomId,
      conversationType: 'dm',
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
      customEmojis: caption != null && kEmojiTokenPattern.hasMatch(caption)
          ? collectCustomEmojis(caption, kStandardEmojiPaths)
          : const {},
    );

    await commitOrScheduleMessage(
      firestore: _firestore,
      sendAt: sendAt,
      scope: 'dm',
      conversationId: dmId,
      roomId: roomId,
      roomRef: roomRef,
      conversationRef: _directMessages.doc(dmId),
      messageRef: messageRef,
      message: message,
      senderId: senderId,
      lastMessageContentType: contentType,
      lastMessagePreview: null,
    );
  }

  @override
  Future<void> sendMultiAttachmentMessage({
    required String dmId,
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
    final roomRef = _dmRoomRef(dmId, roomId);
    final messageRef = roomRef.collection('messages').doc();

    final reservedSentAt = sendAt == null
        ? reserveSentAt(
            _firestore,
            userId: senderId,
            conversationId: dmId,
            messageId: messageRef.id,
          )
        : null;
    final attachments = await uploadMultiMessageAttachments(
      storage: _storage,
      storagePathPrefix: 'dmFiles/$dmId',
      messageId: messageRef.id,
      items: items,
      onProgress: onProgress,
    );

    final message = Message(
      messageId: messageRef.id,
      sentAt: await reservedSentAt,
      conversationId: roomId,
      conversationType: 'dm',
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
      customEmojis: caption != null && kEmojiTokenPattern.hasMatch(caption)
          ? collectCustomEmojis(caption, kStandardEmojiPaths)
          : const {},
    );

    await commitOrScheduleMessage(
      firestore: _firestore,
      sendAt: sendAt,
      scope: 'dm',
      conversationId: dmId,
      roomId: roomId,
      roomRef: roomRef,
      conversationRef: _directMessages.doc(dmId),
      messageRef: messageRef,
      message: message,
      senderId: senderId,
      lastMessageContentType: 'multi',
      lastMessagePreview: null,
    );
  }

  @override
  Future<void> sendStickerMessage({
    required String dmId,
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
    final roomRef = _dmRoomRef(dmId, roomId);
    final messageRef = roomRef.collection('messages').doc();

    final message = Message(
      messageId: messageRef.id,
      conversationId: roomId,
      conversationType: 'dm',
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
      scope: 'dm',
      conversationId: dmId,
      roomId: roomId,
      roomRef: roomRef,
      conversationRef: _directMessages.doc(dmId),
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
    required String dmId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String eventId,
    required String eventTitle,
  }) async {
    final dmRef = _directMessages.doc(dmId);
    final roomRef = dmRef.collection('rooms').doc(roomId);
    final messageRef = roomRef.collection('messages').doc();

    final message = Message(
      messageId: messageRef.id,
      conversationId: roomId,
      conversationType: 'dm',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: eventTitle,
      contentType: 'calendarEventCreated',
      calendarEventId: eventId,
    );

    final batch = _firestore.batch();
    batch.set(messageRef, message.toJson());
    batch.update(roomRef, {'lastMessageAt': FieldValue.serverTimestamp()});
    batch.update(dmRef, {
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastMessageSenderId': senderId,
      'lastMessageContentType': 'calendarEventCreated',
      'lastMessagePreview': messageSnippetOf(message.content),
    });
    await batch.commit();
  }

  @override
  Future<void> sendScheduleCoordinationCreatedMessage({
    required String dmId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String coordinationId,
    required String coordinationTitle,
  }) async {
    final dmRef = _directMessages.doc(dmId);
    final roomRef = dmRef.collection('rooms').doc(roomId);
    final messageRef = roomRef.collection('messages').doc();

    final message = Message(
      messageId: messageRef.id,
      conversationId: roomId,
      conversationType: 'dm',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: coordinationTitle,
      contentType: 'scheduleCoordinationCreated',
      scheduleCoordinationId: coordinationId,
    );

    final batch = _firestore.batch();
    batch.set(messageRef, message.toJson());
    batch.update(roomRef, {'lastMessageAt': FieldValue.serverTimestamp()});
    batch.update(dmRef, {
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastMessageSenderId': senderId,
      'lastMessageContentType': 'scheduleCoordinationCreated',
      'lastMessagePreview': messageSnippetOf(message.content),
    });
    await batch.commit();
  }

  @override
  Future<void> sendPollCreatedMessage({
    required String dmId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String pollId,
    required String pollQuestion,
  }) async {
    final dmRef = _directMessages.doc(dmId);
    final roomRef = dmRef.collection('rooms').doc(roomId);
    final messageRef = roomRef.collection('messages').doc();

    final message = Message(
      messageId: messageRef.id,
      conversationId: roomId,
      conversationType: 'dm',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: pollQuestion,
      contentType: 'pollCreated',
      pollId: pollId,
    );

    final batch = _firestore.batch();
    batch.set(messageRef, message.toJson());
    batch.update(roomRef, {'lastMessageAt': FieldValue.serverTimestamp()});
    batch.update(dmRef, {
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastMessageSenderId': senderId,
      'lastMessageContentType': 'pollCreated',
      'lastMessagePreview': messageSnippetOf(message.content),
    });
    await batch.commit();
  }

  @override
  Future<void> sendNoteCreatedMessage({
    required String dmId,
    required String roomId,
    required String senderId,
    required String senderRhingSeed,
    required String noteId,
    required String noteTitle,
  }) async {
    final dmRef = _directMessages.doc(dmId);
    final roomRef = dmRef.collection('rooms').doc(roomId);
    final messageRef = roomRef.collection('messages').doc();

    final message = Message(
      messageId: messageRef.id,
      conversationId: roomId,
      conversationType: 'dm',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: noteTitle,
      contentType: 'noteCreated',
      noteId: noteId,
    );

    final batch = _firestore.batch();
    batch.set(messageRef, message.toJson());
    batch.update(roomRef, {'lastMessageAt': FieldValue.serverTimestamp()});
    batch.update(dmRef, {
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastMessageSenderId': senderId,
      'lastMessageContentType': 'noteCreated',
      'lastMessagePreview': messageSnippetOf(message.content),
    });
    await batch.commit();
  }

  @override
  Future<void> editMessage({
    required String dmId,
    required String roomId,
    required String messageId,
    required String newContent,
  }) async {
    await _dmRoomRef(dmId, roomId).collection('messages').doc(messageId).update(
      {'content': newContent, 'editedAt': FieldValue.serverTimestamp()},
    );
  }

  @override
  Future<void> unsendMessage({
    required String dmId,
    required String roomId,
    required String messageId,
    required String userId,
  }) async {
    final messagesRef = _dmRoomRef(dmId, roomId).collection('messages');
    final quoting = await messagesRef
        .where('replyToMessageId', isEqualTo: messageId)
        .get();
    final quoting2 = await messagesRef
        .where('replyTo2MessageId', isEqualTo: messageId)
        .get();
    // 取り消すのが最終メッセージなら、削除後に語らい一覧のプレビューも直す。
    final targetDoc = await messagesRef.doc(messageId).get();
    final dmDoc = await _directMessages.doc(dmId).get();
    Map<String, Object?>? lastFix;
    if (targetDoc.exists && dmDoc.exists) {
      final target = Message.fromJson(targetDoc.id, targetDoc.data()!);
      final dmData = dmDoc.data()!;
      if (LastMessageUpdate.isLast(
        target: target,
        conversationLastAt: dmData['lastMessageAt'] as Timestamp?,
        conversationLastSenderId: dmData['lastMessageSenderId'] as String?,
      )) {
        // 寄合の一覧は`participants`の絞り込み付きで取得する（無いと権限エラー）。
        final rooms = await _directMessages
            .doc(dmId)
            .collection('rooms')
            .where('participants', arrayContains: userId)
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
    batch.update(_dmRoomRef(dmId, roomId), {
      'pinnedMessageIds': FieldValue.arrayRemove([messageId]),
    });
    if (lastFix != null) batch.update(_directMessages.doc(dmId), lastFix);
    await batch.commit();
  }

  @override
  Future<void> setReaction({
    required String dmId,
    required String roomId,
    required String messageId,
    required String userId,
    required List<String> emojis,
  }) async {
    final ref = _dmRoomRef(dmId, roomId).collection('messages').doc(messageId);
    await ref.update({
      'reactions.$userId': emojis.isEmpty ? FieldValue.delete() : emojis,
    });
  }

  @override
  Future<void> pinMessage({
    required String dmId,
    required String roomId,
    required String messageId,
  }) async {
    await _dmRoomRef(dmId, roomId).update({
      'pinnedMessageIds': FieldValue.arrayUnion([messageId]),
    });
  }

  @override
  Future<void> unpinMessage({
    required String dmId,
    required String roomId,
    required String messageId,
  }) async {
    await _dmRoomRef(dmId, roomId).update({
      'pinnedMessageIds': FieldValue.arrayRemove([messageId]),
    });
  }

  @override
  Future<void> markMessagesRead({
    required String dmId,
    required String roomId,
    required String userId,
    required List<String> messageIds,
  }) async {
    if (messageIds.isEmpty) return;
    final messagesRef = _dmRoomRef(dmId, roomId).collection('messages');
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
  Future<void> hideMessagesForMe({
    required String dmId,
    required String roomId,
    required String userId,
    required List<String> messageIds,
  }) async {
    if (messageIds.isEmpty) return;
    final dmSnapshot = await _directMessages.doc(dmId).get();
    final participants = List<String>.from(
      dmSnapshot.data()?['participants'] as List? ?? const [],
    );
    final messagesRef = _dmRoomRef(dmId, roomId).collection('messages');

    // 各メッセージの現在のhiddenForを確認し、自分を加えた結果が参加者
    // 全員をカバーするなら物理削除、そうでなければhiddenForに自分を追加する
    // 更新に留める（1件ずつgetするのは、Firestoreの`whereIn`が30件までの
    // 制約を持つため、選択件数に上限を設けずに済むようにする為の選択）。
    final docs = await Future.wait(
      messageIds.map((id) => messagesRef.doc(id).get()),
    );

    // Firestoreの1バッチは500件までの為、chunk単位でコミットする。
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
        if (participants.every(hiddenFor.contains)) {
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
        batch.update(_dmRoomRef(dmId, roomId), {
          'pinnedMessageIds': FieldValue.arrayRemove(deletedMessageIds),
        });
      }
      await batch.commit();
    }

    // 参加者全員が削除し終え物理削除されたメッセージの添付ファイルは、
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
  Future<void> proposeSeverance({
    required String dmId,
    required String userId,
  }) async {
    // 再提案では、前回の「拒否された」表示を残さない。
    await _directMessages.doc(dmId).update({
      'severanceRequestedBy': userId,
      'severanceDeclinedBy': null,
    });
  }

  @override
  Future<void> cancelSeverance(String dmId) async {
    await _directMessages.doc(dmId).update({'severanceRequestedBy': null});
  }

  @override
  Future<void> declineSeverance({
    required String dmId,
    required String userId,
  }) async {
    await _directMessages.doc(dmId).update({
      'severanceRequestedBy': null,
      'severanceDeclinedBy': userId,
    });
  }

  @override
  Future<void> dismissSeveranceDeclined(String dmId) async {
    await _directMessages.doc(dmId).update({'severanceDeclinedBy': null});
  }

  @override
  Future<void> acceptSeverance({
    required String dmId,
    required String currentUserId,
    required String otherUserId,
  }) async {
    final dmRef = _directMessages.doc(dmId);

    // 友達関係を実際に終わらせるcascadeBatchを最優先・最初に実行する
    // （2026-09-01変更、以前はメッセージ・寄合の削除ループの後に実行して
    // いた）。firestore.rules上、friends/friendRequestsの削除条件は
    // 「一対ドキュメントにseveranceRequestedByが立っていて削除者が提案者
    // 本人でないこと」のみでメッセージ削除の完了を前提としない為、
    // 順序を入れ替えても問題ない。以前の順序だと、時間のかかるメッセージ
    // 削除ループの途中でタブを閉じる・通信切断等により処理が中断された場合、
    // 会話は消えて絶縁が完了したように見えてもfriendsドキュメントが
    // 削除されないまま残り、後から「既に友達です」と表示される不具合が
    // あった。友達関係の解消を最優先の原子的操作として先に完了させることで、
    // 以降の処理が中断されても実害の少ない残骸（空のメッセージ・寄合・
    // 一対ドキュメント）が残るだけで済むようにする。
    final cascadeBatch = _firestore.batch();
    cascadeBatch.delete(
      _firestore
          .collection('users')
          .doc(currentUserId)
          .collection('friends')
          .doc(otherUserId),
    );
    cascadeBatch.delete(
      _firestore
          .collection('users')
          .doc(otherUserId)
          .collection('friends')
          .doc(currentUserId),
    );
    // friendRequestsのidはdirectMessagesのdmIdと同じ組み立て方（pairId）の
    // ため、同じdmIdでそのままドキュメントを特定出来る。
    cascadeBatch.delete(_firestore.collection('friendRequests').doc(dmId));
    await cascadeBatch.commit();

    // where句はfirestore.rulesの`list`要求を満たすために必須
    // （`deleteRoom`と同じ、2026-07-29追加）。
    final roomsSnapshot = await dmRef
        .collection('rooms')
        .where('participants', arrayContains: currentUserId)
        .get();

    // Firestoreの1バッチは500件までの為、無くなるまでページ単位で削除を
    // 繰り返す（全寄合分）。DMドキュメント自体（severanceRequestedByフラグ）
    // はこの間消さずに残しておく必要がある（各messageのdeleteルールが
    // このフラグを参照して双方合意済みかどうかを検証する為）。
    for (final roomDoc in roomsSnapshot.docs) {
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

    await _deleteAllBoards(dmRef, userId: currentUserId);
    await _deleteAllNotices(dmRef, userId: currentUserId);

    // 一対自体は、上記全ての削除を許可する根拠（severanceRequestedBy）を
    // 持っている為、最後に削除する。
    await dmRef.delete();
  }

  /// 一対の談論（カード・返信ごと）を全て消す（2026-12-02）。絶縁・アカウント削除で
  /// 履歴を消す時に、談論だけが残らないようにする。where句は`list`のルール要求のため。
  Future<void> _deleteAllBoards(
    DocumentReference<Map<String, dynamic>> dmRef, {
    required String userId,
  }) async {
    final boards = await dmRef
        .collection('boards')
        .where('memberIds', arrayContains: userId)
        .get();
    for (final board in boards.docs) {
      final cards = await board.reference.collection('cards').get();
      for (final card in cards.docs) {
        while (true) {
          final replies = await card.reference
              .collection('replies')
              .limit(400)
              .get();
          if (replies.docs.isEmpty) break;
          final batch = _firestore.batch();
          for (final doc in replies.docs) {
            batch.delete(doc.reference);
          }
          await batch.commit();
        }
        await card.reference.delete();
      }
      await board.reference.delete();
    }
  }

  /// 一対のお触れ（投稿・添付の実体・ノートごと）を全て消す（2026-12-07）。[_deleteAllBoards]と
  /// 同じ理由。相手が作ったお触れも消せるのは、絶縁の同意側と、相手のアカウント削除後だけ
  /// （firestore.rules）。
  Future<void> _deleteAllNotices(
    DocumentReference<Map<String, dynamic>> dmRef, {
    required String userId,
  }) async {
    final notices = await dmRef
        .collection('notices')
        .where('memberIds', arrayContains: userId)
        .get();
    for (final notice in notices.docs) {
      while (true) {
        final posts = await notice.reference
            .collection('posts')
            .limit(400)
            .get();
        if (posts.docs.isEmpty) break;
        // 添付の実体。投稿の削除を受けて消すサーバーの処理は無いので、ここで消す。
        for (final post in posts.docs) {
          for (final url in attachmentUrlsOfMessageData(post.data())) {
            try {
              await _storage.refFromURL(url).delete();
            } catch (_) {}
          }
        }
        final batch = _firestore.batch();
        for (final doc in posts.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
      final notes = await notice.reference.collection('notes').get();
      for (final note in notes.docs) {
        for (final sub in const ['ops', 'strokes', 'objects']) {
          final docs = await note.reference.collection(sub).get();
          for (final doc in docs.docs) {
            await doc.reference.delete();
          }
        }
        await note.reference.delete();
      }
      await notice.reference.delete();
    }
  }

  @override
  Future<void> proposeReadReceiptsToggle({
    required String dmId,
    required String userId,
  }) async {
    await _directMessages.doc(dmId).update({'readReceiptsProposalBy': userId});
  }

  @override
  Future<void> cancelReadReceiptsToggleProposal(String dmId) async {
    await _directMessages.doc(dmId).update({'readReceiptsProposalBy': null});
  }

  @override
  Future<void> acceptReadReceiptsToggle({
    required String dmId,
    required String currentUserId,
  }) async {
    final dmRef = _directMessages.doc(dmId);
    final snapshot = await dmRef.get();
    final data = snapshot.data();
    final proposedBy = data?['readReceiptsProposalBy'] as String?;
    if (proposedBy == null || proposedBy == currentUserId) return;
    final newEnabled = !(data?['readReceiptsEnabled'] as bool? ?? true);
    await dmRef.update({
      'readReceiptsEnabled': newEnabled,
      'readReceiptsProposalBy': null,
    });
    if (!newEnabled) {
      // where句はfirestore.rulesの`list`要求を満たすために必須
      // （`deleteRoom`と同じ、2026-07-29追加）。
      final roomsSnapshot = await dmRef
          .collection('rooms')
          .where('participants', arrayContains: currentUserId)
          .get();
      for (final roomDoc in roomsSnapshot.docs) {
        await _clearAllReadReceipts(roomDoc.reference.collection('messages'));
      }
    }
  }

  @override
  Future<void> declineAccountDeletionNotice({
    required String dmId,
    required String roomId,
    required String messageId,
  }) async {
    await _dmRoomRef(dmId, roomId).collection('messages').doc(messageId).update(
      {'accountDeletionResponse': 'declined'},
    );
  }

  @override
  Future<void> deleteDmAfterAccountDeletion(
    String dmId, {
    required String userId,
  }) async {
    final dmRef = _directMessages.doc(dmId);
    final roomsSnapshot = await dmRef
        .collection('rooms')
        .where('participants', arrayContains: userId)
        .get();

    // acceptSeveranceと同じページ単位の削除ループ（削除済みのdocは次回
    // 取得に現れないため.limit(400)の繰り返し取得で全件処理出来る）。
    // friends/friendRequestsのカスケード削除は、アカウント削除処理
    // （Cloud Functions）が既に行っているためここでは不要。
    for (final roomDoc in roomsSnapshot.docs) {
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

    await _deleteAllBoards(dmRef, userId: userId);
    await _deleteAllNotices(dmRef, userId: userId);
    await dmRef.delete();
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
}
