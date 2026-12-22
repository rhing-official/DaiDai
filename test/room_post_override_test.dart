import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/models/group.dart';
import 'package:daidai/models/group_role.dart';
import 'package:daidai/utils/group_permissions.dart';

/// 寄合ごとの投稿の上書き（2026-12-22）の判定。firestore.rulesの`canPostToRoom`と
/// 同じ規則（土台は投稿できる。全員の禁止・許可、ロールの禁止、ロールの許可の順）。
const _group = Group(
  groupId: 'g',
  name: 'g',
  ownerId: 'owner',
  memberIds: ['owner', 'a', 'b', 'c'],
  memberRoles: {},
  roleAssignments: {
    'a': ['mod'],
    'b': ['mute'],
    'c': ['mod', 'mute'],
  },
);

Room _room({
  List<String> deny = const [],
  List<String> allow = const [],
  bool custom = true,
}) => Room(
  roomId: 'r',
  groupId: 'g',
  name: 'r',
  memberIds: const ['owner', 'a', 'b', 'c', 'd'],
  createdAt: Timestamp.fromMillisecondsSinceEpoch(0),
  customSettingsEnabled: custom,
  postDenyRoleIds: deny,
  postAllowRoleIds: allow,
);

bool _can(Room? room, String user) =>
    canPostInRoom(group: _group, room: room, userId: user);

void main() {
  test('上書きが無ければ全員が投稿できる', () {
    expect(_can(_room(), 'a'), isTrue);
    expect(_can(null, 'd'), isTrue);
  });

  test('全員を禁止すると、ロールの無い人は投稿できない。長は投稿できる', () {
    final room = _room(deny: [kEveryonePostOverrideId]);
    expect(_can(room, 'd'), isFalse);
    expect(_can(room, 'owner'), isTrue);
  });

  test('全員を禁止して、あるロールを許可すると、そのロールだけが投稿できる', () {
    final room = _room(deny: [kEveryonePostOverrideId], allow: ['mod']);
    expect(_can(room, 'a'), isTrue);
    expect(_can(room, 'd'), isFalse);
    expect(_can(room, 'b'), isFalse);
  });

  test('ロールの禁止は、そのロールの人だけに効く', () {
    final room = _room(deny: ['mute']);
    expect(_can(room, 'b'), isFalse);
    expect(_can(room, 'a'), isTrue);
    expect(_can(room, 'd'), isTrue);
  });

  test('禁止と許可が重なると、許可が勝つ', () {
    final room = _room(deny: ['mute'], allow: ['mod']);
    expect(_can(room, 'c'), isTrue);
    expect(_can(room, 'b'), isFalse);
  });

  test('寄合独自の設定がオフの間は、上書きがあっても全員が投稿できる', () {
    final room = _room(deny: [kEveryonePostOverrideId], custom: false);
    expect(_can(room, 'd'), isTrue);
  });

  test('保存と読み込みで、上書きが保たれる', () {
    final room = _room(deny: ['mute'], allow: ['mod']);
    final json = room.toJson();
    final back = Room.fromJson('r', json);
    expect(back.postDenyRoleIds, ['mute']);
    expect(back.postAllowRoleIds, ['mod']);
    // 古い寄合のデータ（項目が無い）は、上書き無しとして読む。
    json
      ..remove('postDenyRoleIds')
      ..remove('postAllowRoleIds');
    expect(Room.fromJson('r', json).postDenyRoleIds, isEmpty);
  });

  group('メンバーのタイムアウト', () {
    final now = DateTime(2026, 12, 22, 12);

    test('期限が先なら効き、過ぎたか無ければ効かない', () {
      expect(isTimedOut(now.add(const Duration(minutes: 1)), now), isTrue);
      expect(isTimedOut(now, now), isFalse);
      expect(isTimedOut(now.subtract(const Duration(hours: 1)), now), isFalse);
      expect(isTimedOut(null, now), isFalse);
    });

    test('選べる期間は10分・1時間・1日・1週間で、最長は規則の上限の7日', () {
      expect(kMemberTimeoutChoices, [
        const Duration(minutes: 10),
        const Duration(hours: 1),
        const Duration(days: 1),
        const Duration(days: 7),
      ]);
    });

    test('新しい権限は全権限の一覧に入っている', () {
      expect(GroupPermission.all, contains(GroupPermission.moderateMembers));
    });
  });
}
