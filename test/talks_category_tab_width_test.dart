import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daidai/features/chat/talks_tab.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/liquid_tile_group.dart';

void main() {
  for (final style in [
    AppUiStyle.flat,
    AppUiStyle.chalk,
    AppUiStyle.block,
    AppUiStyle.slant,
  ]) {
    testWidgets('囲みの一対・広場のタブは、同じ幅（$style）', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialAppUiStyleProvider.overrideWithValue(style),
            initialSelectionMotionProvider.overrideWithValue(
              SelectionMotion.ring,
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Row(
                children: [
                  Expanded(
                    child: LiquidTileGroup(
                      itemCount: 2,
                      selectedIndex: 0,
                      child: IntrinsicWidth(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Expanded(
                              child: CategoryTab(
                                liquidIndex: 0,
                                tutorialTargetId: 'a',
                                label: '一対',
                                count: 8,
                                selected: true,
                                onTap: () {},
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: CategoryTab(
                                liquidIndex: 1,
                                tutorialTargetId: 'b',
                                label: '広場',
                                count: 4,
                                selected: true,
                                onTap: () {},
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final tabs = find.byType(CategoryTab);
      final a = tester.getSize(tabs.at(0)).width;
      final b = tester.getSize(tabs.at(1)).width;
      expect(a, b);
    });
  }

  // アイコン+寄合一覧の一対・広場のトグルと同じ組み立て（`talks_tab.dart`の`tabs`）。囲みの
  // 大きなブロックは、列いっぱいでなく、2つの箱の幅に合わせる。
  for (final style in [
    AppUiStyle.flat,
    AppUiStyle.chalk,
    AppUiStyle.block,
    AppUiStyle.slant,
  ]) {
    testWidgets('囲みの大きなブロックは、トグルの幅に合わせる（$style）', (tester) async {
      const columnWidth = 112.0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialAppUiStyleProvider.overrideWithValue(style),
            initialSelectionMotionProvider.overrideWithValue(
              SelectionMotion.ring,
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: columnWidth,
                  child: Center(
                    heightFactor: 1,
                    child: LiquidTileGroup(
                      key: const ValueKey('group'),
                      itemCount: 2,
                      selectedIndex: 0,
                      child: Center(
                        heightFactor: 1,
                        widthFactor: 1,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LiquidTile(
                              index: 0,
                              builder: (_, _) =>
                                  const SizedBox(width: 60, height: 32),
                            ),
                            LiquidTile(
                              index: 1,
                              builder: (_, _) =>
                                  const SizedBox(width: 60, height: 32),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final block = tester.getSize(find.byKey(const ValueKey('group'))).width;
      expect(block, lessThan(columnWidth));
      // 箱の幅（60）に、ブロックの内側の余白の両側分が付くだけ。
      expect(block, lessThan(60 + 40));
    });
  }
}
