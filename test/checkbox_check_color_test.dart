import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/theme/app_theme.dart';
import 'package:daidai/theme/block/block_theme.dart';
import 'package:daidai/theme/chalk/chalk_theme.dart';
import 'package:daidai/theme/kinari/kinari_theme.dart';
import 'package:daidai/theme/slant/slant_theme.dart';
import 'package:daidai/widgets/toggles/app_checkbox.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// チェックボックスのチェックは、設定の「アクセント上のフォントカラー」（`onPrimary`）を使う
/// （2026-12-12、ユーザー指示）。以前は、塗りとの明暗の比で、白か黒を選んでいた。
void main() {
  const accent = Color(0xFFF08300);
  // 白でも黒でもない色にして、「明暗で選んだ色」と区別する。
  const onAccent = Color(0xFF0A5C2E);

  final themes = <AppUiStyle, ThemeData>{
    AppUiStyle.flat: AppTheme.light(accent, onAccentColor: onAccent),
    AppUiStyle.block: BlockTheme.light(accent, onAccentColor: onAccent),
    AppUiStyle.kinari: KinariTheme.build(accent, null, onAccentColor: onAccent),
    AppUiStyle.slant: SlantTheme.build(accent, null, onAccentColor: onAccent),
    AppUiStyle.chalk: ChalkTheme.build(
      accent,
      null,
      background: const Color(0xFFFFFFFF),
      onAccentColor: onAccent,
    ),
  };

  for (final entry in themes.entries) {
    testWidgets('${entry.key.name}: チェックは、アクセント上のフォントカラー', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialAppUiStyleProvider.overrideWithValue(entry.key),
            initialAccentColorProvider.overrideWithValue(accent),
          ],
          child: MaterialApp(
            theme: entry.value,
            home: Scaffold(
              body: Center(child: AppCheckbox(value: true, onChanged: (_) {})),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final colors = [
        for (final p in tester.widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(AppCheckbox),
            matching: find.byType(CustomPaint),
          ),
        ))
          if (p.painter.runtimeType.toString() == '_CheckPainter')
            (p.painter as dynamic).color as Color,
      ];
      expect(colors, isNotEmpty);
      expect(colors.single, entry.value.colorScheme.onPrimary);
    });
  }
}
