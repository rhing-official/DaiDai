import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// 選択の動き「揺らぎ」（2026-12-12）の、動く2色。アクセントカラー（劇画は背景色）から導く。
///
/// 参考動画の画素から測った対応: 基準の赤`#C10010`は色相355°・彩度100%・明度38%。動く色は、
/// ピンクの`#fc0048`が色相343°・彩度100%・明度49%、水色の`#33fefe`が色相180°・彩度100%・
/// 明度60%。この対応を、任意のアクセントへ当てはめる。ピンクは「色相を−12.1°・明度を+0.116」、
/// 水色は「色相を+185.0°、明度0.60」。補色（+180°）より少し先に取るのは、基準がそうなっている為。
class FlickerPalette {
  const FlickerPalette({required this.pink, required this.cyan});

  /// 面に近い側の動く色。アクセントに近い色相を保つ。
  final HSLColor pink;

  /// 後ろ端の細い欠片の色。アクセントの反対側の色相。
  final HSLColor cyan;

  static const double _pinkHueShift = -12.1;
  static const double _pinkLightnessShift = 0.116;
  static const double _cyanHueShift = 185.0;
  static const double _cyanLightness = 0.60;

  /// 彩度の下限。無彩色に近いアクセントでも、欠片が見える程度の色味を持たせる。
  static const double _minSaturation = 0.85;

  factory FlickerPalette.fromAccent(Color accent) {
    final h = HSLColor.fromColor(accent);
    final s = math.max(h.saturation, _minSaturation);
    final pinkL = math.min(h.lightness + _pinkLightnessShift, 0.62);
    return FlickerPalette(
      pink: HSLColor.fromAHSL(1, _wrap(h.hue + _pinkHueShift), s, pinkL),
      cyan: HSLColor.fromAHSL(
        1,
        _wrap(h.hue + _cyanHueShift),
        1,
        _cyanLightness,
      ),
    );
  }

  /// 欠片の下に載る文字・記号の色[foreground]との対比を、[minContrast]以上にした色（2026-12-13、ユーザー指示
  /// 「文字・記号に重なっても、視認できなくしたくない」）。欠片は文字の後ろに敷き、文字は常に前に出る。
  /// そのままでは、暗いテーマの白い文字が、明るい水色の上で読めない。明度だけを、文字から遠ざける向きへ
  /// 動かす。色相は動かさない。色は固定なので（2026-12-13、ユーザー指示）、その色で基準を満たす。
  FlickerPalette fitTo(Color foreground, {double minContrast = 4.5}) =>
      FlickerPalette(
        pink: _fit(pink, foreground, minContrast),
        cyan: _fit(cyan, foreground, minContrast),
      );

  static HSLColor _fit(HSLColor base, Color fg, double minContrast) {
    double worst(HSLColor c) => contrastRatio(c.toColor(), fg);

    // 文字が明るければ暗く、暗ければ明るくする。
    final step = fg.computeLuminance() > 0.4 ? -0.01 : 0.01;
    var c = base;
    while (worst(c) < minContrast) {
      final l = c.lightness + step;
      if (l < 0 || l > 1) break;
      c = c.withLightness(l);
    }
    return c;
  }

  /// 2色の対比（WCAGの比）。不透明な色どうし。
  static double contrastRatio(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final hi = math.max(la, lb);
    final lo = math.min(la, lb);
    return (hi + 0.05) / (lo + 0.05);
  }

  static double _wrap(double hue) => ((hue % 360) + 360) % 360;
}
