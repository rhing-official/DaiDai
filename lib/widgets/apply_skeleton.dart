import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../features/yokocho/yokocho_skeleton.dart' show TypedSkeletonBlock;
import 'home_skeleton.dart';

/// 設定を書き換える間、画面全体を覆うスケルトン（2026-12-10）。好みの質問の結果と、UIパックの
/// 切り替えで使う。UIスタイルの切り替えで下地が透けて白く光らないよう、不透明な面で覆い、
/// その上に、語らい一覧の形の骨組みを描く。各ブロックは、文字が打たれるように、左から右へ
/// 1コマずつ伸びて現れる（type reveal、横丁の骨組みと同じ方式）。
class ApplySkeleton extends StatefulWidget {
  const ApplySkeleton({
    required this.background,
    this.semanticsLabel,
    super.key,
  });

  /// 覆いの色。呼び出し側のテーマの画面の色。
  final Color background;

  /// 読み上げ用の文言（「設定しています」）。画面には出さない。
  final String? semanticsLabel;

  @override
  State<ApplySkeleton> createState() => _ApplySkeletonState();
}

class _ApplySkeletonState extends State<ApplySkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return Semantics(
      label: widget.semanticsLabel,
      container: true,
      child: ColoredBox(
        color: widget.background,
        // 本物の語らい一覧のホームを描き、文字・画像を棒に変える。拾えるまでの間は、
        // 汎用の骨組みを出す。
        child: HomeShapedSkeleton(fallback: _generic(color)),
      ),
    );
  }

  Widget _generic(Color color) {
    return ColoredBox(
      color: widget.background,
      child: Semantics(
        child: SafeArea(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              var index = 0;
              // 打たれる順番ごとに、始まりを少しずつ遅らせる。
              Widget bar(double width, double height, {double radius = 6}) {
                final start = (index++ * 0.04) % 0.6;
                final p = ((_controller.value - start) / 0.3).clamp(0.0, 1.0);
                return TypedSkeletonBlock(
                  width: width,
                  height: height,
                  radius: radius,
                  progress: p,
                  color: color,
                );
              }

              return LayoutBuilder(
                builder: (context, c) {
                  final contentWidth = math.min(c.maxWidth, 560.0);
                  Widget row() => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        bar(44, 44, radius: 22),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            bar(math.min(150, contentWidth * 0.4), 14),
                            const SizedBox(height: 8),
                            bar(math.min(220, contentWidth * 0.6), 12),
                          ],
                        ),
                      ],
                    ),
                  );
                  return Center(
                    child: SizedBox(
                      width: contentWidth,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            bar(140, 24),
                            const SizedBox(height: 16),
                            bar(contentWidth - 32, 44, radius: 22),
                            const SizedBox(height: 12),
                            for (var i = 0; i < 5; i++) row(),
                            const Spacer(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var i = 0; i < 4; i++) ...[
                                  if (i > 0) const SizedBox(width: 14),
                                  bar(48, 48, radius: 24),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
