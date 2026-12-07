import 'package:daidai/models/board.dart';
import 'package:daidai/utils/board_order.dart';
import 'package:flutter_test/flutter_test.dart';

Board _board(List<String> names) => Board(
  boardId: 'b',
  parentId: 'p',
  name: 'x',
  isPrivate: false,
  memberIds: const [],
  columns: [
    for (var i = 0; i < names.length; i++)
      BoardColumn(id: 'c$i', name: names[i]),
  ],
  createdBy: 'u',
);

BoardCard _card(String id, String col, double order) => BoardCard(
  cardId: id,
  boardId: 'b',
  title: id,
  columnId: col,
  order: order,
  createdBy: 'u',
);

void main() {
  test('進行中の状態の先頭を選ぶ', () {
    final b = _board(['未着手', '進行中', '完了']);
    final cards = [
      _card('a', 'c0', 1),
      _card('x', 'c1', 5),
      _card('y', 'c1', 2),
    ];
    expect(pickInitialBoardCard(b, cards)?.cardId, 'y');
  });
  test('進行中が空なら、最初のカード', () {
    final b = _board(['未着手', '進行中', '完了']);
    final cards = [_card('d', 'c2', 1), _card('a', 'c0', 1)];
    expect(pickInitialBoardCard(b, cards)?.cardId, 'a');
  });
  test('進行中という名前が無ければ、最初のカード', () {
    final b = _board(['A', 'B']);
    final cards = [_card('q', 'c1', 1), _card('p', 'c0', 3)];
    expect(pickInitialBoardCard(b, cards)?.cardId, 'p');
  });
  test('カードが無ければnull', () {
    expect(pickInitialBoardCard(_board(['進行中']), const []), isNull);
  });
}
