import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/slide_transition_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/theme/app_theme.dart';
import 'package:daidai/theme/motion.dart';
import 'package:daidai/widgets/slide_transition_demo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(AppUiStyle style, Widget child) => ProviderScope(
  overrides: [
    initialAppUiStyleProvider.overrideWithValue(style),
    initialAccentColorProvider.overrideWithValue(const Color(0xFF3D2EE0)),
  ],
  child: MaterialApp(
    theme: AppTheme.light(const Color(0xFF3D2EE0)),
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  setUp(() => SlideTransitionDemo.autoplay = true);
  tearDownAll(() {
    SlideTransitionDemo.autoplay = true;
    activeSlideTransitionStyle = SlideTransitionStyle.pop;
  });

  for (final style in AppUiStyle.values) {
    for (final kind in SlideTransitionStyle.values) {
      testWidgets('画面遷移の実演は、数秒進めても例外が出ない（$style・${kind.name}）', (tester) async {
        await tester.pumpWidget(_app(style, SlideTransitionDemo(style: kind)));
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(SlideTransitionDemo)).width,
          greaterThan(0),
        );
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('実演は、設定の値ではなく、自分の種類で動く', (tester) async {
    // 設定の値は「ポップ」のまま。「スライド」の実演は、スライドの部品で動き、
    // 「ポップ」の実演は、拡大の部品で動く。
    activeSlideTransitionStyle = SlideTransitionStyle.pop;
    for (final kind in [SlideTransitionStyle.slide, SlideTransitionStyle.pop]) {
      await tester.pumpWidget(
        _app(AppUiStyle.flat, SlideTransitionDemo(style: kind)),
      );
      await tester.pump(const Duration(milliseconds: 60));
      final slides = find.descendant(
        of: find.byType(SlideTransitionDemo),
        matching: find.byWidgetPredicate(
          (w) => w is SlideTransition && w.position.value.dx > 0, // 右の外から入る途中
        ),
      );
      expect(
        slides,
        kind == SlideTransitionStyle.slide ? findsOneWidget : findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });
}
