import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/theme/app_theme.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/selection_motion_demo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() => SelectionMotionDemo.autoplay = true);
  tearDownAll(() => SelectionMotionDemo.autoplay = true);
  _glyphTests();
  for (final style in AppUiStyle.values) {
    for (final motion in SelectionMotion.values) {
      testWidgets('選択の動きの実演は、設定の値に関わらず、順に選択が移る（$style・${motion.name}）', (
        tester,
      ) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              initialAppUiStyleProvider.overrideWithValue(style),
              initialGekigaBackgroundColorProvider.overrideWithValue(
                const Color(0xFFC1272D),
              ),
              initialAccentColorProvider.overrideWithValue(
                const Color(0xFF3D2EE0),
              ),
              // 設定は、実演と違う動きにしておく。
              initialSelectionMotionProvider.overrideWithValue(
                motion == SelectionMotion.none
                    ? SelectionMotion.liquid
                    : SelectionMotion.none,
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: Center(child: SelectionMotionDemo(motion: motion)),
              ),
            ),
          ),
        );
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 800));
        }
        expect(tester.takeException(), isNull);
        expect(find.byType(SelectionMotionDemo), findsOneWidget);
        expect(
          tester.getSize(find.byType(SelectionMotionDemo)),
          const Size(SelectionMotionDemo.width, SelectionMotionDemo.height),
        );
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}

/// 選択中のチップのアイコンの色（描いた画素から、丸の塗りと最も違う色）を読む。
Future<int> _selectedGlyph(
  WidgetTester tester,
  AppUiStyle style,
  SelectionMotion motion,
) async {
  // 動き続けると、描いた画素の読み取りが定まらない。
  SelectionMotionDemo.autoplay = false;
  final key = GlobalKey();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialAppUiStyleProvider.overrideWithValue(style),
        initialAccentColorProvider.overrideWithValue(const Color(0xFF3D2EE0)),
        initialGekigaBackgroundColorProvider.overrideWithValue(
          const Color(0xFFC1272D),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(
          const Color(0xFF3D2EE0),
          onAccentColor: Colors.white,
        ),
        home: Scaffold(
          body: Center(
            child: RepaintBoundary(
              key: key,
              child: SelectionMotionDemo(motion: motion),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 100));
  late int glyph;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final data = (await image.toByteData())!;
    int px(int x, int y) {
      final i = (y * image.width + x) * 4;
      return (data.getUint8(i) << 16) |
          (data.getUint8(i + 1) << 8) |
          data.getUint8(i + 2);
    }

    int dist(int a, int b) =>
        ((a >> 16) - (b >> 16)).abs() +
        (((a >> 8) & 255) - ((b >> 8) & 255)).abs() +
        ((a & 255) - (b & 255)).abs();
    final cy = image.height ~/ 2;
    // 選択中は左端のチップ。囲みの帯だけ、チップの周りに6の余白が入る。
    final cx = (motion == SelectionMotion.ring ? 18 : 12) + 28;
    final fill = motion == SelectionMotion.ring
        ? px(cx, cy - 17)
        : px(cx - 24, cy);
    var best = -1;
    glyph = fill;
    for (var y = cy - 9; y <= cy + 9; y++) {
      for (var x = cx - 9; x <= cx + 9; x++) {
        final c = px(x, y);
        if (dist(c, fill) > best) {
          best = dist(c, fill);
          glyph = c;
        }
      }
    }
  });
  await tester.pumpWidget(const SizedBox());
  return glyph;
}

void _glyphTests() {
  for (final style in [AppUiStyle.flat, AppUiStyle.block, AppUiStyle.kinari]) {
    testWidgets('囲みの選択中のアイコンの色は、他の動きと同じ（$style）', (tester) async {
      final liquid = await _selectedGlyph(
        tester,
        style,
        SelectionMotion.liquid,
      );
      final ring = await _selectedGlyph(tester, style, SelectionMotion.ring);
      expect(ring, liquid);
    });
  }
}
