import 'package:daidai/models/group_call.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('通話の範囲idは、広場idと寄合idから作り、元に戻せる', () {
    final scope = groupCallScopeId('g1', 'r1');
    expect(scope, 'g1__r1');
    expect(groupIdOfCallScope(scope), 'g1');
    expect(roomIdOfCallScope(scope), 'r1');
  });

  test('寄合が無い（古い）通話は、広場idそのもの', () {
    expect(groupCallScopeId('g1', null), 'g1');
    expect(groupCallScopeId('g1', ''), 'g1');
    expect(groupIdOfCallScope('g1'), 'g1');
    expect(roomIdOfCallScope('g1'), isNull);
  });

  test('別の寄合の通話は、別の範囲になる', () {
    expect(
      groupCallScopeId('g1', 'r1') == groupCallScopeId('g1', 'r2'),
      isFalse,
    );
  });
}
