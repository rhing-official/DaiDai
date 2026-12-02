import 'dart:math' as math;

import '../models/board.dart';

/// 看板の面（自由に箱を置ける、縦横にスクロールする広い面）の配置の計算（2026-12-02）。
/// 画面に依らない純粋な関数だけにして、試験できるようにする。

/// 箱（列）の幅。
const double kBoardColumnWidth = 270;

/// 箱どうしの間隔（既定の横一列の並びで使う）。
const double kBoardColumnGap = 12;

/// 面の縁の余白。
const double kBoardCanvasPadding = 12;

/// 箱の高さの上限。カード10件を超えたら、この高さで止まり、箱の中でスクロールする。
/// 見出し（約44）＋カード10件（1件あたり約68）＋「話題を足す」（約48）の目安。
const double kBoardColumnMaxHeight = 44 + 10 * 68 + 48;

/// 内容の高さの目安（面の広さの計算に使う。実際の高さは、描画で決まる）。
double estimatedColumnHeight(int cardCount) =>
    math.min(kBoardColumnMaxHeight, 44.0 + cardCount * 68 + 48);

/// 全ての列の位置を決める。保存された位置が有る列はそれを使い、無い列は、今までの横一列の並び
/// （左から順に、上端）に置く。
Map<String, BoardPoint> resolvePositions(
  List<String> columnIds,
  Map<String, BoardPoint> saved,
) {
  return {
    for (final (i, id) in columnIds.indexed)
      id:
          saved[id] ??
          BoardPoint(
            kBoardCanvasPadding + i * (kBoardColumnWidth + kBoardColumnGap),
            kBoardCanvasPadding,
          ),
  };
}

/// 新しく足す列の位置。今ある箱の一番右の、隣の上端。
BoardPoint nextColumnPosition(Map<String, BoardPoint> resolved) {
  if (resolved.isEmpty) {
    return const BoardPoint(kBoardCanvasPadding, kBoardCanvasPadding);
  }
  final right = resolved.values.map((p) => p.x).reduce(math.max);
  return BoardPoint(
    right + kBoardColumnWidth + kBoardColumnGap,
    kBoardCanvasPadding,
  );
}

/// 面の大きさ。置いた箱の右端・下端に余白を足し、表示の領域より小さくならない。
({double width, double height}) canvasSize({
  required Map<String, BoardPoint> positions,
  required Map<String, int> cardCounts,
  required double viewportWidth,
  required double viewportHeight,
}) {
  var width = 0.0;
  var height = 0.0;
  for (final e in positions.entries) {
    width = math.max(width, e.value.x + kBoardColumnWidth);
    height = math.max(
      height,
      e.value.y + estimatedColumnHeight(cardCounts[e.key] ?? 0),
    );
  }
  return (
    width: math.max(viewportWidth, width + kBoardCanvasPadding * 2),
    height: math.max(viewportHeight, height + kBoardCanvasPadding * 2),
  );
}

/// ドラッグで動かした位置を、面の外（左・上）へ出ないよう、0以上に丸める。
BoardPoint clampPoint(double x, double y) =>
    BoardPoint(math.max(0, x), math.max(0, y));
