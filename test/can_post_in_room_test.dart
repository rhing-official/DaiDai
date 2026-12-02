import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/models/group.dart';
import 'package:daidai/models/group_role.dart';
import 'package:daidai/utils/group_permissions.dart';

void main() {
  test('canPostInRoom: お触れでは権限者だけ投稿できる', () {
    final group = Group.fromJson('g', {
      'groupId': 'g',
      'name': 'g',
      'ownerId': 'owner',
      'memberRoles': <String, String>{},
      'memberIds': ['owner', 'a', 'b', 'c'],
      'memberPermissions': {
        'a': [GroupPermission.postAnnouncements],
        'b': [GroupPermission.manageRooms],
        'c': <String>[],
      },
    });
    final normal = Room(roomId: 'r', groupId: 'g', name: 'n', memberIds: []);
    final announce = Room(
      roomId: 'r',
      groupId: 'g',
      name: 'n',
      memberIds: [],
      announceOnly: true,
    );
    for (final u in ['owner', 'a', 'b', 'c']) {
      expect(canPostInRoom(group: group, room: normal, userId: u), isTrue);
    }
    expect(
      canPostInRoom(group: group, room: announce, userId: 'owner'),
      isTrue,
    );
    expect(canPostInRoom(group: group, room: announce, userId: 'a'), isTrue);
    expect(canPostInRoom(group: group, room: announce, userId: 'b'), isTrue);
    expect(canPostInRoom(group: group, room: announce, userId: 'c'), isFalse);
  });
}
