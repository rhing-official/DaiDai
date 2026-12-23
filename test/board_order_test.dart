import 'package:flutter_test/flutter_test.dart';
import 'package:daidai/models/board.dart';
import 'package:daidai/utils/board_order.dart';

BoardCard card(String id, String column, double order) => BoardCard(
  cardId: id,
  boardId: 'b',
  title: id,
  columnId: column,
  order: order,
  createdBy: 'u',
);

void main() {
  const columns = [
    BoardColumn(id: 'c1', name: '未着手'),
    BoardColumn(id: 'c2', name: '進行中'),
  ];

  test('列の末尾に足す order は、その列の最大より後ろ', () {
    final cards = [card('a', 'c1', 1024), card('b', 'c1', 3000)];
    expect(orderForAppend(cards, 'c1'), 3000 + kBoardOrderStep);
    expect(orderForAppend(cards, 'c2'), kBoardOrderStep);
  });

  test('間に入れる order は前後の中間、先頭は最初より前、末尾は最後より後ろ', () {
    final column = [card('a', 'c1', 1000), card('b', 'c1', 2000)];
    expect(orderForInsert(column, 1), 1500);
    expect(orderForInsert(column, 0), 1000 - kBoardOrderStep);
    expect(orderForInsert(column, 2), 2000 + kBoardOrderStep);
    expect(orderForInsert(const [], 0), kBoardOrderStep);
  });

  test('カードは列ごとに order の昇順、消えた列のカードは先頭の列へ寄る', () {
    final grouped = groupCardsByColumn(columns, [
      card('x', 'c2', 5),
      card('y', 'c1', 9),
      card('z', 'gone', 1),
    ]);
    expect(grouped['c1']!.map((c) => c.cardId), ['z', 'y']);
    expect(grouped['c2']!.map((c) => c.cardId), ['x']);
  });

  test('落とし先の番号は、中央より上なら前、下なら後ろ', () {
    expect(dropSlot([10, 30, 50], 5), 0);
    expect(dropSlot([10, 30, 50], 20), 1);
    expect(dropSlot([10, 30, 50], 60), 3);
  });

  test('同じ列の中で下へ動かす時は、動かすカードを除いた番号にする', () {
    expect(indexWithoutDragged(['a', 'b', 'c'], 'a', 2), 1);
    expect(indexWithoutDragged(['a', 'b', 'c'], 'c', 1), 1);
    // 別の列から来た時は、そのまま。
    expect(indexWithoutDragged(['a', 'b'], 'x', 2), 2);
  });

  test('列を、落とし先の番号へ移す', () {
    const three = [...columns, BoardColumn(id: 'c3', name: '完了')];
    List<String> ids(List<BoardColumn> c) => [for (final e in c) e.id];
    expect(ids(moveColumn(three, 'c1', 3)), ['c2', 'c3', 'c1']);
    expect(ids(moveColumn(three, 'c3', 0)), ['c3', 'c1', 'c2']);
    expect(ids(moveColumn(three, 'c1', 1)), ['c1', 'c2', 'c3']);
    expect(ids(moveColumn(three, 'gone', 0)), ['c1', 'c2', 'c3']);
  });

  test('列が無い時は空のまま', () {
    expect(groupCardsByColumn(const [], [card('a', 'c1', 1)]), isEmpty);
  });
}
