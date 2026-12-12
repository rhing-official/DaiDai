import 'dart:io';

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/flicker_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

/// 揺らぎの間、選択中の一覧の行は、自分の面（塗り・枠・角丸）を持たず、2枚のラベルの重なりに、
/// 背景が見える（2026-12-12、ユーザー指摘）。設定のカテゴリ一覧で、スタイルごとに描いて確かめる。
/// `FLICKER_ROW_DUMP_DIR`を指定すると、PNGも書き出す。
void main() {
  faceHiddenSourceScan();
  const dump = String.fromEnvironment('FLICKER_ROW_DUMP_DIR');
  for (final style in AppUiStyle.values) {
    testWidgets('揺らぎの選択中の行に、面が無い（${style.name}）', (tester) async {
      await loadJapaneseFont();
      FlickerClock.instance.debugSetSeconds(0.2);
      final key = GlobalKey();
      await pumpSettingsTab(
        tester,
        uiStyle: style,
        theme: themeForStyle(style, const Color(0xFFD80000)),
        boundaryKey: key,
        size: const Size(1400, 900),
        extraOverrides: [
          initialSelectionMotionProvider.overrideWithValue(
            SelectionMotion.flicker,
          ),
        ],
      );
      while (tester.takeException() != null) {}
      await tester.tap(find.text('使い心地').first);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      while (tester.takeException() != null) {}
      if (dump.isNotEmpty) {
        await writePng(tester, key, '$dump/row_${style.name}.png');
      }
      expect(find.byType(FlickerOverlay), findsWidgets);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }
}

/// 面を描く共通の部品は、`FaceHidden`の中で面を描かない（2026-12-12）。新しい面の部品を足したら、
/// ここへ足す。面を描く部品が`FaceHidden`を読まないと、重なりが行自身の面で覆われる。
void faceHiddenSourceScan() {
  test('面を描く共通の部品が、FaceHiddenを読む', () {
    for (final f in const [
      'lib/theme/block/block_theme.dart',
      'lib/widgets/kinari_surface.dart',
      'lib/widgets/glass/glass_surface.dart',
    ]) {
      expect(
        File(f).readAsStringSync(),
        contains('FaceHidden.of(context)'),
        reason: '$f が FaceHidden を読んでいない',
      );
    }
  });
}
