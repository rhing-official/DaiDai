import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/dark_variant.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/appearance_colors_provider.dart';
import 'package:daidai/providers/custom_appearance_provider.dart';
import 'package:daidai/providers/background_schedule_provider.dart';
import 'package:daidai/providers/dark_variant_provider.dart';
import 'package:daidai/providers/theme_mode_provider.dart';
import 'package:daidai/theme/chalk/chalk_theme.dart';
import 'package:daidai/theme/gekiga/gekiga_theme.dart';
import 'package:daidai/theme/kinari/kinari_theme.dart';
import 'package:daidai/theme/slant/slant_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/settings_harness.dart';

/// 回帰テスト（2026-12-23）: 劇画・紙肌・斜陽・チョークで、フォントカラーが適用されなかった。
const _ink = Color(0xFF00FF00);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('劇画・紙肌・斜陽・チョークのテーマは、指定の文字色を使う', () {
    final themes = {
      'gekiga': GekigaTheme.build(const Color(0xFFC1272D), textColor: _ink),
      'kinari': KinariTheme.build(Colors.orange, null, textColor: _ink),
      'slant': SlantTheme.build(Colors.red, null, textColor: _ink),
      'chalk': ChalkTheme.build(Colors.orange, null, textColor: _ink),
    };
    themes.forEach((name, t) {
      expect(t.colorScheme.onSurface, _ink, reason: name);
      expect(t.textTheme.bodyMedium?.color, _ink, reason: name);
    });
    // 劇画の面と枠線は、白のまま。
    expect(themes['gekiga']!.colorScheme.primary, Colors.white);
  });

  test('明暗がスタイルで決まる間は、端末の明暗によらず同じ区分に保存する', () {
    const expected = {
      AppUiStyle.gekiga: AppearanceSlot.standard,
      AppUiStyle.chalk: AppearanceSlot.standard,
      AppUiStyle.slant: AppearanceSlot.standard,
      AppUiStyle.kinari: AppearanceSlot.light,
    };
    for (final entry in expected.entries) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        final c = ProviderContainer(
          overrides: [
            initialAppUiStyleProvider.overrideWithValue(entry.key),
            initialAppThemeModeProvider.overrideWithValue(mode),
            initialDarkVariantProvider.overrideWithValue(DarkVariant.standard),
            effectiveCustomAppearanceProvider.overrideWithValue(
              const CustomAppearance(enabled: false, color: Colors.white),
            ),
          ],
        );
        addTearDown(c.dispose);
        expect(
          c.read(currentAppearanceSlotProvider),
          entry.value,
          reason: '${entry.key.name}・${mode.name}',
        );
      }
    }
  });

  testWidgets('劇画の設定画面の文字に、白が残らない', (tester) async {
    final boundary = GlobalKey();
    await loadJapaneseFont();
    await pumpSettingsTab(
      tester,
      uiStyle: AppUiStyle.gekiga,
      theme: GekigaTheme.build(
        const Color(0xFFC1272D),
        fontFamily: 'NotoSansJP',
        textColor: _ink,
      ),
      boundaryKey: boundary,
    );
    final colors = <String, Color?>{};
    void visit(RenderObject o) {
      if (o is RenderParagraph) {
        colors[o.text.toPlainText()] = o.text.style?.color;
      }
      o.visitChildren(visit);
    }

    visit(tester.renderObject(find.byKey(boundary)));
    expect(colors.values, contains(_ink));
    final white = [
      for (final e in colors.entries)
        // 'T'は、住人ごとの色の丸に白で描く、生成アイコンの頭文字。
        if (e.value == Colors.white && e.key != 'T') e.key,
    ];
    expect(white, isEmpty, reason: '白のままの文字: $white');
    final out = const String.fromEnvironment('DUMP');
    if (out.isNotEmpty) await writePng(tester, boundary, out);
  });
}
