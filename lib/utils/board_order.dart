import '../models/board.dart';

/// 看板・一覧の並びの計算（2026-12-02、談論）。Firestoreに依存しない純関数。

/// 列の中のカードの`order`の間隔。末尾に足す時はこの分だけ後ろへ置く。
const double kBoardOrderStep = 1024;

/// [columnId]の列の末尾に置く`order`。列が空なら[kBoardOrderStep]。
double orderForAppend(Iterable<BoardCard> cards, String columnId) {
  var max = 0.0;
  for (final card in cards) {
    if (card.columnId == columnId && card.order > max) max = card.order;
  }
  return max + kBoardOrderStep;
}

/// 並べ済みの[column]のカード（`order`の昇順）の、[index]の位置へ入れる時の`order`。
/// [index]は、動かすカードを除いた並びでの位置。前後の中間値を返す。
double orderForInsert(List<BoardCard> column, int index) {
  if (column.isEmpty) return kBoardOrderStep;
  if (index <= 0) return column.first.order - kBoardOrderStep;
  if (index >= column.length) return column.last.order + kBoardOrderStep;
  return (column[index - 1].order + column[index].order) / 2;
}

/// ドラッグの落とし先の番号。[midpoints]は、項目の中央の座標を上から順に並べたもの。指が
/// 中央より上ならその項目の前、下なら後ろ。
int dropSlot(Iterable<double> midpoints, double y) =>
    midpoints.where((m) => y >= m).length;

/// 画面の並びでの落とし先[slot]を、動かす項目を除いた並びでの番号に直す。[ids]に
/// [draggedId]が無い時（別の列から来た時）は、そのまま。
int indexWithoutDragged(List<String> ids, String draggedId, int slot) {
  final from = ids.indexOf(draggedId);
  return from >= 0 && from < slot ? slot - 1 : slot;
}

/// [id]の列を、画面の並びでの落とし先[slot]へ移した並び。
List<BoardColumn> moveColumn(List<BoardColumn> columns, String id, int slot) {
  final from = columns.indexWhere((c) => c.id == id);
  if (from < 0) return columns;
  final result = List<BoardColumn>.of(columns);
  final moved = result.removeAt(from);
  result.insert((from < slot ? slot - 1 : slot).clamp(0, result.length), moved);
  return result;
}

/// 存在する列にカードを振り分ける。列が消えている（または空の）カードは先頭の列に寄せる。
/// 各列の中は`order`の昇順。列が無い時は空のまま。
Map<String, List<BoardCard>> groupCardsByColumn(
  List<BoardColumn> columns,
  Iterable<BoardCard> cards,
) {
  final result = {for (final c in columns) c.id: <BoardCard>[]};
  if (columns.isEmpty) return result;
  final first = columns.first.id;
  for (final card in cards) {
    (result[card.columnId] ?? result[first])!.add(card);
  }
  for (final list in result.values) {
    list.sort((a, b) => a.order.compareTo(b.order));
  }
  return result;
}

/// 進行中を表す状態の名前。日本語・英語・フランス語の既定名。
const kBoardInProgressNames = {'進行中', 'In progress', 'En cours'};

/// 横画面で談論を開いた時に、自動で選ぶカード（2026-12-07）。名前が進行中の状態の先頭、
/// 無い、または空なら、看板の上から数えて最初のカード。カードが無ければnull。
BoardCard? pickInitialBoardCard(Board board, Iterable<BoardCard> cards) {
  final grouped = groupCardsByColumn(board.columns, cards);
  for (final column in board.columns) {
    if (!kBoardInProgressNames.contains(column.name.trim())) continue;
    final list = grouped[column.id];
    if (list != null && list.isNotEmpty) return list.first;
  }
  for (final column in board.columns) {
    final list = grouped[column.id];
    if (list != null && list.isNotEmpty) return list.first;
  }
  return null;
}
