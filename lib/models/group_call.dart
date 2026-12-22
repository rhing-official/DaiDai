import 'package:cloud_firestore/cloud_firestore.dart';

/// 広場（グループ）通話の参加上限。メッシュ型P2Pは人数が増えるほど
/// 各端末の通信量・CPU負荷が急増する為、実用上の目安である4〜5人に
/// 絞っている（2026-07-24、ユーザー確認の上で決定。SFU導入は将来検討）。
const kMaxGroupCallParticipants = 5;

/// 広場の通話の範囲を表すid（2026-12-06）。通話は寄合ごとに別々に同時進行できる為、
/// `groupActiveCallPointers`のドキュメントidと、通話中の状態の購読キーに使う。
/// 寄合が無い通話（古いデータ）は、広場のidそのもの。
/// firestore.rulesが`split('__')[0]`で広場idを取り出す為、区切りは変えない。
String groupCallScopeId(String groupId, String? roomId) =>
    (roomId == null || roomId.isEmpty) ? groupId : '${groupId}__$roomId';

/// [groupCallScopeId]の逆。広場idを取り出す。
String groupIdOfCallScope(String scopeId) => scopeId.split('__').first;

/// [groupCallScopeId]の逆。寄合idを取り出す。無ければnull。
String? roomIdOfCallScope(String scopeId) {
  final index = scopeId.indexOf('__');
  return index < 0 ? null : scopeId.substring(index + 2);
}

/// グループ通話の状態。1対1の`CallStatus`と異なり、着信（ringing）の概念を
/// 持たない。「進行中の通話に途中から参加する」プル型モデルの為。
enum GroupCallStatus {
  active,
  ended;

  static GroupCallStatus fromName(String name) {
    return GroupCallStatus.values.firstWhere(
      (status) => status.name == name,
      orElse: () => GroupCallStatus.ended,
    );
  }
}

/// 広場（グループ）通話。メッシュ型P2Pのため参加者同士が直接
/// `RTCPeerConnection`を張り合う（[CallPeerLink]参照）。
class GroupCall {
  const GroupCall({
    required this.groupCallId,
    required this.groupId,
    required this.initiatorId,
    required this.memberIds,
    required this.status,
    this.isVideo = false,
    this.maxParticipants = kMaxGroupCallParticipants,
    this.createdAt,
    this.endedAt,
    this.roomId,
    this.urgent = false,
  });

  final String groupCallId;
  final String groupId;
  final String initiatorId;

  /// 通話開始時点の広場メンバーを非正規化して保持する
  /// （`Room.memberIds`と同じ考え方。Firestoreルールでの参照を単純化する）。
  final List<String> memberIds;

  final GroupCallStatus status;
  final bool isVideo;
  final int maxParticipants;
  final Timestamp? createdAt;
  final Timestamp? endedAt;

  /// 通話を始めた寄合のid（表示用、2026-11-18）。寄合一覧の「通話中」の標を、始めた寄合に
  /// 出すために使う。変更前に始まった通話はnull。
  final String? roomId;

  /// 緊急の発信か（2026-11-25）。メンバーの端末のおやすみモードを貫通して鳴らす（Androidで、
  /// 受け手が端末の「おやすみモードの許可」を与えている時だけ）。
  final bool urgent;

  factory GroupCall.fromJson(String groupCallId, Map<String, dynamic> json) {
    return GroupCall(
      groupCallId: groupCallId,
      groupId: json['groupId'] as String,
      initiatorId: json['initiatorId'] as String,
      memberIds: List<String>.from(json['memberIds'] as List),
      status: GroupCallStatus.fromName(json['status'] as String),
      isVideo: json['isVideo'] as bool? ?? false,
      maxParticipants:
          json['maxParticipants'] as int? ?? kMaxGroupCallParticipants,
      createdAt: json['createdAt'] as Timestamp?,
      endedAt: json['endedAt'] as Timestamp?,
      roomId: json['roomId'] as String?,
      urgent: json['urgent'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'groupId': groupId,
      'initiatorId': initiatorId,
      'memberIds': memberIds,
      'status': status.name,
      'isVideo': isVideo,
      'maxParticipants': maxParticipants,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'endedAt': endedAt,
      if (roomId != null) 'roomId': roomId,
      if (urgent) 'urgent': true,
    };
  }
}

/// グループ通話の参加者1人分（`groupCalls/{id}/participants/{userId}`）。
class CallParticipant {
  const CallParticipant({
    required this.userId,
    required this.rhingSeed,
    this.micMuted = false,
    this.micUnavailable = false,
    this.isVideo = false,
    this.joinedAt,
    this.lastSeenAt,
    this.sessionId,
    this.bgmTitle,
    this.bgmPaused = false,
    this.bgmCover,
    this.bgmAdjustable = false,
    this.bgmListenVolume,
    this.screenLabel,
    this.screenFailedFor = const [],
    this.handRaisedAt,
    this.reactionEmoji,
    this.reactionAt,
  });

