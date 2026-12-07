import 'package:daidai/models/notice.dart';
import 'package:daidai/repositories/direct_message_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('一対の並びで、お触れのidが寄合の並びに混ざらない', () {
    final fields = dmItemOrderFields(['r1', 'notice:n1', 'board:b1', 'r2']);
    expect(fields['roomOrder'], ['r1', 'r2']);
    expect(fields['boardOrder'], ['b1']);
    expect(fields['noticeOrder'], ['n1']);
    expect(fields['itemOrder'], ['r1', 'notice:n1', 'board:b1', 'r2']);
  });

  test('一対のお触れはparentId、広場はgroupIdで保存する', () {
    Map<String, dynamic> json(bool isDm) => Notice(
      noticeId: 'n',
      parentId: 'p',
      isDm: isDm,
      name: 'x',
      isPrivate: false,
      memberIds: const ['a', 'b'],
      createdBy: 'a',
    ).toJson();

    expect(json(true)['parentId'], 'p');
    expect(json(true).containsKey('groupId'), isFalse);
    expect(json(false)['groupId'], 'p');
    expect(json(false).containsKey('parentId'), isFalse);

    final dm = Notice.fromJson('n', {'parentId': 'p'});
    expect(dm.isDm, isTrue);
    expect(dm.parentId, 'p');
    final group = Notice.fromJson('n', {'groupId': 'g'});
    expect(group.isDm, isFalse);
    expect(group.parentId, 'g');
  });
}
