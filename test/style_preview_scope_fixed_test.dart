import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/theme/slant/slant_theme.dart';
import 'package:daidai/theme/style_shapes.dart';
import 'package:daidai/widgets/style_preview_scope.dart';
import 'package:daidai/widgets/toggles/app_radio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 設定>スタイルの一覧の各行は、今のスタイルが何であっても、その行のスタイル自身の形・値で
// 描く（2026-12-12、ユーザー指示。各スタイルのラジオは、スタイル毎の形で固定して表示する）。
void main() {
  for (final current in [
    AppUiStyle.flat,
    AppUiStyle.gekiga,
    AppUiStyle.block,
    AppUiStyle.slant,
  ]) {
    testWidgets('今のスタイルが${current.name}でも、各行は行のスタイルで固定される', (tester) async {
      final seen = <AppUiStyle, (AppUiStyle, StyleShapeKind?, bool)>{};
      final base = current == AppUiStyle.slant
          ? SlantTheme.build(const Color(0xFFD80000), null)
          : ThemeData();
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: base,
            home: Material(
              child: Column(
                children: [
                  for (final row in AppUiStyle.values)
                    StylePreviewScope(
                      style: row,
                      child: Consumer(
                        builder: (context, ref, _) {
                          seen[row] = (
                            ref.watch(appUiStyleProvider),
                            StyleShapeScope.of(context),
                            isSlantTheme(context),
                          );
                          return const AppRadioMark(selected: true);
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      for (final row in AppUiStyle.values) {
        final (provided, kind, slant) = seen[row]!;
        expect(provided, row, reason: '$row の値');
        expect(kind, styleShapeKindOf(row), reason: '$row の形');
        expect(slant, row == AppUiStyle.slant, reason: '$row の斜陽の目印');
      }
    });
  }
}