  final String userId;
  final String rhingSeed;
  final bool micMuted;

  /// 他のアプリにマイクを奪われて、声が届かない状態か（2026-11-16追加。ミュートとは別の表示）。
  final bool micUnavailable;

  /// この参加者が今流しているBGMの曲名（流していなければnull、2026-11-03追加）。
  /// 曲そのものは再生者の端末内にあり、音は再生者の送信音声に混ざって届く。
  final String? bgmTitle;

  /// BGMを一時停止中か・縮小したジャケット画像（base64のJPEG。表示用、2026-11-15追加）。
  final bool bgmPaused;
  final String? bgmCover;

  /// 流す側が聞く人ごとの音量に対応しているか・この参加者が聞くBGMの音量（0〜1、2026-12-07）。
  final bool bgmAdjustable;
  final double? bgmListenVolume;

  /// 画面共有（配信）中の画質の表示（`720P 30FPS`）。配信していなければnull（2026-11-15追加）。
  final String? screenLabel;

  /// この参加者が、画面が届かなかった（20秒待っても映像が来なかった）配信者のuserId（2026-11-17）。
  /// 配信者は自分のidがここにあれば、「相手に届いていない」とお知らせする。
  final List<String> screenFailedFor;

  /// 手を挙げた時刻（2026-12-22追加）。挙げていなければnull。挙げた順に、タイルの並びの先頭へ
  /// 寄せる。自分で下げるか、通話を抜けると消える。
  final Timestamp? handRaisedAt;

  /// 最後に送ったリアクションの絵文字と、送った時刻（2026-12-22追加）。時刻が前と変わった時に、
  /// 受け取った側が、そのタイルの上へ数秒だけ浮かせる。履歴は残さない。
  final String? reactionEmoji;
  final Timestamp? reactionAt;

  /// この参加（端末1台ぶん）を区別するランダムな文字列（2026-10-21追加）。
  /// 参加者ドキュメントのIDはuserIdで端末の区別が無い為、同じ人が別の端末から
  /// 入ると上書きされるだけになる。この値が自分のものでなくなった端末は、別の
  /// 端末に乗っ取られたと判断して通話から抜ける（[isSessionTakenOver]）。
  /// 古いクライアントが書いたドキュメントはnull。
  final String? sessionId;

  /// この参加者が現在ビデオ通話として参加しているか（音声⇔ビデオ切替は
  /// 参加者毎に独立しており、他の参加者に強制されない）。
  final bool isVideo;
  final Timestamp? joinedAt;

  /// 在室確認用のハートビート。Firestoreには切断検知の仕組みが無い為、
  /// 在室中はクライアントが定期的にこの値を更新し、他の参加者は一定時間
  /// 更新が無い相手を離脱扱いにする。
  final Timestamp? lastSeenAt;

  factory CallParticipant.fromJson(String userId, Map<String, dynamic> json) {
    return CallParticipant(
      userId: userId,
      rhingSeed: json['rhingSeed'] as String,
      micMuted: json['micMuted'] as bool? ?? false,
      micUnavailable: json['micUnavailable'] as bool? ?? false,
      isVideo: json['isVideo'] as bool? ?? false,
      joinedAt: json['joinedAt'] as Timestamp?,
      lastSeenAt: json['lastSeenAt'] as Timestamp?,
      sessionId: json['sessionId'] as String?,
      bgmTitle: json['bgmTitle'] as String?,
      bgmPaused: json['bgmPaused'] as bool? ?? false,
      bgmCover: json['bgmCover'] as String?,
      bgmAdjustable: json['bgmAdjustable'] as bool? ?? false,
      bgmListenVolume: (json['bgmListenVolume'] as num?)?.toDouble(),
      screenLabel: json['screenLabel'] as String?,
      screenFailedFor: [
        for (final v in (json['screenFailedFor'] as List? ?? const []))
          v as String,
      ],
      handRaisedAt: json['handRaisedAt'] as Timestamp?,
      reactionEmoji: json['reactionEmoji'] as String?,
      reactionAt: json['reactionAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'rhingSeed': rhingSeed,
      'micMuted': micMuted,
      'isVideo': isVideo,
      'joinedAt': joinedAt ?? FieldValue.serverTimestamp(),
      'lastSeenAt': lastSeenAt ?? FieldValue.serverTimestamp(),
      if (sessionId != null) 'sessionId': sessionId,
      if (bgmTitle != null) 'bgmTitle': bgmTitle,
      if (bgmTitle != null) 'bgmPaused': bgmPaused,
      if (bgmCover != null) 'bgmCover': bgmCover,
      if (bgmAdjustable) 'bgmAdjustable': true,
      if (bgmListenVolume != null) 'bgmListenVolume': bgmListenVolume,
      if (screenLabel != null) 'screenLabel': screenLabel,
    };
  }
}

/// 自分の参加者ドキュメントの`sessionId`（[participantSessionId]）が、自分の
/// ものでなくなったか（＝同じアカウントの別の端末が、同じ通話に入り直したか）。
/// ドキュメントがまだ無い・古いクライアントでsessionIdが無い場合は、乗っ取りと
/// みなさない（2026-10-21追加）。
bool isSessionTakenOver({
  required String mySessionId,
  required String? participantSessionId,
}) {
  return participantSessionId != null && participantSessionId != mySessionId;
}

/// 参加者2人ぶんのペア単位のシグナリング（`groupCalls/{id}/peerLinks/{pairId}`）。
/// メッシュ型はN人ぶんのペアそれぞれで個別にoffer/answer/ICE candidateの
/// やり取りが必要になる為、1対1の`Call.offer`/`Call.answer`のような
/// 単一フィールドではなく、ペア毎に独立したドキュメントを持つ。
class CallPeerLink {
  const CallPeerLink({
    required this.pairId,
    required this.userAId,
    required this.userBId,
    this.offer,
    this.answer,
    this.updatedAt,
  });

