import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/models/call.dart';

void main() {
  test('同時発信は、発信側のidの辞書順で小さい側の通話が残る', () {
    // 自分(b)が発信中に、a からの着信が来た: 着信が勝つ。
    expect(
      incomingCallWinsCollision(ownCallerId: 'b', incomingCallerId: 'a'),
      isTrue,
    );
    // 自分(a)が発信中に、b からの着信が来た: 自分が勝つ。
    expect(
      incomingCallWinsCollision(ownCallerId: 'a', incomingCallerId: 'b'),
      isFalse,
    );
  });

  test('双方が同じ結果になる: 勝者はちょうど1人', () {
    for (final pair in [
      ('u1', 'u2'),
      ('Zed', 'abc'),
      ('x', 'xx'),
    ]) {
      final aWins = incomingCallWinsCollision(
        ownCallerId: pair.$1,
        incomingCallerId: pair.$2,
      );
      final bWins = incomingCallWinsCollision(
        ownCallerId: pair.$2,
        incomingCallerId: pair.$1,
      );
      expect(aWins != bWins, isTrue, reason: '$pair');
    }
  });
}
