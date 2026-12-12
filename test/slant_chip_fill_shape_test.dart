import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/nav_chip.dart';

/// 再発防止（2026-12-12）。斜陽のメニューチップの塗りは、液体・描き・滑り・囲みでも、
/// 平行四辺形の枠に収まる。丸いアクセントカラーが、枠の左上と右下の三角へはみ出さない。
void main() {
  const accent = Color(0xFF00C8C8);

  bool isAccent(ByteData d, int width, int x, int y) {
    final i = (y * width + x) * 4;
    return d.getUint8(i) < 60 &&
        d.getUint8(i + 1) > 150 &&
        d.getUint8(i + 2) > 150;
  }

  for (final motion in [
    SelectionMotion.liquid,
    SelectionMotion.draw,
    SelectionMotion.slide,
    SelectionMotion.ring,
  ]) {
    testWidgets('斜陽 ${motion.name}: 塗りが平行四辺形からはみ出さない', (tester) async {
      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialAppUiStyleProvider.overrideWithValue(AppUiStyle.slant),
            initialAccentColorProvider.overrideWithValue(accent),
            initialSelectionMotionProvider.overrideWithValue(motion),
          ],
          child: MaterialApp(
            theme: ThemeData(
              colorScheme: const ColorScheme.light(
                primary: accent,
                onPrimary: Colors.white,
                surface: Colors.white,
              ),
            ),
            home: RepaintBoundary(
              key: key,
              child: Scaffold(
                body: ChipNavShell(
                  icons: const [Icons.chat, Icons.person, Icons.settings],
                  iconSizes: const [28, 28, 28],
                  labels: const ['a', 'b', 'c'],
                  selectedIndex: 2,
                  onSelected: (_) {},
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      );
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 30));
      }
      final rect = tester.getRect(find.byType(NavChip).at(2));
      late bool center;
      late bool topLeft;
      late bool bottomRight;
      late bool edgeKept;
      await tester.runAsync(() async {
        final b =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final img = await b.toImage(pixelRatio: 1);
        final d = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        // 丸の内側で、平行四辺形の外にある点を取る（左上と右下の三角の中）。囲みの丸は、
        // チップより小さい（余白5px、辺46px）。
        final ring = motion == SelectionMotion.ring;
        final s = rect.width;
        final tl = ring ? Offset(5 + 6, 5 + 12) : Offset(s * 0.16, s * 0.16);
        final br = ring
            ? Offset(5 + 40, 5 + 34)
            : Offset(s - s * 0.16, s - s * 0.16);
        center = isAccent(
          d,
          img.width,
          rect.center.dx.toInt(),
          rect.center.dy.toInt() + 8,
        );
        topLeft = isAccent(
          d,
          img.width,
          (rect.left + tl.dx).toInt(),
          (rect.top + tl.dy).toInt(),
        );
        bottomRight = isAccent(
          d,
          img.width,
          (rect.left + br.dx).toInt(),
          (rect.top + br.dy).toInt(),
        );
        // 縁: 中段の左の辺の付近に、白い縁の画素が残る（塗りが縁を潰さない）。
        edgeKept = false;
        final y = rect.center.dy.toInt();
        // 縁は、辺の位置（上下の中段は、左端から5px付近）。アクセントは赤が0、白い縁は赤が高い。
        for (var x = rect.left.toInt() + 5; x < rect.left.toInt() + 8; x++) {
          final i = (y * img.width + x) * 4;
          if (d.getUint8(i) > 120) edgeKept = true;
        }
      });
      if (motion != SelectionMotion.ring) {
        expect(edgeKept, isTrue, reason: '選択中のチップの縁が、塗りで潰れた');
      }
      expect(center, isTrue, reason: '平行四辺形の中は塗られる');
      expect(topLeft, isFalse, reason: '左上の三角へ、塗りがはみ出した');
      expect(bottomRight, isFalse, reason: '右下の三角へ、塗りがはみ出した');
    });
  }
}
