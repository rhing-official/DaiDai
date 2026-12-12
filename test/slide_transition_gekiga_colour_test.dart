import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/slide_transition_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/theme/gekiga/gekiga_colors.dart';
import 'package:daidai/widgets/slide_transition_demo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

// 劇画の画面遷移の見本は、入ってくる画面を、設定の背景色で塗る（2026-12-12）。
// 以前は、種から導いた青緑（primaryContainer）になっていた。
void main() {
  setUpAll(() => SlideTransitionDemo.autoplay = true);

  testWidgets('劇画: 入ってくる画面は背景色で、青緑ではない', (tester) async {
    final theme = themeForStyle(AppUiStyle.gekiga, const Color(0xFFC1272D));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.gekiga),
          initialGekigaBackgroundColorProvider.overrideWithValue(
            GekigaColors.background,
          ),
        ],
        child: MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: SlideTransitionDemo(style: SlideTransitionStyle.slide),
          ),
        ),
      ),
    );
    // 入り終えて止まっている間まで進める。
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final colours = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((w) => w.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.color)
        .toList();
    expect(colours, contains(GekigaColors.background));
    expect(colours, isNot(contains(theme.colorScheme.primaryContainer)));
    // 繰り返しの動きを止める。
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
