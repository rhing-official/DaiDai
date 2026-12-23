import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/theme/app_theme.dart';
import 'package:daidai/theme/backdrop_base.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

/// 背景の粒子が有る縦画面の設定で、右スワイプの戻るを途中でやめても、スクロール位置と
/// 中の部品の状態が変わらない（2026-12-23）。
void main() {
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    while (tester.takeException() != null) {}
  }

  for (final category in ['使い心地', 'アカウント']) {
    testWidgets('設定>$category: 右スワイプを途中でやめても、位置が変わらない', (tester) async {
      final base = AppTheme.light(const Color(0xFFF08300));
      await pumpSettingsTab(
        tester,
        uiStyle: AppUiStyle.flat,
        size: const Size(400, 600),
        theme: base.copyWith(
          scaffoldBackgroundColor: base.scaffoldBackgroundColor.withValues(
            alpha: 0,
          ),
          extensions: [BackdropBase(base.scaffoldBackgroundColor)],
        ),
      );
      while (tester.takeException() != null) {}
      await tester.tap(find.text(category).first);
      await settle(tester);

      final list = find
          .byWidgetPredicate(
            (w) => w is ListView && w.key is PageStorageKey<String>,
          )
          .first;
      ScrollableState scrollable() => tester.state<ScrollableState>(
        find.descendant(of: list, matching: find.byType(Scrollable)).first,
      );
      final state = scrollable();
      final target = state.position.maxScrollExtent.clamp(0.0, 300.0);
      expect(target, greaterThan(0));
      await tester.drag(list, Offset(0, -target - 20));
      await settle(tester);
      final before = scrollable().position.pixels;
      expect(before, greaterThan(0));

      final gesture = await tester.startGesture(const Offset(100, 300));
      for (var i = 0; i < 4; i++) {
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(scrollable().position.pixels, before, reason: '引いている間');
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.up();
      await settle(tester);

      expect(scrollable().position.pixels, before, reason: '戻り切らずに残った後');
      expect(identical(scrollable(), state), isTrue, reason: 'ページを作り直さない');
    });
  }
}
