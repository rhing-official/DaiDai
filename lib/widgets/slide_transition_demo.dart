import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/gekiga_background_color_provider.dart';
import '../theme/gekiga/gekiga_colors.dart';
import '../theme/gekiga/gekiga_theme.dart';

import '../models/slide_transition_style.dart';
import '../theme/motion.dart';
import 'sweep_reveal.dart';
import 'selection_motion_demo.dart';

/// 画面遷移の実演（2026-12-10）。設定の「画面遷移」の各選択肢の横に置き、その種類で、
/// 画面が入ってきて、止まって、出ていく様子を繰り返す。
///
/// 見た目は再現せず、実物の遷移の組み立て（[buildSlideInFromRightTransition]）に、
/// 種類を固定して渡す。設定の値には従わない。動画ではないので、録画や素材は要らない。
class SlideTransitionDemo extends StatefulWidget {
  const SlideTransitionDemo({super.key, required this.style});

  final SlideTransitionStyle style;

  /// 繰り返しの再生。常に動き続けるので、`pumpAndSettle`で終わりを待つテストは、偽にする。
  @visibleForTesting
  static bool autoplay = true;

  /// 実演の幅と高さ。幅は、選択の動きの実演と揃える。
  static const double width = SelectionMotionDemo.width;
  static const double height = 64;

  /// 入ってから出るまでの、止まっている長さ。
  static const Duration hold = Duration(milliseconds: 900);

  @override
  State<SlideTransitionDemo> createState() => _SlideTransitionDemoState();
}

class _SlideTransitionDemoState extends State<SlideTransitionDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _disposed = false;

  Duration get _duration => widget.style.usesSweep
      ? sweepSlideDuration
      : widget.style.usesDraw
      ? drawSlideDuration
      : popSlideDuration * 1.6; // 実物より少しゆっくり。短いと、動きが分からない。

  @override
  void initState() {
    super.initState();
    // アニメーションの設定にも、端末の「動きを減らす」にも関わらず動く。
    _controller = AnimationController(
      vsync: this,
      duration: _duration,
      reverseDuration: _duration,
      animationBehavior: AnimationBehavior.preserve,
    );
    if (SlideTransitionDemo.autoplay) _loop();
  }

  @override
  void didUpdateWidget(SlideTransitionDemo oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller
      ..duration = _duration
      ..reverseDuration = _duration;
  }

  Future<void> _loop() async {
    while (!_disposed) {
      await _controller.forward().orCancel.catchError((_) {});
      if (_disposed) return;
      await Future<void>.delayed(SlideTransitionDemo.hold);
      if (_disposed) return;
      await _controller.reverse().orCancel.catchError((_) {});
      if (_disposed) return;
      await Future<void>.delayed(SlideTransitionDemo.hold ~/ 2);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          // `widthFactor: 1`で、実演の幅に縮める。付けないと、親が決めた幅いっぱいに広がり、
          // 劇画の箱（接合リスト）が横いっぱいになった（2026-12-12、ユーザー指摘）。
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            child: SizedBox(
              width: SlideTransitionDemo.width,
              height: SlideTransitionDemo.height,
              child: ClipRect(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _MockScreen(
                      color: scheme.surfaceContainerHighest,
                      line: scheme.outline,
                    ),
                    // 吸い込みの`AnimatedSampler`は、有効かどうかで、描画の層の境が切り替わる。
                    // 止まった状態と動いている状態で、層を作り直し、古い層の使い回しを避ける。
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) => KeyedSubtree(
                        key: ValueKey(_controller.isAnimating),
                        child: buildSlideInFromRightTransition(
                          _controller,
                          // 劇画は、アクセントを持たず、種から導いた青緑になってしまう。実際の画面と同じく、
                          // 設定の背景色で塗り、線は白にする（2026-12-12、ユーザー指示）。
                          isGekigaTheme(context)
                              ? Consumer(
                                  builder: (context, ref, _) => _MockScreen(
                                    color: ref.watch(
                                      gekigaBackgroundColorProvider,
                                    ),
                                    line: GekigaColors.onPanel,
                                    frame: scheme.outline,
                                  ),
                                )
                              : _MockScreen(
                                  color: scheme.primaryContainer,
                                  line: scheme.onPrimaryContainer,
                                  frame: scheme.outline,
                                ),
                          style: widget.style,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 画面に見立てた、色面と2本の線。
class _MockScreen extends StatelessWidget {
  const _MockScreen({required this.color, required this.line, this.frame});

  final Color color;
  final Color line;
  final Color? frame;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        border: frame == null ? null : Border.all(color: frame!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(width: 56, height: 6, color: line),
            const SizedBox(height: 8),
            Container(width: 92, height: 6, color: line.withValues(alpha: 0.6)),
          ],
        ),
      ),
    );
  }
}
