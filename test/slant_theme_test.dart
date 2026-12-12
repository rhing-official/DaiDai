import 'package:daidai/theme/slant/slant_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _ratio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  slantBorderTests();
  test('斜陽: 文字と地・面の比が、本文の基準 4.5 以上', () {
    expect(
      _ratio(SlantColors.ink, SlantColors.background),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _ratio(SlantColors.ink, SlantColors.surface),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('斜陽: 白文字と赤の面の比が、大きな文字の基準 3 以上', () {
    expect(_ratio(Colors.white, SlantColors.red), greaterThanOrEqualTo(3));
  });

  test('斜陽: テーマは黒の地で、マーカーを持つ', () {
    final theme = SlantTheme.build(SlantColors.red, null);
    expect(theme.brightness, Brightness.dark);
    expect(theme.extension<SlantThemeMarker>(), isNotNull);
    expect(theme.scaffoldBackgroundColor.computeLuminance(), lessThan(0.05));
  });

  test('斜陽: 吹き出しも、他の面と同じ、辺が斜めの平行四辺形', () {
    expect(slantBubbleShape(), isA<SlantBorder>());
  });

  test('斜陽: 斜めのずれは固定で、幅が広くても変わらない', () {
    for (final w in [48.0, 400.0, 1200.0]) {
      final path = slantParallelogramPath(Rect.fromLTWH(0, 0, w, 100));
      final b = path.getBounds();
      expect(b.width, w);
      // 上の左端は、固定のずれの分だけ削れ、広い箱でも、それ以上は削れない。
      expect(path.contains(const Offset(kSlantPx - 1, 1)), isFalse);
      expect(path.contains(const Offset(kSlantPx + 1, 1)), isTrue);
    }
  });
}

void slantBorderTests() {
  test('斜陽: 斜めの面は、左右の辺が傾く', () {
    const rect = Rect.fromLTWH(0, 0, 100, 40);
    final path = const SlantBorder(slant: 20).getOuterPath(rect);
    // 上の左端は削れ、下の左端は残る。
    expect(path.contains(const Offset(2, 2)), isFalse);
    expect(path.contains(const Offset(2, 38)), isTrue);
    expect(path.contains(const Offset(98, 2)), isTrue);
    expect(path.contains(const Offset(98, 38)), isFalse);
  });

  test('斜陽: 背景を選ぶと、その明るさで文字が白か黒になり、読める比を保つ', () {
    double contrast(Color a, Color b) {
      final la = a.computeLuminance(), lb = b.computeLuminance();
      final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
      return (hi + 0.05) / (lo + 0.05);
    }

    for (final bg in [
      const Color(0xFFF5F0E6),
      const Color(0xFF203040),
      const Color(0xFFFFFFFF),
      const Color(0xFF000000),
    ]) {
      final theme = SlantTheme.build(
        const Color(0xFFD80000),
        null,
        background: bg,
      );
      final text = theme.colorScheme.onSurface;
      expect(
        contrast(text, theme.scaffoldBackgroundColor),
        greaterThanOrEqualTo(4.5),
        reason: '$bg',
      );
    }
    // 既定（背景の指定なし）は、黒の地のまま。
    final def = SlantTheme.build(const Color(0xFFD80000), null);
    expect(def.scaffoldBackgroundColor, SlantColors.background);
    SlantTheme.build(const Color(0xFFD80000), null); // 縁の色を、既定へ戻す。
  });
}
