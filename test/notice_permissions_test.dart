import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/models/group.dart';
import 'package:daidai/models/group_role.dart';
import 'package:daidai/utils/group_permissions.dart';

void main() {
  test('お触れ: 管理できる人・投稿できる人', () {
    final group = Group.fromJson('g', {
      'name': 'g',
      'ownerId': 'owner',
      'memberRoles': <String, String>{},
      'memberIds': ['owner', 'a', 'b', 'c'],
      'memberPermissions': {
        'a': [GroupPermission.postNotices],
        'b': [GroupPermission.manageNotices],
        'c': [GroupPermission.manageRooms],
      },
    });
    expect(canManageNotices(group: group, userId: 'owner'), isTrue);
    expect(canManageNotices(group: group, userId: 'b'), isTrue);
    expect(canManageNotices(group: group, userId: 'a'), isFalse);
    expect(canManageNotices(group: group, userId: 'c'), isFalse);
    expect(canPostNotice(group: group, userId: 'owner'), isTrue);
    expect(canPostNotice(group: group, userId: 'a'), isTrue);
    expect(canPostNotice(group: group, userId: 'b'), isTrue);
    expect(canPostNotice(group: group, userId: 'c'), isFalse);
  });
}
