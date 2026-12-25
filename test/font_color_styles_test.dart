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

  test('紙肌・斜陽・チョークのテーマは、指定の文字色を使う', () {
    final themes = {
      'kinari': KinariTheme.build(Colors.orange, null, textColor: _ink),
      'slant': SlantTheme.build(Colors.red, null, textColor: _ink),
      'chalk': ChalkTheme.build(Colors.orange, null, textColor: _ink),
    };
    themes.forEach((name, t) {
      expect(t.colorScheme.onSurface, _ink, reason: name);
      expect(t.textTheme.bodyMedium?.color, _ink, reason: name);
    });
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

  test('劇画は、黒いブロックの文字を白に固定し、指定の色は背景の文字に使う', () {
    for (final c in const [_ink, Color(0xFF000000), Color(0xFF1F2A5A)]) {
      final t = GekigaTheme.build(const Color(0xFFC1272D), textColor: c);
      expect(t.colorScheme.onSurface, Colors.white, reason: '$c');
      expect(t.textTheme.bodyMedium?.color, Colors.white, reason: '$c');
      expect(t.extension<GekigaThemeMarker>()!.backgroundInk, c);
      expect(t.appBarTheme.foregroundColor, c);
    }
  });

  testWidgets('劇画の使い心地にも、フォントカラーの欄が出る', (tester) async {
    await pumpSettingsTab(
      tester,
      uiStyle: AppUiStyle.gekiga,
      theme: GekigaTheme.build(const Color(0xFFC1272D)),
    );
    while (tester.takeException() != null) {}
    await tester.tap(find.text('使い心地').first);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    while (tester.takeException() != null) {}
    expect(find.text('フォントカラー'), findsOneWidget);
    expect(find.text('アクセント上'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
