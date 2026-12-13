import 'dart:ui';

import 'package:daidai/models/slide_transition_style.dart';
import 'package:daidai/theme/motion.dart';
import 'package:daidai/widgets/sweep_reveal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('全ての種類の基準の長さが同じ', () {
    expect(popSlideDuration, kSlideBaseDuration);
    expect(drawSlideDuration, kSlideBaseDuration);
    expect(sweepSlideDuration, kSlideBaseDuration);
  });

  test('走りは、幅が基準なら基準の長さ。広いと伸び、狭いと縮むが、緩やか', () {
    Duration d(double w) =>
        revealDurationFor(Size(w, 800), SlideTransitionStyle.sweep);
    expect(d(400), kSlideBaseDuration);
    // 幅が4倍でも、長さは2倍（平方根）。1.5倍の上限で止まる。
    expect(d(1600), kSlideBaseDuration * 1.5);
    expect(
      d(800).inMicroseconds,
      greaterThan(kSlideBaseDuration.inMicroseconds),
    );
    expect(d(800), lessThan(kSlideBaseDuration * 1.5));
    // 狭くても、0.8倍より縮まない。
    expect(d(50), kSlideBaseDuration * 0.8);
    // 単調。
    var last = Duration.zero;
    for (final w in [100.0, 300.0, 400.0, 600.0, 900.0, 1400.0]) {
      expect(d(w), greaterThanOrEqualTo(last));
      last = d(w);
    }
  });

  test('描きは、対角線が基準なら基準の長さ。同じく、緩やかに伸縮する', () {
    final base = revealDurationFor(
      const Size(400, 800),
      SlideTransitionStyle.draw,
    );
    expect((base - kSlideBaseDuration).inMilliseconds.abs(), lessThan(3));
    final big = revealDurationFor(
      const Size(1600, 3200),
      SlideTransitionStyle.draw,
    );
    expect(big, kSlideBaseDuration * 1.5);
    final small = revealDurationFor(
      const Size(40, 80),
      SlideTransitionStyle.draw,
    );
    expect(small, kSlideBaseDuration * 0.8);
  });

  test('走り・描き以外は、領域によらず基準の長さ', () {
    for (final s in SlideTransitionStyle.values) {
      if (s.usesSweep || s.usesDraw) continue;
      expect(revealDurationFor(const Size(1600, 900), s), kSlideBaseDuration);
    }
  });
}
