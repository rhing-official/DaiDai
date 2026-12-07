import 'dart:async';

import 'package:flutter/material.dart';

/// ホーム画面の形をした読み込み中のスケルトン（2026-11-12）。アカウントの追加・切り替えの
/// 直後に、住人データを読み込む間、読み込みが進んでいることが分かるように出す。
/// 色は文字色の薄い塗りで、UIスタイル・ライト/ダークに依らず使える。ゆっくり明滅する。
class HomeSkeleton extends StatefulWidget {
  const HomeSkeleton({super.key, this.delay = Duration.zero});

  /// 出すまでの待ち時間（2026-12-01）。一瞬で終わる読み込みでは、ちらつかないよう、この間は
  /// 背景だけを出す。ログイン中の読み込みでは、語らいの一覧の形のこれを、スピナーの代わりに出す。
  final Duration delay;

  @override
  State<HomeSkeleton> createState() => _HomeSkeletonState();
}

class _HomeSkeletonState extends State<HomeSkeleton>
    with SingleTickerProviderStateMixin {
  // 待ち時間の内に閉じる時も有るので、`initState`で作る。使う時に初めて作ると、
  // `dispose`の中で作ることになり、例外が出る。
  late final AnimationController _controller;
  Timer? _timer;
  late bool _visible = widget.delay == Duration.zero;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    if (!_visible) {
      _timer = Timer(widget.delay, () {
        if (mounted) setState(() => _visible = true);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const Scaffold(body: SizedBox.expand());
    final base = Theme.of(context).colorScheme.onSurface;
    return Scaffold(
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final color = base.withValues(
              alpha: 0.06 + 0.07 * _controller.value,
            );
            Widget block(double w, double h, {double radius = 8}) => Container(
              width: w,
              height: h,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(radius),
              ),
            );
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  block(120, 22),
                  const SizedBox(height: 20),
                  Expanded(
                    child: ListView.separated(
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 8,
                      separatorBuilder: (_, _) => const SizedBox(height: 18),
                      itemBuilder: (_, i) => Row(
                        children: [
                          block(48, 48, radius: 24),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                block(110 + (i % 3) * 30, 14),
                                const SizedBox(height: 8),
                                block(200 + (i % 2) * 40, 12),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 3; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        block(72, 40, radius: 20),
                      ],
                    ],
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
