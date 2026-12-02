import 'package:cloud_firestore/cloud_firestore.dart';

/// お触れ（2026-12-02追加）。広場の中の、投稿できる人が限られた、読む専用のメッセージの場。
/// 寄合の一種ではなく、談論と並ぶ独立した機能。内お触れは、見られる人を個別に指定する。
/// 保存先は`groups/{groupId}/notices/{noticeId}`、投稿は`posts/{postId}`。
class Notice {
  const Notice({
    required this.noticeId,
    required this.groupId,
    required this.name,
    required this.isPrivate,
    required this.memberIds,
    required this.createdBy,
    this.createdAt,
    this.pinnedMessageIds = const [],
  });

  final String noticeId;
  final String groupId;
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
      groupId: json['groupId'] as String? ?? '',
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
    'groupId': groupId,
    'name': name,
    'isPrivate': isPrivate,
    'memberIds': memberIds,
    'createdBy': createdBy,
    'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    'pinnedMessageIds': pinnedMessageIds,
  };
}
