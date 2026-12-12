import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/theme/flicker_palette.dart';
import 'package:daidai/theme/slant/slant_theme.dart';
import 'package:daidai/widgets/flicker_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 選択の動き「揺らぎ」: 色の導き方・欠片の描画・時計の持ち方を測る。

int _ch(double v) => (v * 255).round();

void _near(Color c, int r, int g, int b, {int tol = 6}) {
  expect((_ch(c.r) - r).abs(), lessThanOrEqualTo(tol), reason: 'R of $c');
  expect((_ch(c.g) - g).abs(), lessThanOrEqualTo(tol), reason: 'G of $c');
  expect((_ch(c.b) - b).abs(), lessThanOrEqualTo(tol), reason: 'B of $c');
}

Future<ByteData> _shot(WidgetTester tester, GlobalKey key) async {
  late ui.Image img;
  await tester.runAsync(() async {
    final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    img = await b.toImage();
  });
  late ByteData data;
  await tester.runAsync(() async {
    data = (await img.toByteData())!;
  });
  return data;
}

Color _px(ByteData d, int w, int x, int y) {
  final i = (y * w + x) * 4;
  return Color.fromARGB(
    d.getUint8(i + 3),
    d.getUint8(i),
    d.getUint8(i + 1),
    d.getUint8(i + 2),
  );
}

