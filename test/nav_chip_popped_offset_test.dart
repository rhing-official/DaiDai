import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/theme/app_theme.dart';
import 'package:daidai/widgets/nav_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 再発防止（2026-12-12）。なぞり中（`popped`）のメニューチップが帯から浮くのは、
/// 液体・描き・滑り・囲み・無し以外の動きだけだった。衝撃・揺らぎでだけ浮いていた。
/// 今は、どの選択の動きでも浮かない（`AnimatedSlide`の位置が0のまま）。
void main() {
  const accent = Color(0xFF3D2EE0);
  for (final motion in SelectionMotion.values) {
    for (final vertical in [false, true]) {
      testWidgets('${motion.name}・vertical=$vertical: poppedでも浮かない', (
        tester,
      ) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
              initialAccentColorProvider.overrideWithValue(accent),
              initialSelectionMotionProvider.overrideWithValue(motion),
            ],
            child: MaterialApp(
              theme: AppTheme.light(accent, onAccentColor: Colors.white),
              home: Scaffold(
                body: Center(
                  child: NavChip(
                    icon: Icons.search,
                    iconSize: 24,
                    label: '検索',
                    selected: false,
                    popped: true,
                    liquid: true,
                    vertical: vertical,
                    onTap: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        final slide = tester.widget<AnimatedSlide>(find.byType(AnimatedSlide));
        expect(slide.offset, Offset.zero);
      });
    }
  }
}
