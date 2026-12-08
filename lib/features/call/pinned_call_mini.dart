import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../providers/call_display_provider.dart';
import 'pinned_call_position.dart';

/// 通話のミニ表示と、そこへ飛ぶ枠（`CallOverlay`・`CallDockFlight`）が共有する情報
/// （2026-12-08）。枠が着く場所と形を本物に合わせ、着くまで本物を隠す。

/// 実際に描かれたミニ表示の位置と形。
class PinnedCallMini {
  const PinnedCallMini({
    required this.rect,
    required this.radius,
    required this.color,
  });

  final Rect rect;
  final double radius;
  final Color color;
}

/// 最後に描かれたミニ表示。通話画面を開いてミニ表示が消えている間も残る。
final pinnedCallMiniShape = ValueNotifier<PinnedCallMini?>(null);

/// ミニ表示の見え方（0で隠す、1で表示）。枠が飛んでいる間だけ1未満になる。
final pinnedCallMiniReveal = ValueNotifier<double>(1);

/// 縮む時間のうち、枠が着いた後に本物と入れ替わる割合。
const kCallMiniHandoff = 0.2;

/// 縮む途中（[value]が1から0へ）の、枠の道のり（1が画面、0がミニ表示。曲線を掛ける前）。
/// 残り[kCallMiniHandoff]の間は、ミニ表示の位置で止まる。
double callMiniTravel(double value) =>
    ((value - kCallMiniHandoff) / (1 - kCallMiniHandoff)).clamp(0.0, 1.0);

/// 縮む途中の、本物のミニ表示の見え方。枠の濃さは、この残り。
double callMiniRevealAt(double value) =>
    (1 - value / kCallMiniHandoff).clamp(0.0, 1.0);

/// 枠が向かう（出てくる）ミニ表示。まだ描かれていなければ、設定から見積もる。
PinnedCallMini pinnedCallMiniTarget({
  required CallMiniStyle style,
  required Offset? offset,
  required Size screen,
  required double topInset,
}) {
  final measured = pinnedCallMiniShape.value;
  if (style != CallMiniStyle.none && measured != null) return measured;
  final size = style == CallMiniStyle.video ? kPinnedCallSize : kPinnedChipSize;
  return PinnedCallMini(
    rect:
        clampPinnedCallOffset(
          offset: offset,
          screen: screen,
          topInset: topInset,
          bubble: size,
        ) &
        size,
    radius: style == CallMiniStyle.video ? 12 : size.height / 2,
    color: Colors.grey.shade900,
  );
}

/// 本物のミニ表示を包み、位置と形を記録して、飛ぶ枠が着くまで隠す。画面全体の`Stack`の
/// 直下の`Positioned`のすぐ内側に置く（位置はその`Stack`からの座標になる）。
class PinnedCallMiniAnchor extends StatelessWidget {
  const PinnedCallMiniAnchor({
    required this.radius,
    required this.color,
    required this.child,
    super.key,
  });

  final double radius;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final stack = context.findAncestorRenderObjectOfType<RenderStack>();
      final rect = box.localToGlobal(Offset.zero, ancestor: stack) & box.size;
      pinnedCallMiniShape.value = PinnedCallMini(
        rect: rect,
        radius: math.min(radius, rect.shortestSide / 2),
        color: color,
      );
    });
    // 隠している間も組み立てたままにして、映像と音声を途切れさせない。
    return ValueListenableBuilder<double>(
      valueListenable: pinnedCallMiniReveal,
      child: child,
      builder: (context, reveal, child) => IgnorePointer(
        ignoring: reveal < 1,
        child: Opacity(
          key: const ValueKey('pinned-call-mini'),
          opacity: reveal,
          child: child,
        ),
      ),
    );
  }
}