Future<GlobalKey> _pump(
  WidgetTester tester, {
  required bool selected,
  SelectionMotion motion = SelectionMotion.flicker,
  AppUiStyle style = AppUiStyle.flat,
  ShapeBorder shape = const RoundedRectangleBorder(),
}) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialAppUiStyleProvider.overrideWithValue(style),
        initialSelectionMotionProvider.overrideWithValue(motion),
        initialAccentColorProvider.overrideWithValue(const Color(0xFFC10010)),
        initialGekigaBackgroundColorProvider.overrideWithValue(
          const Color(0xFFC10010),
        ),
      ],
      child: MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFC10010),
          ).copyWith(primary: const Color(0xFFC10010)),
        ),
        home: Center(
          child: RepaintBoundary(
            key: key,
            child: SizedBox(
              width: 160,
              height: 40,
              child: FlickerOverlay(
                selected: selected,
                shape: shape,
                child: const ColoredBox(color: Color(0xFFC10010)),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return key;
}

void main() {
  tearDown(() {
    FlickerClock.instance.debugSetSeconds(0);
  });

  group('色の導き方', () {
    test('基準の赤から、動画の2色（#fc0048・#33fefe）が出る', () {
      final p = FlickerPalette.fromAccent(const Color(0xFFC10010));
      _near(p.pink.toColor(), 0xfc, 0x00, 0x48);
      _near(p.cyan.toColor(), 0x33, 0xfe, 0xfe);
    });

    test('別のアクセントでも、ピンクは近い色相、水色は反対側の色相になる', () {
      for (final seed in const [
        Color(0xFF2E5BFF),
        Color(0xFF1FA64A),
        Color(0xFFF08300),
      ]) {
        final base = HSLColor.fromColor(seed).hue;
        final p = FlickerPalette.fromAccent(seed);
        double gap(double a, double b) {
          final d = (a - b).abs() % 360;
          return d > 180 ? 360 - d : d;
        }

        expect(gap(p.pink.hue, base), closeTo(12.1, 0.5));
        expect(gap(p.cyan.hue, base), closeTo(175, 1));
        expect(p.cyan.lightness, closeTo(0.6, 0.001));
      }
    });

    test('無彩色に近いアクセントでも、欠片に色味が出る', () {
      final p = FlickerPalette.fromAccent(const Color(0xFF808080));
      expect(p.pink.saturation, greaterThanOrEqualTo(0.85));
    });

    test('類似色は、色相±14°・明度±0.06の範囲で揺れる', () {
      final p = FlickerPalette.fromAccent(const Color(0xFFC10010));
      final hi = HSLColor.fromColor(FlickerPalette.swing(p.pink, 1));
      final lo = HSLColor.fromColor(FlickerPalette.swing(p.pink, -1));
      expect((hi.hue - lo.hue).abs(), closeTo(28, 1.5));
      expect((hi.lightness - lo.lightness).abs(), closeTo(0.12, 0.01));
    });
  });

  group('欠片の式', () {
    test('ピンクは常に見え、水色は0まで消える瞬間がある', () {
      var cyanGone = false;
      var cyanMax = 0.0;
      for (var i = 0; i < 400; i++) {
        final t = i / 100;
        expect(FlickerPainter.pinkWidth(t, 160), greaterThan(5));
        final c = FlickerPainter.cyanWidth(t, 160);
        if (c == 0) cyanGone = true;
        if (c > cyanMax) cyanMax = c;
      }
      expect(cyanGone, isTrue);
      expect(cyanMax, greaterThan(8));
    });

    test('幅は、中身を隠さない細い帯に収まる', () {
      for (var i = 0; i < 400; i++) {
        final t = i / 100;
        expect(FlickerPainter.pinkWidth(t, 600), lessThan(24));
        expect(FlickerPainter.cyanWidth(t, 600), lessThan(18));
      }
    });
  });

  group('描画', () {
    testWidgets('選択中は、時刻によって画素が変わる', (tester) async {
      final key = await _pump(tester, selected: true);
      FlickerClock.instance.debugSetSeconds(0.0);
      await tester.pump();
      final a = await _shot(tester, key);
      FlickerClock.instance.debugSetSeconds(0.2);
      await tester.pump();
      final b = await _shot(tester, key);
      expect(a.buffer.asUint8List(), isNot(equals(b.buffer.asUint8List())));
    });

    testWidgets('選択していない時は、欠片が出ない', (tester) async {
      final key = await _pump(tester, selected: false);
      FlickerClock.instance.debugSetSeconds(0.2);
      await tester.pump();
      final d = await _shot(tester, key);
      expect(_px(d, 160, 2, 20), const Color(0xFFC10010));
      expect(_px(d, 160, 157, 20), const Color(0xFFC10010));
    });

    testWidgets('揺らぎでない選択の動きでは、欠片が出ない', (tester) async {
      final key = await _pump(
        tester,
        selected: true,
        motion: SelectionMotion.none,
      );
      FlickerClock.instance.debugSetSeconds(0.2);
      await tester.pump();
      final d = await _shot(tester, key);
      expect(_px(d, 160, 2, 20), const Color(0xFFC10010));
    });

    testWidgets('選択中の左端に、ピンクの欠片が出る', (tester) async {
      final key = await _pump(tester, selected: true);
      FlickerClock.instance.debugSetSeconds(0.2);
      await tester.pump();
      final d = await _shot(tester, key);
      final c = _px(d, 160, 2, 20);
      // 基準の赤とは違い、明るいピンクの側へ寄る。
      expect(c, isNot(const Color(0xFFC10010)));
      expect(c.r, greaterThan(0.9));
      expect(c.b, greaterThan(0.1));
    });

    testWidgets('斜陽の枠の外（左上の三角）には、欠片が出ない', (tester) async {
      final key = await _pump(
        tester,
        selected: true,
        style: AppUiStyle.slant,
        shape: const SlantBorder(side: BorderSide.none),
      );
      FlickerClock.instance.debugSetSeconds(0.2);
      await tester.pump();
      final d = await _shot(tester, key);
      // 平行四辺形は、上辺が右へずれる。左上の隅の外は、欠片で塗らず、下の面の色のまま。
      expect(_px(d, 160, 1, 1), const Color(0xFFC10010));
      // 同じ高さの枠の内側には、欠片が出る（切り抜きの有無を区別する為）。
      expect(_px(d, 160, 8, 38), isNot(const Color(0xFFC10010)));
    });
  });

  group('時計', () {
    testWidgets('選択中だけ時計を持ち、外れたら離す', (tester) async {
      FlickerClock.debugFrozen = false;
      addTearDown(() => FlickerClock.debugFrozen = true);
      await _pump(tester, selected: true);
      await tester.pump(const Duration(milliseconds: 200));
      final before = FlickerClock.instance.seconds;
      await tester.pump(const Duration(milliseconds: 200));
      expect(FlickerClock.instance.seconds, greaterThan(before));

      await _pump(tester, selected: false);
      await tester.pump();
      final stopped = FlickerClock.instance.seconds;
      await tester.pump(const Duration(milliseconds: 300));
      expect(FlickerClock.instance.seconds, stopped);
    });
  });
}
