import '../../theme/backdrop_base.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../widgets/background_particles.dart';
import '../../theme/slant/slant_theme.dart';

/// 横丁の読み込み中に出す、骨組みの表示（2026-11-29）。左上の見出し、右上のバー、検索欄、
/// ぺったんのカードの並びの形をしている。各ブロックは、文字が打たれるように、左から右へ
/// 1コマずつ伸びて現れる（type reveal）。読み込みが速い時にちらつかないよう、
/// 出して少し経ってから見え始める。
class YokochoSkeleton extends StatefulWidget {
  const YokochoSkeleton({this.particles = false, super.key});

  /// 覆いの背景に、アプリの粒子（Flutterの層）を描くか。読み込み中は、ページの中の粒子が
  /// まだ無いので、覆いが粒子の無い面にならないよう、覆いの側で描く（2026-12-06）。
  final bool particles;

  @override
  State<YokochoSkeleton> createState() => _YokochoSkeletonState();
}

class _YokochoSkeletonState extends State<YokochoSkeleton>
    with SingleTickerProviderStateMixin {
  static const _delay = Duration(milliseconds: 250);

  // 作るのはinitStateで。`late final`の遅延初期化だと、250ms前に消えた時、dispose()で初めて作られ、
  // 外れた要素の祖先を引いて落ちる（読み込みが速い時に起きる）。
  late final AnimationController _controller;
  Timer? _timer;
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _timer = Timer(_delay, () {
      if (!mounted) return;
      setState(() => _shown = true);
      _controller.repeat();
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
    final background = Theme.of(context).opaqueScaffoldBackground;
    // 覆いの背景と粒子は、最初から出す。棒だけ、少し経ってから出す（読み込みが速い時の
    // ちらつき対策）。
    if (!_shown) {
      return ColoredBox(
        color: background,
        child: widget.particles ? const BackgroundParticlesOverlay() : null,
      );
    }
    final color = Theme.of(context).colorScheme.onSurface;
    return ColoredBox(
      color: background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.particles) const BackgroundParticlesOverlay(),
          SafeArea(
            bottom: false,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                var index = 0;
                // 打たれる順番ごとに、始まりを少しずつ遅らせる。
                Widget bar(double width, double height, {double radius = 6}) {
                  final start = (index++ * 0.035) % 0.6;
                  final p = ((_controller.value - start) / 0.28).clamp(
                    0.0,
                    1.0,
                  );
                  return TypedSkeletonBlock(
                    width: width,
                    height: height,
                    radius: radius,
                    progress: p,
                    color: color,
                  );
                }

                // 寸法は、横丁のサイトの読み込み枠（HomePageの`daidai-yokocho/loading.tsx`と
                // `components/Skeleton.tsx`）を測って合わせた（2026-12-10）。ウェブページの中身は
                // アプリ側から描けず、本物からの自動生成には出来ない為、手描きのまま。
                // サイトの寸法が変わったら、ここも手で直す。
                return LayoutBuilder(
                  builder: (context, c) {
                    final w = c.maxWidth;
                    // サイトの`px-6`と、列数（sm:2・lg:3）、列の間`gap-6`。
                    const px = 24.0;
                    const gap = 24.0;
                    final cols = w >= 1024 ? 3 : (w >= 640 ? 2 : 1);
                    final inner = math.min(w, 1152.0) - px * 2;
                    final cardW = (inner - gap * (cols - 1)) / cols;
                    // 見出しの枠の高さ（md:min-h-56、lg:min-h-64）。
                    final titleBox = w >= 1024
                        ? 256.0
                        : (w >= 768 ? 224.0 : 68.0);

                    Widget card() => SizedBox(
                      width: cardW,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          bar(cardW, cardW * 3 / 4, radius: 0),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                bar(48, 14, radius: 7),
                                const SizedBox(height: 8),
                                bar((cardW - 48) * 0.75, 16, radius: 8),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                            child: Row(
                              children: [
                                bar(20, 20, radius: 10),
                                const SizedBox(width: 8),
                                bar(64, 12, radius: 6),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );

                    return SingleChildScrollView(
                      physics: const NeverScrollableScrollPhysics(),
                      child: Center(
                        child: SizedBox(
                          width: math.min(w, 1152.0),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: px),
                            child: Column(
                              children: [
                                SizedBox(
                                  height: titleBox,
                                  child: Center(child: bar(180, 36, radius: 8)),
                                ),
                                Center(
                                  child: bar(
                                    math.min(inner, 672.0),
                                    48,
                                    radius: 24,
                                  ),
                                ),
                                const SizedBox(height: 40),
                                for (var r = 0; r < 3; r++) ...[
                                  if (r > 0) const SizedBox(height: gap),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      for (var i = 0; i < cols; i++) ...[
                                        if (i > 0) const SizedBox(width: gap),
                                        card(),
                                      ],
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 左から右へ、1コマずつ伸びて現れる塗り。打っている最中は、末尾に細い線を出す。
class TypedSkeletonBlock extends StatelessWidget {
  const TypedSkeletonBlock({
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
            decoration: appBoxDecoration(
              context,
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
