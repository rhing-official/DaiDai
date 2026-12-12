import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/widgets/vertical_edge_fade.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

/// 再発防止（2026-12-12、ユーザー報告）。設定>通知・運営は、先頭が項目の箱で、見出しが無い。
/// 上の余白が0だと、先頭の項目が、上端の滲み（`VerticalEdgeFade`）に掛かって滲んで見える。
/// 先頭の項目の上に、見出しと同じ16px以上の余白を取る。
void main() {
  for (final entry in {
    '通知': 'settings-notifications',
    '運営': 'settings-support',
  }.entries) {
    testWidgets('設定>${entry.key}: 先頭の項目の上に、16px以上の余白', (tester) async {
      await pumpSettingsTab(tester, uiStyle: AppUiStyle.flat);
      while (tester.takeException() != null) {}
      await tester.tap(find.text(entry.key).first);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      while (tester.takeException() != null) {}

      final list = find.byKey(PageStorageKey<String>(entry.value));
      expect(list, findsOneWidget);
      final padding = tester
          .widget<ListView>(list)
          .padding!
          .resolve(TextDirection.ltr);
      expect(padding.top, greaterThanOrEqualTo(16));
      expect(VerticalEdgeFade.defaultFade, 24);
    });
  }
}
