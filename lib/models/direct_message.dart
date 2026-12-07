import 'package:cloud_firestore/cloud_firestore.dart';

import 'friend_request.dart';

/// 一対（DirectMessage） - 1対1の会話空間
class DirectMessage {
  const DirectMessage({
    required this.dmId,
    required this.participants,
    required this.participantRhingSeeds,
    this.lastMessageAt,
    this.lastMessageSenderId,
    this.lastMessageContentType,
    this.lastMessagePreview,
    this.severanceRequestedBy,
    this.severanceDeclinedBy,
    this.readReceiptsEnabled = true,
    this.readReceiptsProposalBy,
    this.accountDeletedUserId,
    this.roomsEnabled = false,
    this.roomOrder = const [],
    this.boardOrder = const [],
    this.noticeOrder = const [],
    this.itemOrder = const [],
  });

  /// 承認前の友達申請を、語らい一覧に普段の一対と同じ箱で出すための表示用の一対
  /// （2026-11-17）。実在する一対ではない（承認されるまで`directMessages`には作られない）が、
  /// `dmId`は決定的（[idFor]、申請のidと同じ）なので、相手のカードなど会話ごとの表示を
  /// そのまま引ける。最終時刻は申請の送信時刻。
  factory DirectMessage.pendingFrom(FriendRequest request) {
    return DirectMessage(
      dmId: request.requestId,
      participants: [request.fromUserId, request.toUserId],
      participantRhingSeeds: {
        request.fromUserId: request.fromRhingSeed,
        request.toUserId: request.toRhingSeed,
      },
      lastMessageAt: request.createdAt,
    );
  }

  final String dmId;
  final List<String> participants;

  /// userId -> rhingSeed。一覧表示で相手の名前を出すための非正規化データ。
  final Map<String, String> participantRhingSeeds;
  final Timestamp? lastMessageAt;

  /// 直近のメッセージを送信したuserId。語らい一覧の「未読優先」並べ替えで、
  /// 自分が送信した会話を未読扱いしない為に使う（2026-09-02追加）。
  final String? lastMessageSenderId;

  /// [lastMessageAt]時点のメッセージの`Message.contentType`
  /// （text/image/video/file/sticker/call等）。語らい一覧のプレビュー表示で、
  /// テキスト以外は種類に応じたラベル（「[画像]」等）に変換する為に使う
  /// （2026-09-02追加）。
  final String? lastMessageContentType;

  /// [lastMessageContentType]が`text`/`call`の時だけ入る、切り詰め済みの
  /// 本文プレビュー（`messageSnippetOf`）。それ以外の種類はnull
  /// （表示ラベルはロケール依存のためUI側で解決する、2026-09-02追加）。
  final String? lastMessagePreview;

  /// 絶縁（双方合意による友達関係の解消・会話履歴の完全削除）を提案した側の
  /// userId。nullなら提案なし。提案した本人以外の参加者が同意すると、
  /// [DirectMessageRepository.acceptSeverance]がこのフラグを根拠に
  /// メッセージ・friends・friendRequests・この一対自体を物理削除する。
  final String? severanceRequestedBy;

  /// 絶縁の提案を拒否（辞退）した人のuserId（2026-10-11追加）。提案者に
  /// 「相手が絶縁を拒否しました」を知らせる為の印で、提案者がバナーの
  /// 「OK」で確認するか、再提案するとnullに戻る。提案者本人の取り消しでは
  /// 立たない。
  final String? severanceDeclinedBy;

  /// 既読機能のオン/オフ（一対共有の1つの設定。個人毎の非公開設定では
  /// ない）。変更にはどちら向きも相手の承認が必要（[readReceiptsProposalBy]
  /// 参照）。
  final bool readReceiptsEnabled;

  /// 既読オン/オフの変更を提案した側のuserId。nullなら提案なし。提案は
  /// 常に「現在の[readReceiptsEnabled]を反転させる」ことを意味する
  /// （severanceRequestedByと同じ最小構成。
  /// [DirectMessageRepository.proposeReadReceiptsToggle]/
  /// `acceptReadReceiptsToggle`参照）。
  final String? readReceiptsProposalBy;

  /// アカウント削除により、この一対の相手が既に存在しなくなったことを示す
  /// マーカー。Cloud Functionsの定期削除処理が、削除されたユーザーの
  /// userIdをセットする。nullでなければ、もう一方の参加者が語らいを
  /// 完全削除出来る（severanceRequestedByと同じ役割。firestore.rules参照）。
  final String? accountDeletedUserId;