  final String pairId;

  /// 辞書順で小さい方のuserId＝オファー役。
  final String userAId;

  /// 辞書順で大きい方のuserId＝応答役。
  final String userBId;
  final Map<String, dynamic>? offer;
  final Map<String, dynamic>? answer;
  final Timestamp? updatedAt;

  /// 2人のuserIdから決定的なpairIdを作る（順序に依存しない）。
  /// `userAId`は常に辞書順で小さい方になる＝そちらがオファー役という
  /// 決定的なルールにすることで、両者が同時にofferを作ってしまう衝突を防ぐ。
  static String idFor(String userIdA, String userIdB) {
    final sorted = [userIdA, userIdB]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }

  factory CallPeerLink.fromJson(String pairId, Map<String, dynamic> json) {
    return CallPeerLink(
      pairId: pairId,
      userAId: json['userAId'] as String,
      userBId: json['userBId'] as String,
      offer: (json['offer'] as Map?)?.cast<String, dynamic>(),
      answer: (json['answer'] as Map?)?.cast<String, dynamic>(),
      updatedAt: json['updatedAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userAId': userAId,
      'userBId': userBId,
      'offer': offer,
      'answer': answer,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

/// 在室確認のハートビートがこの時間途絶えた参加者は、離脱扱いにする
/// （`WebrtcGroupCallController`と、通話中の人数表示で共通、2026-10-21）。
const kGroupCallPresenceStaleAfter = Duration(seconds: 45);

/// 離脱扱いでない（ハートビートが途絶えていない）参加者（2026-11-17、人数だけでなく
/// 誰かをバナー・一覧の標に出すために取り出せるようにした）。
List<CallParticipant> liveParticipants(
  List<CallParticipant> participants,
  DateTime now,
) {
  return participants.where((p) {
    final lastSeenAt = p.lastSeenAt;
    if (lastSeenAt == null) return true;
    return now.difference(lastSeenAt.toDate()) <= kGroupCallPresenceStaleAfter;
  }).toList();
}

/// 離脱扱いでない（ハートビートが途絶えていない）参加者の人数。
int liveParticipantCount(List<CallParticipant> participants, DateTime now) {
  return liveParticipants(participants, now).length;
}

/// 広場の進行中の通話（`groupCalls/{id}`の中身[data]）。文書が無い・終了済みならnull
/// （2026-11-16。ポインタ経由の購読で、古いポインタが終了済みの通話を指していても拾わない）。
GroupCall? activeGroupCallFromData(String id, Map<String, dynamic>? data) {
  if (data == null || data['status'] != GroupCallStatus.active.name) {
    return null;
  }
  return GroupCall.fromJson(id, data);
}

/// 通話の作成直後、まだ誰も参加していない間（発起人が参加するまで）は放棄扱いに
/// しない猶予（2026-10-22）。
const kGroupCallAbandonedGrace = Duration(seconds: 60);

/// 誰も生きて残っていない（全員がハートビート切れ、又は参加者0）通話か。
/// タブを閉じる・圏外などで退出処理が走らなかった通話が、`active`のまま残って
/// バナーが消えない不具合の判定に使う。作成から[kGroupCallAbandonedGrace]以内
/// （`createdAt`が未確定の書き込み直後を含む）は、まだ放棄とみなさない。
bool isGroupCallAbandoned({
  required List<CallParticipant> participants,
  required Timestamp? createdAt,
  required DateTime now,
}) {
  if (createdAt == null ||
      now.difference(createdAt.toDate()) < kGroupCallAbandonedGrace) {
    return false;
  }
  return liveParticipantCount(participants, now) == 0;
}
