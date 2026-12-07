import 'package:cloud_firestore/cloud_firestore.dart';

/// お触れ（2026-12-02追加）。投稿できる人が限られた、読む専用のメッセージの場。寄合の一種
/// ではなく、談論と並ぶ独立した機能。
///
/// 広場は`groups/{groupId}/notices/{noticeId}`で、内お触れは見られる人を個別に指定する。
/// 一対（2026-12-07）は`directMessages/{dmId}/notices/{noticeId}`で、見られるのは参加者2人、
/// 投稿できるのは作った本人だけ。内お触れは無い。投稿はどちらも`posts/{postId}`。
class Notice {
  const Notice({
    required this.noticeId,
    required this.parentId,
    this.isDm = false,
    required this.name,
    required this.isPrivate,
    required this.memberIds,
    required this.createdBy,
    this.createdAt,
    this.pinnedMessageIds = const [],
  });

  final String noticeId;

  /// 広場のid、または一対のid。
  final String parentId;

  /// 一対のお触れか。
  final bool isDm;
  final String name;

  /// 内お触れか。
  final bool isPrivate;

  /// 見られる人。談論と同じ非正規化で、`list`のルールがこの値で判定する
  /// （クエリにも`arrayContains`が要る）。お触れは広場の全員、内お触れは個別に指定した人。
  final List<String> memberIds;
  final String createdBy;
  final Timestamp? createdAt;

  /// ピン留めした投稿のid。末尾が最後にピン留めしたもの（寄合の`Room.pinnedMessageIds`と同じ）。
  final List<String> pinnedMessageIds;

  factory Notice.fromJson(String noticeId, Map<String, dynamic> json) {
    return Notice(
      noticeId: noticeId,
      // 広場の文書は、以前からの`groupId`。一対の文書は`parentId`。
      parentId: (json['parentId'] ?? json['groupId']) as String? ?? '',
      isDm: json.containsKey('parentId'),
      name: json['name'] as String? ?? '',
      isPrivate: json['isPrivate'] as bool? ?? false,
      memberIds: List<String>.from(json['memberIds'] as List? ?? const []),
      createdBy: json['createdBy'] as String? ?? '',
      createdAt: json['createdAt'] as Timestamp?,
      pinnedMessageIds: List<String>.from(
        json['pinnedMessageIds'] as List? ?? const [],
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    isDm ? 'parentId' : 'groupId': parentId,
    'name': name,
    'isPrivate': isPrivate,
    'memberIds': memberIds,
    'createdBy': createdBy,
    'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    'pinnedMessageIds': pinnedMessageIds,
  };
}
