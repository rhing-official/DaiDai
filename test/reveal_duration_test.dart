import 'dart:ui';

import 'package:daidai/models/slide_transition_style.dart';
import 'package:daidai/theme/motion.dart';
import 'package:daidai/widgets/sweep_reveal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('走りは、幅に比例し、速さが固定', () {
    Duration d(double w) =>
        revealDurationFor(Size(w, 800), SlideTransitionStyle.sweep);
    expect(d(400), sweepSlideDuration);
    expect(d(800).inMicroseconds, sweepSlideDuration.inMicroseconds * 2);
    expect(d(200).inMicroseconds, sweepSlideDuration.inMicroseconds ~/ 2);
  });

  test('描きは、対角線に比例する', () {
    final base = revealDurationFor(
      const Size(400, 800),
      SlideTransitionStyle.draw,
    );
    expect((base - drawSlideDuration).inMilliseconds.abs(), lessThan(3));
    final big = revealDurationFor(
      const Size(800, 1600),
      SlideTransitionStyle.draw,
    );
    expect(
      (big.inMicroseconds / base.inMicroseconds - 2).abs(),
      lessThan(0.01),
    );
  });

  test('走り・描き以外は、領域によらない', () {
    for (final s in SlideTransitionStyle.values) {
      if (s.usesSweep || s.usesDraw) continue;
      expect(revealDurationFor(const Size(1600, 900), s), popSlideDuration);
    }
  });
}
