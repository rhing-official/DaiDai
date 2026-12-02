import '../../theme/backdrop_base.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/motion.dart';

/// 横丁の読み込み中に出す、骨組みの表示（2026-11-29）。左上の見出し、右上のバー、検索欄、
/// ぺったんのカードの並びの形をしている。各ブロックは、文字が打たれるように、左から右へ
/// 1コマずつ伸びて現れる（type reveal）。読み込みが速い時にちらつかないよう、
/// 出して少し経ってから見え始める。
class YokochoSkeleton extends StatefulWidget {
  const YokochoSkeleton({super.key});

  @override
  State<YokochoSkeleton> createState() => _YokochoSkeletonState();
}

class _YokochoSkeletonState extends State<YokochoSkeleton>
    with SingleTickerProviderStateMixin {
  static const _delay = Duration(milliseconds: 250);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  Timer? _timer;
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_delay, () {
      if (!mounted) return;
      setState(() => _shown = true);
      if (!reduceMotion(context)) _controller.repeat();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_shown) return const SizedBox.shrink();
    final color = Theme.of(context).colorScheme.onSurface;
    final still = reduceMotion(context);
    return ColoredBox(
      color: Theme.of(context).opaqueScaffoldBackground,
      child: SafeArea(
        bottom: false,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            var index = 0;
            // 打たれる順番ごとに、始まりを少しずつ遅らせる。
            Widget bar(double width, double height, {double radius = 6}) {
              final start = (index++ * 0.035) % 0.6;
              final p = still
                  ? 1.0
                  : ((_controller.value - start) / 0.28).clamp(0.0, 1.0);
              return _TypedBlock(
                width: width,
                height: height,
                radius: radius,
                progress: p,
                color: color,
              );
            }

            Widget card() => Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: 1,
                    child: LayoutBuilder(
                      builder: (context, c) =>
                          bar(c.maxWidth, c.maxWidth, radius: 12),
                    ),
                  ),
                  const SizedBox(height: 10),
                  bar(110, 14),
                  const SizedBox(height: 6),
                  bar(70, 12),
                ],
              ),
            );

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [bar(120, 24), bar(150, 48, radius: 24)],
                  ),
                  const SizedBox(height: 20),
                  LayoutBuilder(
                    builder: (context, c) =>
                        bar(c.maxWidth - 4, 44, radius: 22),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [card(), const SizedBox(width: 12), card()],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [card(), const SizedBox(width: 12), card()],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 左から右へ、1コマずつ伸びて現れる塗り。打っている最中は、末尾に細い線を出す。
class _TypedBlock extends StatelessWidget {
  const _TypedBlock({
    required this.width,
    required this.height,
    required this.radius,
    required this.progress,
    required this.color,
  });

  final double width;
  final double height;
  final double radius;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // 幅に応じたコマ数で区切って、滑らかにではなく、1文字ずつ増えるように見せる。
    final steps = math.max(6, (width / 9).round());
    final shown = (progress * steps).floor() / steps;
    final w = width * (progress >= 1 ? 1 : shown);
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          Container(
            width: w,
            height: height,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(radius),
            ),
          ),
          if (progress > 0 && progress < 1)
            Positioned(
              left: math.min(w, width - 2),
              top: 2,
              bottom: 2,
              width: 2,
              child: ColoredBox(color: color.withValues(alpha: 0.35)),
            ),
        ],
      ),
    );
  }
}
