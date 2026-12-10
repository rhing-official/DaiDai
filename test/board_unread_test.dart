import 'package:daidai/models/conversation_prefs.dart';
import 'package:flutter_test/flutter_test.dart';

// 談論のカードごとの未読の返信（2026-12-10）。談論の合計は、カードの合計。
void main() {
  final unread = {
    'r1': 2,
    'board:b1:c1': 3,
    'board:b1:c2': 4,
    'board:b2:c9': 5,
    'board:b1:c3': 0,
  };

  test('カードごとの件数は、その談論の0より大きいものだけ', () {
    expect(boardCardUnreadOf(unread, 'b1'), {'c1': 3, 'c2': 4});
    expect(boardCardUnreadOf(unread, 'b9'), isEmpty);
  });

  test('談論の合計は、カードの合計で、寄合や他の談論を含まない', () {
    expect(boardUnreadTotal(unread, 'b1'), 7);
    expect(boardUnreadTotal(unread, 'b2'), 5);
    expect(boardUnreadTotal(unread, 'b'), 0);
  });

  test('鍵は、談論とカードのidから作る', () {
    expect(boardCardUnreadKey('b1', 'c1'), 'board:b1:c1');
  });
}
