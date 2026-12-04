import 'package:cloud_firestore/cloud_firestore.dart';

/// 広場の招待リンク（`groupInviteLinks/{token}`、2026-12-04）。
/// 期限・使用回数・無効化を持つ。発行と無効化はCloud Functionsだけが行う。
class GroupInviteLink {
  const GroupInviteLink({
    required this.token,
    required this.groupId,
    required this.createdBy,
    required this.createdAt,
    this.expiresAt,
    this.maxUses,
    this.uses = 0,
    this.revoked = false,
  });

  final String token;
  final String groupId;
  final String createdBy;
  final DateTime createdAt;

  /// nullは無期限。
  final DateTime? expiresAt;

  /// nullは回数無制限。
  final int? maxUses;
  final int uses;
  final bool revoked;

  /// 今使えるか。
  GroupInviteLinkStatus statusAt(DateTime now) {
    if (revoked) return GroupInviteLinkStatus.revoked;
    final expires = expiresAt;
    if (expires != null && !expires.isAfter(now)) {
      return GroupInviteLinkStatus.expired;
    }
    final max = maxUses;
    if (max != null && uses >= max) return GroupInviteLinkStatus.exhausted;
    return GroupInviteLinkStatus.active;
  }

  /// 残りの回数。無制限ならnull。
  int? get remainingUses {
    final max = maxUses;
    if (max == null) return null;
    final left = max - uses;
    return left < 0 ? 0 : left;
  }

  factory GroupInviteLink.fromJson(String token, Map<String, dynamic> json) {
    final expires = json['expiresAt'];
    final created = json['createdAt'];
    return GroupInviteLink(
      token: token,
      groupId: json['groupId'] as String? ?? '',
      createdBy: json['createdBy'] as String? ?? '',
      // 発行直後はサーバー時刻が未確定のことがある。その間は今として扱う。
      createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
      expiresAt: expires is Timestamp ? expires.toDate() : null,
      maxUses: (json['maxUses'] as num?)?.toInt(),
      uses: (json['uses'] as num?)?.toInt() ?? 0,
      revoked: json['revoked'] as bool? ?? false,
    );
  }
}

enum GroupInviteLinkStatus { active, revoked, expired, exhausted }

/// 発行時に選べる期限（日数）。nullは無期限。Functions側の許可値と揃える。
const kInviteExpiryDaysOptions = <int?>[1, 7, 30, null];

/// 発行時に選べる使用回数の上限。nullは無制限。Functions側の許可値と揃える。
const kInviteMaxUsesOptions = <int?>[10, 50, null];

/// 参加・申請の失敗がリンクの状態によるものか。Functionsは`invite-<状態>`を返す。
GroupInviteLinkStatus? inviteStatusFromError(Object error) {
  final text = error.toString();
  if (text.contains('invite-revoked')) return GroupInviteLinkStatus.revoked;
  if (text.contains('invite-expired')) return GroupInviteLinkStatus.expired;
  if (text.contains('invite-exhausted')) return GroupInviteLinkStatus.exhausted;
  if (text.contains('invite-not-found')) return GroupInviteLinkStatus.revoked;
  return null;
}
