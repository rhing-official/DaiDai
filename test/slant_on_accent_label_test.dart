import 'package:daidai/models/app_ui_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

/// 斜陽の「アクセント上」の欄は、ラベルを箱の上に離して置く（2026-12-12）。
/// ラベルが枠の上辺に食い込まず、見本の丸の中心が箱の中心と縦に揃うことを測る。
void main() {
  for (final size in const [Size(1400, 2600), Size(420, 2600)]) {
    testWidgets('斜陽: アクセント上のラベルは箱の上、丸と箱は縦に揃う ${size.width}', (tester) async {
      await loadJapaneseFont();
      final key = GlobalKey();
      await pumpSettingsTab(
        tester,
        uiStyle: AppUiStyle.slant,
        theme: themeForStyle(AppUiStyle.slant, const Color(0xFFD80000)),
        boundaryKey: key,
        size: size,
      );
      while (tester.takeException() != null) {}
      await tester.tap(find.text('使い心地').first);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      while (tester.takeException() != null) {}
      final label = find.text('アクセント上');
      expect(label, findsOneWidget);
      final aa = find.text('Aa');
      expect(aa, findsOneWidget);
      await tester.ensureVisible(label);
      await tester.pump();
      const dump = String.fromEnvironment('SLANT_DUMP_DIR');
      if (dump.isNotEmpty) {
        await writePng(
          tester,
          key,
          '$dump/on_accent_slant_${size.width.toInt()}.png',
        );
      }
      final labelRect = tester.getRect(label);
      // ラベルの直下にある入力欄の箱。
      final boxes =
          tester
              .widgetList<InputDecorator>(find.byType(InputDecorator))
              .map((w) => tester.getRect(find.byWidget(w)))
              .where((r) => r.top >= labelRect.bottom - 1)
              .toList()
            ..sort((x, y) => x.top.compareTo(y.top));
      expect(boxes, isNotEmpty);
      final boxRect = boxes.first;
      // ラベルは箱より上にあり、重ならない。
      expect(labelRect.bottom, lessThanOrEqualTo(boxRect.top));
      // 見本の丸「Aa」の中心は、箱の中心と同じ高さ。
      expect(tester.getCenter(aa).dy, closeTo(boxRect.center.dy, 1.0));
      // 見本の動き（止まらないタイマー）を止める。
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }
}
