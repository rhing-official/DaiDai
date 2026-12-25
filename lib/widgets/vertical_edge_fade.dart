import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart' show Theme;
import 'package:flutter/widgets.dart';

import 'edge_blur.dart';

/// 画面の塗りが透明で、背景の層（粒子・意匠）が見えているか。縦画面の詳細も、横画面の詳細ペインも、
/// この時だけ[VerticalEdgeFade]で上下端を滲ませる（2026-12-05）。
bool backdropLayered(BuildContext context) =>
    Theme.of(context).scaffoldBackgroundColor.a < 1;

/// [child]の上端と下端を、透明へ滲ませてぼかす（2026-12-04、ぼかしは2026-12-25）。縦にスクロール
/// する中身が、領域の端でくっきり切り取られて見えないようにする。背景色は重ねず、アルファだけを
/// 落とすので、背景が単色・画像・粒子のどれでも破綻しない。
///
/// 掛けるのは、子のスクロールに**続きが有る側だけ**。止まった先頭・末尾は薄くならない。
/// アプリの全ての縦スクロールに、`NoVerticalOverscrollBehavior`が付けるので、画面の側で
/// 包まない。外す時は[WithoutEdgeFade]、長さを変える時は[EdgeFadeExtents]を使う。
/// `ShaderMask`は常に挟み、ぼかしの帯は子の後ろへ足すので、子は作り直されない。
class VerticalEdgeFade extends StatefulWidget {
  const VerticalEdgeFade({required this.child, super.key});

  final Widget child;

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
  State<VerticalEdgeFade> createState() => _VerticalEdgeFadeState();
}

class _VerticalEdgeFadeState extends State<VerticalEdgeFade> {
  /// 画面の上と下に隠れている、中身の長さ。滲みの長さで頭打ちにする。
  final _hidden = ValueNotifier<(double, double)>((0, 0));

  @override
  void dispose() {
    _hidden.dispose();
    super.dispose();
  }

  bool _update(ScrollMetrics metrics, int depth, EdgeFadeExtents extents) {
    if (depth != 0 || metrics.axis != Axis.vertical) return false;
    if (!metrics.hasContentDimensions) return false;
    final reversed = metrics.axisDirection == AxisDirection.up;
    final above = reversed ? metrics.extentAfter : metrics.extentBefore;
    final below = reversed ? metrics.extentBefore : metrics.extentAfter;
    // 低い一覧では、上下が重ならないようにする。
    final half = metrics.viewportDimension / 2;
    _hidden.value = (
      above.clamp(0.0, math.min(extents.top, half)),
      below.clamp(0.0, math.min(extents.bottom, half)),
    );
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final extents = EdgeFadeExtents.of(context);
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _update(n.metrics, n.depth, extents),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _update(n.metrics, n.depth, extents),
        child: ValueListenableBuilder<(double, double)>(
          valueListenable: _hidden,
          child: widget.child,
          builder: (context, hidden, child) => _faded(hidden, child!),
        ),
      ),
    );
  }

  Widget _faded((double, double) hidden, Widget child) {
    final (top, bottom) = hidden;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) {
            final (a, b) = VerticalEdgeFade.fadeFractions(
              rect.height,
              top,
              bottom,
            );
            final alphas = <double>[];
            final stops = <double>[];
            for (var i = 0; i <= kEdgeFadeSteps; i++) {
              final u = i / kEdgeFadeSteps;
              stops.add(a * u);
              alphas.add(a == 0 ? 1 : edgeFadeEase(u));
            }
            for (var i = 0; i <= kEdgeFadeSteps; i++) {
              final u = i / kEdgeFadeSteps;
              stops.add(b + (1 - b) * u);
              alphas.add(b == 1 ? 1 : edgeFadeEase(1 - u));
            }
            return ui.Gradient.linear(
              Offset(0, rect.top),
              Offset(0, math.max(rect.bottom, rect.top + 1)),
              [for (final v in alphas) Color.fromRGBO(0, 0, 0, v)],
              stops,
            );
          },
          child: child,
        ),
        ...edgeBlurStrips(offset: 0, extent: top, atTop: true),
        ...edgeBlurStrips(offset: 0, extent: bottom, atTop: false),
      ],
    );
  }
}

/// この下の一覧の、滲みの長さ。
class EdgeFadeExtents extends InheritedWidget {
  const EdgeFadeExtents({
    required this.top,
    required this.bottom,
    required super.child,
    super.key,
  });

  final double top;
  final double bottom;

  static EdgeFadeExtents of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EdgeFadeExtents>() ??
      const EdgeFadeExtents(
        top: VerticalEdgeFade.defaultFade,
        bottom: VerticalEdgeFade.defaultFade,
        child: SizedBox.shrink(),
      );

  @override
  bool updateShouldNotify(EdgeFadeExtents oldWidget) =>
      top != oldWidget.top || bottom != oldWidget.bottom;
}

/// この下の一覧には、滲みを付けない。
class WithoutEdgeFade extends StatelessWidget {
  const WithoutEdgeFade({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
    child: child,
  );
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
