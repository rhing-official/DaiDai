import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_ui_style.dart';
import '../providers/accent_color_provider.dart';
import '../providers/app_ui_style_provider.dart';
import '../theme/chalk/chalk_theme.dart';
import '../theme/gekiga/gekiga_colors.dart';

/// ペインの上部（ヘッダー行の下）に引く横線を、UIスタイルに合わせて描く（2026-12-02、談論から）。
/// 以前は、全スタイル共通の素の`Divider`だった。
///
/// - フラット・紙肌: 細い1本線（テーマの区切り線の色）
/// - ガラス: アクセントカラーの細い光彩線（ガラスの上部バーの下端と同じ）
/// - 劇画: 黒い太線の中に白い細線（黒の外枠・白の内枠の箱と同じ組み）
/// - 版画: 線なし
/// - チョーク: 少し揺れた、手描きの線
class StyledPaneRule extends ConsumerWidget {
  const StyledPaneRule({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uiStyle = ref.watch(appUiStyleProvider);
    final scheme = Theme.of(context).colorScheme;
    switch (uiStyle) {
      case AppUiStyle.gekiga:
        return SizedBox(
          height: 5,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const ColoredBox(
                color: Colors.black,
                child: SizedBox(height: 5, width: double.infinity),
              ),
              ColoredBox(
                color: GekigaColors.onPanel,
                child: const SizedBox(height: 1.2, width: double.infinity),
              ),
            ],
          ),
        );
      case AppUiStyle.glass:
        return SizedBox(
          height: 1,
          child: ColoredBox(
            color: ref.watch(accentColorProvider),
            child: const SizedBox(width: double.infinity),
          ),
        );
      case AppUiStyle.block:
        // 版画は、線を引かない（メッセージ画面の上部の線も無くした、ユーザー指示、2026-12-02）。
        return const SizedBox.shrink();
      case AppUiStyle.chalk:
        final ink =
            Theme.of(context).extension<ChalkThemeMarker>()?.ink ??
            scheme.onSurface;
        return SizedBox(
          height: 6,
          width: double.infinity,
          child: CustomPaint(painter: _ChalkRulePainter(ink)),
        );
      case AppUiStyle.flat:
      case AppUiStyle.slant:
      case AppUiStyle.kinari:
        return const Divider(height: 1);
    }
  }
}

/// 少し揺れた、手描きのチョークの線。揺れ方は固定（再描画で変わらない）。
class _ChalkRulePainter extends CustomPainter {
  const _ChalkRulePainter(this.ink);

  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    final y = size.height / 2;
    const step = 14.0;
    path.moveTo(0, y);
    for (var x = step; x <= size.width + step; x += step) {
      final wobble = math.sin(x * 0.05) * 0.9 + math.sin(x * 0.19) * 0.5;
      path.lineTo(x, y + wobble);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = ink.withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(_ChalkRulePainter old) => old.ink != ink;
}
