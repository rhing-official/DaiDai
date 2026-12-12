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

  /// 類似色の揺れの幅。色相±14°、明度±0.06。
  static const double hueSwing = 14;
  static const double lightnessSwing = 0.06;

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

  /// 位相`phase`（-1〜1）で、類似色へ揺らした色。
  static Color swing(HSLColor base, double phase) {
    final p = phase.clamp(-1.0, 1.0);
    return base
        .withHue(_wrap(base.hue + hueSwing * p))
        .withLightness((base.lightness + lightnessSwing * p).clamp(0.0, 1.0))
        .toColor();
  }

  static double _wrap(double hue) => ((hue % 360) + 360) % 360;
}
