import 'group_role.dart';

/// 広場を作る時に選ぶ用途（2026-12-04）。全員に適用される基準ロールの権限の初期値を、
/// 用途ごとに決める。保存はしない。作成時に初期値を入れて終わりで、後は権限の管理で変える。
/// 管理系の権限（ロール・権限・参加承認・bot・既読・お触れの管理）は、どの用途の全員にも付けない。
enum GroupPurpose {
  /// 指定しない。今までの既定と同じ。
  none,
  friends,
  family,
  school,
  work;

  /// 全員ロールに入れる権限。
  Set<String> get permissions => switch (this) {
    GroupPurpose.none => const {
      GroupPermission.createInvite,
      GroupPermission.playBgm,
      GroupPermission.editProfileCard,
      GroupPermission.manageBoards,
    },
    GroupPurpose.friends || GroupPurpose.family => const {
      GroupPermission.createInvite,
      GroupPermission.manageRooms,
      GroupPermission.manageBoards,
      GroupPermission.editProfileCard,
      GroupPermission.playBgm,
      GroupPermission.manageEmojis,
      GroupPermission.postNotices,
    },
    GroupPurpose.school => const {
      GroupPermission.manageBoards,
      GroupPermission.playBgm,
    },
    GroupPurpose.work => const {GroupPermission.manageBoards},
  };
}
