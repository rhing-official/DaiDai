import 'dart:io';
import 'dart:ui' as ui;

import 'package:daidai/theme/glass/glass_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// 回帰テスト（2026-12-12、ユーザー指示）: ガラスのボタン・チップは半透明にする。アクセントで塗る
/// ボタンの塗りは、背景にアクセントを45%で重ねた色（一覧の選択中の塗りと同じ）で、文字は
/// 「アクセント上の文字色」（onPrimary）。影は使わない。描いた画素で確かめる。
void main() {
  const accent = Color(0xFF4FB6B8);
  const onAccent = Color(0xFFFF0000);
  const dump = String.fromEnvironment('GLASS_DUMP_DIR');

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('ガラスのボタンは、半透明の塗りと onPrimary の文字（${brightness.name}）', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(500, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final theme = brightness == Brightness.light
          ? GlassTheme.light(accent, onAccentColor: onAccent)
          : GlassTheme.dark(accent, onAccentColor: onAccent);
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: RepaintBoundary(
            key: key,
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 300,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FilledButton(
                        key: const Key('filled'),
                        onPressed: () {},
                        child: const Text('保存'),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        key: const Key('elevated'),
                        onPressed: () {},
                        child: const Text('保存'),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton(
                        key: const Key('outlined'),
                        onPressed: () {},
                        child: const Text('保存'),
                      ),
                      const SizedBox(height: 16),
                      const FilledButton(
                        key: Key('disabled'),
                        onPressed: null,
                        child: Text('保存'),
                      ),
                      const SizedBox(height: 16),
                      ChoiceChip(
                        key: const Key('chip'),
                        label: const Text('選択'),
                        selected: true,
                        onSelected: (_) {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final bg = theme.scaffoldBackgroundColor;
      final expected = Color.alphaBlend(accent.withValues(alpha: 0.45), bg);
      late Map<String, Color> got;
      late Map<String, int> red;
      await tester.runAsync(() async {
        final b =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final img = await b.toImage(pixelRatio: 1);
        final d = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        if (dump.isNotEmpty) {
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File(
            '$dump/glass_buttons_${brightness.name}.png',
          ).writeAsBytesSync(png!.buffer.asUint8List());
        }
        Color at(double x, double y) {
          final i = (y.toInt() * img.width + x.toInt()) * 4;
          return Color.fromARGB(
            255,
            d.getUint8(i),
            d.getUint8(i + 1),
            d.getUint8(i + 2),
          );
        }

        got = {};
        red = {};
        for (final k in ['filled', 'elevated', 'outlined', 'disabled']) {
          final r = tester.getRect(find.byKey(Key(k)));
          // 文字の外（左寄り）の点。
          got[k] = at(r.left + 24, r.center.dy);
          var n = 0;
          for (var y = r.top; y < r.bottom; y++) {
            for (var x = r.left; x < r.right; x++) {
              final c = at(x, y);
              if (c.r > 0.85 && c.g < 0.3 && c.b < 0.3) n++;
            }
          }
          red[k] = n;
        }
        final r = tester.getRect(find.byKey(const Key('chip')));
        got['chip'] = at(r.left + 8, r.center.dy);
      });
      int ch(double v) => (v * 255).round();
      for (final k in ['filled', 'elevated', 'chip']) {
        final c = got[k]!;
        expect([ch(c.r), ch(c.g), ch(c.b)], everyElement(isA<int>()));
        expect(
          ch(c.r),
          closeTo(ch(expected.r), 6),
          reason: '$k: $c / $expected',
        );
        expect(
          ch(c.g),
          closeTo(ch(expected.g), 6),
          reason: '$k: $c / $expected',
        );
        expect(
          ch(c.b),
          closeTo(ch(expected.b), 6),
          reason: '$k: $c / $expected',
        );
      }
      expect(red['filled'], greaterThan(20), reason: '文字が onPrimary でない');
      expect(red['elevated'], greaterThan(20));
      // 影を使わない: 押せるボタンの下に、濃い影が出ない。
      expect(red['disabled'], 0, reason: '無効のボタンは onPrimary にしない');
    });
  }
}
