import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/widgets/slide_transition_demo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

// 設定>使い心地の画面遷移に、「メニューチップの切り替えにも使う」のトグルが出る（2026-12-12）。
void main() {
  setUpAll(() => SlideTransitionDemo.autoplay = false);

  for (final style in [AppUiStyle.flat, AppUiStyle.gekiga]) {
    testWidgets('画面遷移の下にトグルが有る（${style.name}）', (tester) async {
      await loadJapaneseFont();
      await pumpSettingsTab(
        tester,
        uiStyle: style,
        theme: themeForStyle(style, const Color(0xFF3D2EE0)),
        size: const Size(1400, 4200),
      );
      while (tester.takeException() != null) {}
      await tester.tap(find.text('使い心地').first);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      while (tester.takeException() != null) {}
      expect(find.text('メニューチップの切り替えにも使う'), findsOneWidget);
    });
  }
}