  /// 複数の寄合（テキストチャンネル）を扱うか。falseの場合はサイドバーの
  /// 寄合一覧を出さず、この一対が持つ唯一の寄合だけを使う単一モード
  /// （2026-07-29追加）。一対は常にfalse（単一）で作られ、ハンバーガー
  /// メニューの「寄合を増やす」でtrueへの切り替えが出来る。falseへ戻す
  /// （オフにする）ことも、寄合が1つだけの場合に限り可能（2026-09-14変更、
  /// 以前はtrueへの変更のみ許可する一方向仕様だった。あわせて独立していた
  /// `roomFeatureDisabled`フィールド——寄合の名前変更・削除メニューの
  /// 表示/非表示のみを切り替える3択目——は、この`roomsEnabled`のオン/オフ
  /// だけで十分と判断し廃止した）。fromJsonのデフォルト値はfalse
  /// （単一）: 一対はこの機能追加前から一貫して単一の会話構造しか
  /// 持たなかった為、フィールド欠落＝旧来通りの単一で問題ない。
  final bool roomsEnabled;

  /// 寄合一覧（サイドバー）の表示順（寄合idの並び、先頭が最上位、
  /// 2026-09-08追加）。ここに含まれない寄合（新規作成直後・機能追加前の
  /// 既存データ）は、従来通り`DmRoom.createdAt`順で末尾に追加される
  /// （呼び出し側`talks_tab.dart`が突き合わせる）。含まれていても既に
  /// 削除済みの寄合idは単に無視される。
  final List<String> roomOrder;

  /// 談論・内談論の並び順（談論idの並び、2026-12-02追加）。含まれない談論は、作成順で末尾に並ぶ。
  final List<String> boardOrder;

  /// お触れの並び順（2026-12-07）。
  final List<String> noticeOrder;

  /// 寄合と談論を、種別をまたいで1本に並べた並び順（項目id、2026-12-02）。寄合はそのid、
  /// 談論は`board:`＋id。空なら、寄合・談論の順。
  final List<String> itemOrder;

  /// 自分以外の参加者のuserId。
  String otherUserId(String currentUserId) {
    return participants.firstWhere((id) => id != currentUserId);
  }

  /// 自分以外の参加者のRhing Seed。
  String otherRhingSeed(String currentUserId) {
    final otherId = otherUserId(currentUserId);
    return participantRhingSeeds[otherId] ?? otherId;
  }

  factory DirectMessage.fromJson(String dmId, Map<String, dynamic> json) {
    return DirectMessage(
      dmId: dmId,
      participants: List<String>.from(json['participants'] as List),
      participantRhingSeeds: Map<String, String>.from(
        json['participantRhingSeeds'] as Map? ?? {},
      ),
      lastMessageAt: json['lastMessageAt'] as Timestamp?,
      lastMessageSenderId: json['lastMessageSenderId'] as String?,
      lastMessageContentType: json['lastMessageContentType'] as String?,
      lastMessagePreview: json['lastMessagePreview'] as String?,
      severanceRequestedBy: json['severanceRequestedBy'] as String?,
      severanceDeclinedBy: json['severanceDeclinedBy'] as String?,
      readReceiptsEnabled: json['readReceiptsEnabled'] as bool? ?? true,
      readReceiptsProposalBy: json['readReceiptsProposalBy'] as String?,
      accountDeletedUserId: json['accountDeletedUserId'] as String?,
      roomsEnabled: json['roomsEnabled'] as bool? ?? false,
      roomOrder: List<String>.from(json['roomOrder'] as List? ?? const []),
      boardOrder: List<String>.from(json['boardOrder'] as List? ?? const []),
      noticeOrder: List<String>.from(json['noticeOrder'] as List? ?? const []),
      itemOrder: List<String>.from(json['itemOrder'] as List? ?? const []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'participants': participants,
      'participantRhingSeeds': participantRhingSeeds,
      'lastMessageAt': lastMessageAt,
      'lastMessageSenderId': lastMessageSenderId,
      'lastMessageContentType': lastMessageContentType,
      'lastMessagePreview': lastMessagePreview,
      'severanceRequestedBy': severanceRequestedBy,
      'severanceDeclinedBy': severanceDeclinedBy,
      'readReceiptsEnabled': readReceiptsEnabled,
      'readReceiptsProposalBy': readReceiptsProposalBy,
      'accountDeletedUserId': accountDeletedUserId,
      'roomsEnabled': roomsEnabled,
      'roomOrder': roomOrder,

      'boardOrder': boardOrder,
      'noticeOrder': noticeOrder,
      'itemOrder': itemOrder,
    };
  }

  /// 2人のuserIdから決定的なdmIdを作る（順序に依存しない）
  static String idFor(String userIdA, String userIdB) {
    final sorted = [userIdA, userIdB]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }
}
