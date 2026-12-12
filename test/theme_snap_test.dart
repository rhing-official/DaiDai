import 'dart:io';

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/dark_variant.dart';
import 'package:daidai/theme/app_theme.dart';
import 'package:daidai/theme/theme_snap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 設定>背景で色を変えた時、ブラウザ版だけ2段階で変わる不具合（2026-12-12、再報告）の確認。
void main() {
  group('shouldSnapTheme', () {
    test('同じスタイルで、背景だけが変わった時は、止める。全てのスタイルで', () {
      for (final style in AppUiStyle.values) {
        expect(
          shouldSnapTheme(
            previousStyle: style,
            style: style,
            previousBackground: 1,
            background: 2,
          ),
          isTrue,
          reason: '$style',
        );
      }
    });

    test('スタイルが変わる時は、止めない。下地が透けるのを補間が隠す', () {
      expect(
        shouldSnapTheme(
          previousStyle: AppUiStyle.flat,
          style: AppUiStyle.slant,
          previousBackground: 1,
          background: 2,
        ),
        isFalse,
      );
    });

    test('背景が変わらない時と、最初のビルドは、止めない', () {
      expect(
        shouldSnapTheme(
          previousStyle: AppUiStyle.flat,
          style: AppUiStyle.flat,
          previousBackground: (true, 1),
          background: (true, 1),
        ),
        isFalse,
      );
      expect(
        shouldSnapTheme(
          previousStyle: null,
          style: AppUiStyle.flat,
          previousBackground: null,
          background: (true, 1),
        ),
        isFalse,
      );
    });

    test('有効・無効だけが変わった時も、背景の変更として止める', () {
      expect(
        shouldSnapTheme(
          previousStyle: AppUiStyle.flat,
          style: AppUiStyle.flat,
          previousBackground: (false, 0xFF23232B),
          background: (true, 0xFF23232B),
        ),
        isTrue,
      );
    });
  });

  group('補間を止めると、色の変化が1回で終わる', () {
    // 背景色を変えた直後から、16msごとに、画面の塗りの色を記録する。
    Future<List<Color>> record(
      WidgetTester tester, {
      required bool snap,
    }) async {
      final color = ValueNotifier<Color>(const Color(0xFFFFFFFF));
      addTearDown(color.dispose);
      var previous = color.value;
      final seen = <Color>[];
      await tester.pumpWidget(
        ValueListenableBuilder<Color>(
          valueListenable: color,
          builder: (context, c, _) {
            final changed = c != previous;
            previous = c;
            final palette = AppearancePalette.fromBackground(c);
            final dark =
                ThemeData.estimateBrightnessForColor(c) == Brightness.dark;
            return MaterialApp(
              themeAnimationDuration: snap && changed
                  ? Duration.zero
                  : kThemeAnimationDuration,
              theme: AppTheme.light(const Color(0xFF3D2EE0), palette: palette),
              darkTheme: AppTheme.dark(
                const Color(0xFF3D2EE0),
                palette: palette,
              ),
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              home: Builder(
                builder: (context) {
                  seen.add(Theme.of(context).scaffoldBackgroundColor);
                  return const Scaffold();
                },
              ),
            );
          },
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      seen.clear();
      color.value = const Color(0xFF23232B);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      return seen;
    }

    testWidgets('補間あり: 元の色と新しい色の間に、中間の色が出る（不具合の再現）', (tester) async {
      final seen = await record(tester, snap: false);
      final distinct = seen.toSet();
      expect(distinct.length, greaterThan(2), reason: '$distinct');
    });

    testWidgets('補間なし: 元の色から新しい色へ、1回で変わる', (tester) async {
      final seen = await record(tester, snap: true);
      final distinct = seen.toSet();
      expect(distinct.length, 1, reason: '$distinct');
    });
  });

  test('main.dartは、劇画に限らず、判定関数で補間を止める', () {
    final source = File('lib/main.dart').readAsStringSync();
    expect(source, contains('shouldSnapTheme('));
    expect(source, isNot(contains('uiStyle == AppUiStyle.gekiga &&')));
  });
}
