import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/theme/gekiga/gekiga_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/ink_probe.dart';
import 'support/settings_harness.dart';

/// 回帰テスト（2026-12-25）: 劇画で、「衝撃」の見本の中の動きが外側の箱へ伝わり、選んでいない
/// 「衝撃」の箱まで白く塗られていた。
void main() {
  testWidgets('劇画の「衝撃」の箱は、選んでいなければ他と同じ黒', (tester) async {
    final key = GlobalKey();
    await loadJapaneseFont();
    await pumpSettingsTab(
      tester,
      uiStyle: AppUiStyle.gekiga,
      theme: GekigaTheme.build(
        const Color(0xFFC1272D),
        fontFamily: 'NotoSansJP',
      ),
      boundaryKey: key,
      size: const Size(1400, 2600),
      extraOverrides: [
        initialSelectionMotionProvider.overrideWithValue(SelectionMotion.none),
      ],
    );
    await tester.tap(find.text('使い心地').first);
    for (var i = 0; i < 14; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    while (tester.takeException() != null) {}
    final samples = await probeInk(tester, key);
    for (final title in ['描き', '衝撃']) {
      final s = samples.singleWhere((e) => e.text == title);
      expect(s.ground, Colors.black, reason: '$s');
      expect(s.color, Colors.white, reason: '$s');
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
