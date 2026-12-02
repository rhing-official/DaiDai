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

  test('列が無い時は空のまま', () {
    expect(groupCardsByColumn(const [], [card('a', 'c1', 1)]), isEmpty);
  });
}
