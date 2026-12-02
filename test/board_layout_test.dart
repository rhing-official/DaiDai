import 'package:daidai/models/board.dart';
import 'package:daidai/utils/board_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('位置の無い列は、今までの横一列の並びに置く', () {
    final p = resolvePositions(['a', 'b', 'c'], const {});
    expect(p['a'], const BoardPoint(12, 12));
    expect(p['b'], const BoardPoint(12 + 282, 12));
    expect(p['c'], const BoardPoint(12 + 564, 12));
  });

  test('保存された位置は、そのまま使う', () {
    final p = resolvePositions(['a', 'b'], const {'b': BoardPoint(500, 300)});
    expect(p['a'], const BoardPoint(12, 12));
    expect(p['b'], const BoardPoint(500, 300));
  });

  test('新しい列は、一番右の箱の隣の上端に置く', () {
    final p = nextColumnPosition(const {
      'a': BoardPoint(12, 12),
      'b': BoardPoint(600, 200),
    });
    expect(p, const BoardPoint(600 + 282, 12));
    expect(nextColumnPosition(const {}), const BoardPoint(12, 12));
  });

  test('面は、箱の右端・下端に余白を足した大きさで、表示の領域より小さくならない', () {
    final big = canvasSize(
      positions: const {'a': BoardPoint(1000, 500)},
      cardCounts: const {'a': 2},
      viewportWidth: 800,
      viewportHeight: 600,
    );
    expect(big.width, 1000 + 270 + 24);
    expect(big.height, 500 + (44 + 2 * 68 + 48) + 24);
    final small = canvasSize(
      positions: const {'a': BoardPoint(12, 12)},
      cardCounts: const {},
      viewportWidth: 800,
      viewportHeight: 600,
    );
    expect(small.width, 800);
    expect(small.height, 600);
  });

  test('カードが多い箱の高さは、上限で止まる', () {
    expect(estimatedColumnHeight(30), kBoardColumnMaxHeight);
    expect(estimatedColumnHeight(0), lessThan(kBoardColumnMaxHeight));
  });

  test('位置は、0未満にならない', () {
    expect(clampPoint(-5, 10), const BoardPoint(0, 10));
  });

  test('位置は、JSONへ往復できる', () {
    const p = BoardPoint(3.5, 7);
    expect(BoardPoint.fromJson(p.toJson()), p);
  });
}
