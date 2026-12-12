import 'dart:ui' as ui;

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/toggles/app_switch.dart';
import 'package:daidai/widgets/toggles/toggle_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// スイッチの塗りが、オンの終点でトラックいっぱいに届き、オフの終点で残らないこと
/// （2026-12-10、紙肌・劇画で塗り残し・色残りが出た不具合の回帰テスト）。
final _key = GlobalKey();

Future<ui.Image> shot(
  WidgetTester tester,
  AppUiStyle style,
  SelectionMotion motion,
  bool on,
  void Function(ToggleColors) onColors,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialAppUiStyleProvider.overrideWithValue(style),
        initialSelectionMotionProvider.overrideWithValue(motion),
        initialGekigaBackgroundColorProvider.overrideWithValue(
          const Color(0xFFC1272D),
        ),
      ],
      child: MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFE0457B)),
        ),
        home: Scaffold(
          body: Center(
            child: Consumer(
              builder: (context, ref, _) {
                onColors(ToggleColors.of(context, ref));
                return RepaintBoundary(
                  key: _key,
                  child: AppSwitch(value: on, onChanged: (_) {}),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final boundary =
      _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  return (await tester.runAsync(() => boundary.toImage(pixelRatio: 1)))!;
}

Future<Color> pixel(WidgetTester tester, ui.Image img, int x, int y) async {
  final data = (await tester.runAsync(
    () => img.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  final i = (y * img.width + x) * 4;
  return Color.fromARGB(
    data.getUint8(i + 3),
    data.getUint8(i),
    data.getUint8(i + 1),
    data.getUint8(i + 2),
  );
}

double dist(Color a, Color b) {
  double d(double x, double y) => (x - y) * (x - y);
  return d(a.r, b.r) + d(a.g, b.g) + d(a.b, b.b);
}

void main() {
  for (final style in AppUiStyle.values) {
    for (final motion in SelectionMotion.values) {
      testWidgets('塗りが端まで届き、残らない（${style.name}・${motion.name}）', (
        tester,
      ) async {
        late ToggleColors c;
        final on = await shot(tester, style, motion, true, (v) => c = v);
        final off = await shot(tester, style, motion, false, (v) => c = v);
        final scaffold = Theme.of(
          tester.element(find.byType(AppSwitch)),
        ).scaffoldBackgroundColor;
        final onFill = Color.alphaBlend(c.onFill, scaffold);
        final offFill = Color.alphaBlend(c.offFill, scaffold);
        // つまみに隠れない端（オンは右の端、オフは左の端）で、滑りの塗りの幅の誤りが出る。
        // 囲みは、つまみを囲む輪が右端の x=50 に掛かるので、そこは見ない。
        // 揺らぎは、オンの間、縁に水色とピンクの欠片が明滅する。端の色は、塗りと違って良い。
        // 端を見るのは、欠片が無い他の動きだけ。オフは欠片が出ないので、全ての動きで見る。
        // 劇画は、トグルの縁がギザギザの多角形（2026-12-12）。縁の凹みが x=3 と x=50 を
        // 塗らないので、凹みの内側の x=8 から見る。
        final jagged = style == AppUiStyle.gekiga;
        final onEdges = motion == SelectionMotion.flicker
            ? const <int>[]
            : [
                if (!jagged) 3,
                8,
                if (motion != SelectionMotion.ring && !jagged) 50,
              ];
        for (final x in onEdges) {
          final p = Color.alphaBlend(await pixel(tester, on, x, 15), scaffold);
          expect(
            dist(p, onFill),
            lessThan(dist(p, offFill)),
            reason: 'オン x=$x',
          );
        }
        for (final x in [if (!jagged) 3, 43, if (!jagged) 48]) {
          final p = Color.alphaBlend(await pixel(tester, off, x, 15), scaffold);
          expect(
            dist(p, offFill),
            lessThan(dist(p, onFill)),
            reason: 'オフ x=$x',
          );
        }
      });
    }
  }
}
