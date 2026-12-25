import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/theme/gekiga/gekiga_theme.dart';
import 'package:daidai/widgets/color_code_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/ink_probe.dart';
import 'support/settings_harness.dart';

const _ink = Color(0xFF00FFFF);
const _bg = Color(0xFFC1272D);

/// 回帰テスト（2026-12-25）: 劇画のフォントカラーは、背景の上の文字だけに使う。黒いブロックの上の
/// 文字は白のまま。描いた画面の下地の色を画素で読んで確かめる。
void main() {
  testWidgets('劇画の設定は、背景の上の文字が指定の色で、黒いブロックの上に指定の色が無い', (tester) async {
    final key = GlobalKey();
    await loadJapaneseFont();
    await pumpSettingsTab(
      tester,
      uiStyle: AppUiStyle.gekiga,
      theme: GekigaTheme.build(_bg, fontFamily: 'NotoSansJP', textColor: _ink),
      boundaryKey: key,
      size: const Size(1400, 6000),
    );
    var onBackground = 0;
    for (final page in ['アカウント', '使い心地', '語らい', '通知', '運営']) {
      await tester.tap(find.text(page).first, warnIfMissed: false);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      while (tester.takeException() != null) {}
      for (final e in await probeInk(tester, key)) {
        if (e.ground == _bg) {
          onBackground++;
          expect(e.color, _ink, reason: '$page $e');
        }
        if (e.ground == Colors.black) {
          expect(e.color, isNot(_ink), reason: '$page $e');
        }
      }
    }
    expect(onBackground, greaterThan(20));
    expect(find.byType(ColorCodeField), findsNothing);
    await tester.tap(find.text('使い心地').first);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    while (tester.takeException() != null) {}
    // フォントカラーの欄は、他の色の欄と同じ共通の部品で、透明度つきの8桁も受け付ける。
    final field = tester
        .widgetList<ColorCodeField>(find.byType(ColorCodeField))
        .where((f) => f.allowAlpha);
    expect(field, hasLength(1));
    field.single.onApply('00FF0080');
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
