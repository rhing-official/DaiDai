import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/nav_chip.dart';
import 'package:daidai/widgets/screen_edge_inset.dart';

/// 外周の余白（[ScreenEdgeInset]）の内側に置いても、広い画面の縦のチップ列は画面の左端
/// から[kNavChipMargin]に置かれ、内容はチップ列の右端から[kNavChipMargin]空く（2026-12-13、ユーザー指示）。
void main() {
  for (final style in [AppUiStyle.flat, AppUiStyle.slant, AppUiStyle.chalk]) {
    testWidgets('広い画面: チップ列が左端に付く ${style.name}', (tester) async {
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialAppUiStyleProvider.overrideWithValue(style),
            initialAccentColorProvider.overrideWithValue(Colors.teal),
            initialSelectionMotionProvider.overrideWithValue(
              SelectionMotion.liquid,
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ScreenEdgeInset(
                child: ChipNavShell(
                  icons: const [Icons.chat, Icons.person],
                  iconSizes: const [28, 28],
                  labels: const ['a', 'b'],
                  selectedIndex: 0,
                  onSelected: (_) {},
                  child: const SizedBox.expand(key: Key('content')),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      final chip = tester.getRect(find.byType(NavChip).first);
      expect(chip.left, kNavChipMargin);
      final content = tester.getRect(find.byKey(const Key('content')));
      expect(content.left, kNavChipRailInset);
      expect(content.right, 1000 - kScreenEdgeInset);
    });
  }
}
