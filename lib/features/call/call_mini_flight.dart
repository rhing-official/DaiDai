import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/call_display_provider.dart';
import '../../theme/motion.dart';
import 'active_call_session.dart';
import 'pinned_call_mini.dart';
import 'pinned_call_position.dart';
import '../../theme/slant/slant_theme.dart';

/// 通話画面とミニ表示を行き来する時の、開く・閉じる長さ（カード編集と同じ）。
const kCallFlightDuration = Duration(milliseconds: 450);
const kCallFlightReverseDuration = Duration(milliseconds: 350);

/// 通話画面が、ミニ表示との間を「枠が飛んでいく」動き。PC・Webの`CallOverlay`と、
/// モバイルの通話画面のルート（[CallPageFlight]）で共通（2026-12-08）。
///
/// 中身は、広がりきる頃（0.6〜1）に現れ、縮み始めに先に消える。閉じる時は、枠が先に
/// ミニ表示へ着き、その場で本物と入れ替わる（[kCallMiniHandoff]）。
class CallMiniFlightFrame extends StatelessWidget {
  const CallMiniFlightFrame({
    required this.value,
    required this.closing,
    required this.mini,
    required this.full,
    required this.fullRadius,
    required this.child,
    this.keepChild = false,
    this.backdrop = true,
    this.onBackdropTap,
    super.key,
  });

  /// 0がミニ表示、1が通話画面。曲線は掛かっていない。
  final double value;
  final bool closing;
  final PinnedCallMini mini;
  final Rect full;
  final double fullRadius;
  final Widget child;

  /// 中身が見えない間も組み立てたままにするか。
  final bool keepChild;

  /// 周りをぼかして暗くするか。
  final bool backdrop;
  final VoidCallback? onBackdropTap;

  @override
  Widget build(BuildContext context) {
    final t = popSlideCurve.transform(closing ? callMiniTravel(value) : value);
    final frame = closing ? 1 - callMiniRevealAt(value) : 1.0;
    final content = ((t - 0.6) / 0.4).clamp(0.0, 1.0);
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: onBackdropTap == null
              ? HitTestBehavior.deferToChild
              : HitTestBehavior.opaque,
          onTap: onBackdropTap,
          child: !backdrop || t <= 0
              ? const SizedBox.expand()
              : BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18 * t, sigmaY: 18 * t),
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.45 * t),
                  ),
                ),
        ),
        Positioned.fromRect(
          rect: Rect.lerp(mini.rect, full, t)!,
          child: Opacity(
            key: const ValueKey('call-overlay-frame'),
            opacity: frame,
            child: appClipRRect(
              context,
              borderRadius: BorderRadius.circular(
                mini.radius + (fullRadius - mini.radius) * t,
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ColoredBox(
                      color: Color.lerp(
                        mini.color,
                        Colors.grey.shade900,
                        t,
                      )!.withValues(alpha: 1 - content),
                    ),
                  ),
                  if (keepChild || content > 0)
                    Positioned(
                      left: 0,
                      top: 0,
                      width: full.width,
                      height: full.height,
                      child: Opacity(opacity: content, child: child),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// モバイルの通話画面のルート（`/call`・`/group-call`）。通常の画面遷移（下へのずれ）は
/// 使わず、PC・Webと同じ動きでミニ表示と行き来する。設定の「アニメーション」に従う。
CustomTransitionPage<void> callPage({
  required LocalKey key,
  required Widget child,
}) => CustomTransitionPage<void>(
  key: key,
  transitionDuration: kCallFlightDuration,
  reverseTransitionDuration: kCallFlightReverseDuration,
  transitionsBuilder: (context, animation, secondaryAnimation, child) =>
      CallPageFlight(animation: animation, child: child),
  child: child,
);

class CallPageFlight extends ConsumerStatefulWidget {
  const CallPageFlight({
    required this.animation,
    required this.child,
    super.key,
  });

  final Animation<double> animation;
  final Widget child;

  @override
  ConsumerState<CallPageFlight> createState() => _CallPageFlightState();
}

class _CallPageFlightState extends ConsumerState<CallPageFlight> {
  @override
  void initState() {
    super.initState();
    widget.animation.addListener(_updateReveal);
    widget.animation.addStatusListener(_onStatus);
  }

  @override
  void dispose() {
    widget.animation.removeListener(_updateReveal);
    widget.animation.removeStatusListener(_onStatus);
    // 隠したまま残さない。破棄は画面の組み立て中なので、後で戻す。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      pinnedCallMiniReveal.value = 1;
    });
    super.dispose();
  }

  bool get _toMini => ref.read(activeCallSessionProvider)?.minimized ?? false;

  /// 縮んでいる間は、本物のミニ表示を、枠が着くまで隠す。
  void _updateReveal() {
    if (widget.animation.status != AnimationStatus.reverse || !_toMini) return;
    pinnedCallMiniReveal.value = callMiniRevealAt(widget.animation.value);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) {
      pinnedCallMiniReveal.value = 1;
    } else {
      _updateReveal();
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(activeCallSessionProvider);
    final miniStyle = ref.watch(callMiniStyleProvider);
    final offset = ref.watch(pinnedCallOffsetProvider);
    final topInset = MediaQuery.paddingOf(context).top;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return AnimatedBuilder(
          animation: widget.animation,
          child: widget.child,
          builder: (context, child) {
            final status = widget.animation.status;
            final closing = status == AnimationStatus.reverse;
            // 通話が終わって閉じる時は、動かさずに消す（PC・Webと同じ）。
            final ended = closing && !(session?.minimized ?? false);
            return Opacity(
              opacity: ended ? 0 : 1,
              child: CallMiniFlightFrame(
                value: widget.animation.value,
                closing: closing,
                mini: pinnedCallMiniTarget(
                  style: miniStyle,
                  offset: offset,
                  screen: size,
                  topInset: topInset,
                ),
                full: Offset.zero & size,
                fullRadius: 0,
                keepChild: true,
                backdrop: status != AnimationStatus.completed,
                child: child!,
              ),
            );
          },
        );
      },
    );
  }
}
