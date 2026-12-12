import 'package:daidai/models/app_ui_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

/// 設定画面を、スタイルごとに描いて、PNGへ書き出す（2026-12-12）。
///
/// 見た目を自分の目で確かめる為の道具。`SLANT_DUMP_DIR`を指定した時だけ、書き出す。
/// 例: `SLANT_DUMP_DIR=/tmp/daidai-render flutter test test/slant_render_dump_test.dart`。
/// 書き出したPNGは、Readツールで見る。指定が無い時は、何もしない。
void main() {
  const dir = String.fromEnvironment('SLANT_DUMP_DIR');
  if (dir.isEmpty) return;
  const accent = Color(0xFFD80000);
  // 描く画面（設定のカテゴリ名）。
  const categories = {'comfort': '使い心地', 'talks': '語らい', 'notify': '通知'};
  for (final style in [AppUiStyle.slant, AppUiStyle.kinari, AppUiStyle.flat]) {
    testWidgets('設定を描いて書き出す（${style.name}）', (tester) async {
      await loadJapaneseFont();
      final key = GlobalKey();
      await pumpSettingsTab(
        tester,
        uiStyle: style,
        theme: themeForStyle(style, accent).copyWith(
          textTheme: themeForStyle(
            style,
            accent,
          ).textTheme.apply(fontFamily: 'NotoSansJP'),
        ),
        boundaryKey: key,
        size: const Size(1400, 2600),
      );
      // 端末の保管庫（プラグイン）が、テストには無い。画面の描画には関係しないので、読み捨てる。
      while (tester.takeException() != null) {}
      await writePng(tester, key, '$dir/settings_account_${style.name}.png');
      for (final e in categories.entries) {
        await tester.tap(find.text(e.value).first);
        // 使い心地には、止まらない動き（見本）が有る。`pumpAndSettle`は終わらないので、時間で進める。
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 150));
        }
        while (tester.takeException() != null) {}
        await writePng(tester, key, '$dir/settings_${e.key}_${style.name}.png');
      }
    });
  }
}
