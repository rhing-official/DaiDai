import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

/// 上下の滲みで共有する部品（2026-12-25）。透明にする曲線と、端をぼかす帯。

/// ぼかしの強さ。端の側の帯ほど重なって強くなる。
const _blurSigmas = [1.0, 1.2, 1.5, 2.0];

/// 帯を1枚重ねるごとに、短くする割合。
const _blurStep = 0.2;

/// 透明にする曲線を刻む段の数。
const kEdgeFadeSteps = 16;

/// 端の側（[u]が0）を透明、内側（1）を不透明にする曲線。smoothstepの2乗。
double edgeFadeEase(double u) {
  final s = u * u * (3 - 2 * u);
  return s * s;
}

/// 上端（[atTop]がfalseなら下端）から[offset]の位置より内側へ[extent]の範囲を、端へ近いほど
/// 強くぼかす帯。端の側を共有する、長さの違う帯を重ねる。透明にするだけでは、枠線の輪郭が
/// くっきり残る。`Stack`の子として使う。
List<Widget> edgeBlurStrips({
  required double offset,
  required double extent,
  required bool atTop,
}) {
  if (extent <= 0) return const [];
  return [
    for (var i = 0; i < _blurSigmas.length; i++)
      Positioned(
        left: 0,
        right: 0,
        top: atTop ? offset : null,
        bottom: atTop ? null : offset,
        height: extent * (1 - i * _blurStep),
        child: IgnorePointer(
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: _blurSigmas[i],
                sigmaY: _blurSigmas[i],
                tileMode: TileMode.clamp,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
  ];
}
