import 'package:daidai/models/group_purpose.dart';
import 'package:daidai/models/group_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('指定しないは、従来の既定の4つと同じ', () {
    expect(GroupPurpose.none.permissions, {
      GroupPermission.createInvite,
      GroupPermission.playBgm,
      GroupPermission.editProfileCard,
      GroupPermission.manageBoards,
    });
  });

  test('用途ごとの権限が、決めた表どおり', () {
    const shared = {
      GroupPermission.createInvite,
      GroupPermission.manageRooms,
      GroupPermission.manageBoards,
      GroupPermission.editProfileCard,
      GroupPermission.playBgm,
      GroupPermission.manageEmojis,
      GroupPermission.postNotices,
    };
    expect(GroupPurpose.friends.permissions, shared);
    expect(GroupPurpose.family.permissions, shared);
    expect(GroupPurpose.school.permissions, {
      GroupPermission.manageBoards,
      GroupPermission.playBgm,
    });
    expect(GroupPurpose.work.permissions, {GroupPermission.manageBoards});
  });

  test('どの用途の全員にも、管理系の権限は付かない', () {
    const forbidden = {
      GroupPermission.manageRoles,
      GroupPermission.managePermissions,
      GroupPermission.manageJoinRequests,
      GroupPermission.manageBots,
      GroupPermission.manageReadReceipts,
      GroupPermission.manageNotices,
    };
    for (final purpose in GroupPurpose.values) {
      expect(purpose.permissions.intersection(forbidden), isEmpty);
      expect(purpose.permissions.difference(GroupPermission.all), isEmpty);
    }
  });
}
