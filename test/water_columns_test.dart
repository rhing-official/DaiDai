import 'package:daidai/widgets/water_columns.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('片側から水を入れると、反対側へ広がり、量は入れた分だけ', () {
    final w = WaterColumns();
    // 反対の壁で跳ね返る前（波の位相に左右されない間）に確かめる。
    for (var i = 0; i < 4; i++) {
      w.add(0.1, 0.75);
      w.step(1 / 60);
    }
    expect(w.total, closeTo(3, 1e-6));
    // 入れた側が深い。
    expect(w.depthAt(0.1), greaterThan(w.depthAt(0.9)));
  });

  test('水は、流れて広がり、やがて平らに収まり、量は保たれる', () {
    final w = WaterColumns();
    w.add(0.05, 12, spread: 1.2);
    final before = w.total;
    for (var i = 0; i < 60 * 6; i++) {
      w.step(1 / 60);
    }
    expect(w.total, closeTo(before, 1e-6));
    expect(w.activity, lessThan(0.2));
    expect((w.depthAt(0.05) - w.depthAt(0.95)).abs(), lessThan(0.1));
  });

  test('水を抜くと、抜いた量だけ減る（足りなければあるだけ）', () {
    final w = WaterColumns()..fillInstantly();
    final removed = w.remove(0.9, 6);
    expect(removed, closeTo(6, 1e-6));
    expect(w.total, closeTo(18, 1e-6));
    expect(w.remove(0.5, 100), closeTo(18, 1e-6));
    expect(w.total, closeTo(0, 1e-6));
  });

  test('水深は、負にならず、上限を超えない', () {
    final w = WaterColumns();
    w.add(0.5, 30);
    w.impulse(0.5, 3);
    for (var i = 0; i < 300; i++) {
      w.step(1 / 30);
    }
    expect(
      w.depths.every((d) => d >= 0 && d <= WaterColumns.maxDepth + 1e-6),
      isTrue,
    );
  });

  test('満水で収まると、isFullになる', () {
    final w = WaterColumns()..fillInstantly();
    expect(w.isFull, isTrue);
    expect(w.isEmpty, isFalse);
    w.remove(0.5, 100);
    expect(w.isEmpty, isTrue);
  });

  test('幅が広いほど、波が反対の壁へ着くのが遅い（実寸に合わせる）', () {
    double arrival(double width) {
      final w = WaterColumns()..fitWidth(width);
      w.add(0.05, 8, spread: 1.2);
      var t = 0.0;
      while (t < 3) {
        w.step(1 / 240);
        t += 1 / 240;
        if (w.depthAt(0.95) > 0.1) return t;
      }
      return t;
    }

    final narrow = arrival(60);
    final base = arrival(WaterColumns.referenceWidth);
    final wide = arrival(600);
    // 基準より狭い項目は、基準と同じ（速くしない）。
    expect(narrow, closeTo(base, 1e-9));
    expect(wide, greaterThan(base * 1.2));
  });

  test('幅を合わせても、水の量は保たれ、水深は負にならない', () {
    final w = WaterColumns()..fitWidth(500);
    w.add(0.05, 12, spread: 1.2);
    final before = w.total;
    for (var i = 0; i < 60 * 8; i++) {
      w.step(1 / 60);
      expect(
        w.depths.every((d) => d >= 0 && d <= WaterColumns.maxDepth + 1e-9),
        isTrue,
      );
    }
    expect(w.total, closeTo(before, 1e-6));
  });

  test('水が浅いほど、波は反対の壁へ着くのが遅い（水深に応じた波の速さ）', () {
    double arrival(double baseDepth) {
      final w = WaterColumns();
      for (var i = 0; i < w.count; i++) {
        w.depths[i] = baseDepth;
      }
      w.add(0.05, 3, spread: 1.2);
      var t = 0.0;
      while (t < 3) {
        w.step(1 / 240);
        t += 1 / 240;
        if (w.depthAt(0.95) > baseDepth + 0.05) return t;
      }
      return t;
    }

    final deep = arrival(0.9);
    final shallow = arrival(0.25);
    expect(shallow, greaterThan(deep * 1.1));
    // 浅くても、止まらずに広がる。
    expect(shallow, lessThan(3));
  });
}
