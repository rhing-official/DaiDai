import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:daidai/models/group.dart';
import 'package:flutter_test/flutter_test.dart';

Group _group(Map<String, dynamic> extra) => Group.fromJson('g1', {
  'name': '広場',
  'ownerId': 'owner',
  'memberIds': ['owner'],
  'memberRoles': {'owner': 'owner'},
  'createdAt': Timestamp.fromMillisecondsSinceEpoch(0),
  ...extra,
});

void main() {
  test('古い広場は、参加時に付けるロールなしとして読む', () {
    expect(_group({}).joinRoleId, isNull);
    expect(_group({}).toJson().containsKey('joinRoleId'), isFalse);
  });

  test('参加時に付けるロールを読み、書き出せる', () {
    final group = _group({'joinRoleId': 'r1'});
    expect(group.joinRoleId, 'r1');
    expect(group.toJson()['joinRoleId'], 'r1');
  });
}
