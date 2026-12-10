import 'dart:ui';

import 'package:daidai/widgets/scribble_paint.dart';
import 'package:flutter_test/flutter_test.dart';

/// 切り抜きの形の大きさを、細かい格子の点で数える。
int _covered(Path path, Rect rect) {
  var n = 0;
  for (var x = rect.left; x < rect.right; x += 4) {
    for (var y = rect.top; y < rect.bottom; y += 4) {
      if (path.contains(Offset(x, y))) n++;
    }
  }
  return n;
}

void main() {
  for (final size in const [Size(300, 60), Size(400, 600)]) {
    test('描きの切り抜きは滑らかに増える ${size.height}', () {
      final rect = Offset.zero & size;
      expect(ScribblePen.clipPath(rect, 0).getBounds().isEmpty, isTrue);
      const steps = 200;
      var prev = 0;
      var maxJump = 0;
      for (var i = 1; i <= steps; i++) {
        final n = _covered(ScribblePen.clipPath(rect, i / steps), rect);
        expect(n, greaterThanOrEqualTo(prev));
        if (n - prev > maxJump) maxJump = n - prev;
        prev = n;
      }
      final all = (size.width / 4).ceil() * (size.height / 4).ceil();
      expect(prev, all);
      // 1コマで全体の10%を超えて増えない。
      expect(maxJump, lessThan(all * 0.10));
    });
  }
}
