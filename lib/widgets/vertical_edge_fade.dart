import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart' show Theme;
import 'package:flutter/widgets.dart';

/// 画面の塗りが透明で、背景の層（粒子・意匠）が見えているか。縦画面の詳細も、横画面の詳細ペインも、
/// この時だけ[VerticalEdgeFade]で上下端を滲ませる（2026-12-05）。
bool backdropLayered(BuildContext context) =>
    Theme.of(context).scaffoldBackgroundColor.a < 1;

/// [child]の上端と下端を、透明へ滲ませる（2026-12-04）。背景の層（粒子・意匠）が見える透明な面の上で、
/// スクロールする中身が、領域の端でくっきり切り取られて見えないようにする。背景色は重ねず、
/// アルファだけを落とすので、背景が単色・画像・粒子のどれでも破綻しない。
///
/// [enabled]がfalseの間は、全て不透明にする。`ShaderMask`は常に挟み、有無で木の形を変えない
/// （子の画面が再マウントされない為）。
class VerticalEdgeFade extends StatelessWidget {
  const VerticalEdgeFade({
    required this.child,
    this.top = defaultFade,
    this.bottom = defaultFade,
    this.enabled = true,
    super.key,
  });

  final Widget child;

  /// 上端・下端の、透明から不透明になるまでの長さ。
  final double top;
  final double bottom;
  final bool enabled;

  static const double defaultFade = 24;

  /// 高さ[height]に対する、グラデーションの境目の位置（0〜1、単調に増える）。
  /// `top + bottom`が高さを超える時は、2つの長さを按分して重ならないようにする。
  @visibleForTesting
  static (double, double) fadeFractions(
    double height,
    double top,
    double bottom,
  ) {
    if (height <= 0) return (0, 1);
    var t = math.max(0.0, top);
    var b = math.max(0.0, bottom);
    final sum = t + b;
    if (sum > height) {
      t = t / sum * height;
      b = b / sum * height;
    }
    return (t / height, 1 - b / height);
  }

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) {
        if (!enabled) {
          return ui.Gradient.linear(
            Offset.zero,
            Offset(0, math.max(rect.height, 1)),
            const [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
          );
        }
        final (a, b) = fadeFractions(rect.height, top, bottom);
        return ui.Gradient.linear(
          Offset(0, rect.top),
          Offset(0, rect.bottom),
          const [
            Color(0x00FFFFFF),
            Color(0xFFFFFFFF),
            Color(0xFFFFFFFF),
            Color(0x00FFFFFF),
          ],
          [0.0, a, b, 1.0],
        );
      },
      child: child,
    );
  }
}

/// [child]の左端と右端を、透明へ滲ませる（2026-12-06）。[VerticalEdgeFade]の横版で、横スクロールの
/// 領域（寄合タブバーなど）の端が、くっきり切り取られて見えないようにする。背景色は重ねず、
/// アルファだけを落とす。[enabled]がfalseの間は全て不透明で、`ShaderMask`は常に挟む。
class HorizontalEdgeFade extends StatelessWidget {
  const HorizontalEdgeFade({
    required this.child,
    this.left = defaultFade,
    this.right = defaultFade,
    this.enabled = true,
    super.key,
  });

  final Widget child;

  /// 左端・右端の、透明から不透明になるまでの長さ。
  final double left;
  final double right;
  final bool enabled;

  /// 横は、タブバーなど高さの低い領域に使うので、縦より短い。
  static const double defaultFade = 16;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) {
        if (!enabled) {
          return ui.Gradient.linear(
            Offset.zero,
            Offset(math.max(rect.width, 1), 0),
            const [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
          );
        }
        // 境目の計算は、縦と同じ（幅を高さの代わりに渡す）。
        final (a, b) = VerticalEdgeFade.fadeFractions(rect.width, left, right);
        return ui.Gradient.linear(
          Offset(rect.left, 0),
          Offset(rect.right, 0),
          const [
            Color(0x00FFFFFF),
            Color(0xFFFFFFFF),
            Color(0xFFFFFFFF),
            Color(0x00FFFFFF),
          ],
          [0.0, a, b, 1.0],
        );
      },
      child: child,
    );
  }
}
