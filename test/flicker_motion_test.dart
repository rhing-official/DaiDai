import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/theme/flicker_palette.dart';
import 'package:daidai/widgets/flicker_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 選択の動き「揺らぎ」: 色の導き方・欠片の描画・時計の持ち方を測る。

const double _pad = 40;
final _boxKey = GlobalKey();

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
            // 欠片は箱の外へ出る。外側の余白ごと撮る。
            child: Padding(
              padding: const EdgeInsets.all(_pad),
              child: SizedBox(
                width: 160,
                height: 40,
                child: FlickerOverlay(
                  selected: selected,
                  child: SizedBox.expand(key: _boxKey),
                ),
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
    const rect = Rect.fromLTWH(60, 60, 160, 40);

    test('動きは、5秒でぴったり元に戻る', () {
      for (var i = 0; i < 50; i++) {
        final t = i * 0.37;
        final t5 = t + FlickerPainter.loopSeconds;
        for (final (a, b) in [
          (FlickerPainter.pinkQuad(rect, t), FlickerPainter.pinkQuad(rect, t5)),
          (FlickerPainter.cyanQuad(rect, t), FlickerPainter.cyanQuad(rect, t5)),
        ]) {
          for (var k = 0; k < 4; k++) {
            expect((a[k] - b[k]).distance, lessThan(1e-6), reason: 't=$t k=$k');
          }
        }
        expect(
          (FlickerPainter.shake(t) - FlickerPainter.shake(t5)).distance,
          lessThan(1e-6),
        );
        expect(
          FlickerPainter.shakeAngle(t),
          closeTo(FlickerPainter.shakeAngle(t5), 1e-9),
        );
        expect(
          FlickerPainter.pinkPhase(t),
          closeTo(FlickerPainter.pinkPhase(t5), 1e-9),
        );
        expect(
          FlickerPainter.cyanPhase(t),
          closeTo(FlickerPainter.cyanPhase(t5), 1e-9),
        );
      }
    });

    test('頂点は、どの高さ・幅でも、層の余白（overflow）に収まる', () {
      for (final r in const [
        Rect.fromLTWH(60, 60, 160, 20),
        Rect.fromLTWH(60, 60, 160, 40),
        Rect.fromLTWH(60, 60, 600, 200),
      ]) {
        final limit = r.inflate(FlickerOverlay.overflow - 1);
        for (var i = 0; i < 500; i++) {
          final t = i / 100;
          for (final q in [
            FlickerPainter.pinkQuad(r, t),
            FlickerPainter.cyanQuad(r, t),
          ]) {
            for (final v in q) {
              expect(limit.contains(v), isTrue, reason: '$v t=$t $r');
            }
          }
        }
      }
    });

    test('大きく動く: 頂点は、5秒の間に、20px以上の幅で動く', () {
      double span(Offset Function(double) f, bool x) {
        var lo = double.infinity;
        var hi = -double.infinity;
        for (var i = 0; i < 500; i++) {
          final v = x ? f(i / 100).dx : f(i / 100).dy;
          lo = v < lo ? v : lo;
          hi = v > hi ? v : hi;
        }
        return hi - lo;
      }

      expect(
        span((t) => FlickerPainter.pinkQuad(rect, t)[1], true),
        greaterThan(20),
      );
      expect(
        span((t) => FlickerPainter.pinkQuad(rect, t)[1], false),
        greaterThan(15),
      );
      expect(
        span((t) => FlickerPainter.cyanQuad(rect, t)[2], true),
        greaterThan(15),
      );
    });

    test('三角形になる瞬間が有る', () {
      var pinkTriangle = false;
      var cyanTriangle = false;
      var pinkQuadSeen = false;
      for (var i = 0; i < 500; i++) {
        final t = i / 100;
        final p = FlickerPainter.pinkQuad(rect, t);
        final c = FlickerPainter.cyanQuad(rect, t);
        // 右下が左下に寄る（底辺が、幅の25%未満）。
        if ((p[2].dx - p[3].dx).abs() < rect.width * 0.25) pinkTriangle = true;
        if ((p[2].dx - p[3].dx).abs() > rect.width * 0.8) pinkQuadSeen = true;
        if ((c[0].dx - c[1].dx).abs() < rect.width * 0.25) cyanTriangle = true;
      }
      expect(pinkTriangle, isTrue);
      expect(cyanTriangle, isTrue);
      expect(pinkQuadSeen, isTrue, reason: '四角形の時も有る');
    });

    test('ピンクだけ・水色だけの範囲は、重なりを含まない', () {
      const t = 1.1;
      final pink = FlickerPainter.quadPath(FlickerPainter.pinkQuad(rect, t));
      final cyan = FlickerPainter.quadPath(FlickerPainter.cyanQuad(rect, t));
      final both = FlickerPainter.overlap(pink, cyan);
      final pinkOnly = FlickerPainter.pinkOnly(pink, cyan);
      final cyanOnly = FlickerPainter.cyanOnly(pink, cyan);
      var overlapPoints = 0;
      for (var x = 20.0; x < 280; x += 4) {
        for (var y = 20.0; y < 160; y += 4) {
          final p = Offset(x, y);
          if (both.contains(p)) {
            overlapPoints++;
            expect(pinkOnly.contains(p), isFalse, reason: '$p');
            expect(cyanOnly.contains(p), isFalse, reason: '$p');
          }
        }
      }
      expect(overlapPoints, greaterThan(0));
    });
  });

  group('描画', () {
    // 水色が、箱の左の外へ最も大きく出る時刻。
    double cyanPeak() {
      const r = Rect.fromLTWH(0, 0, 160, 40);
      var best = double.infinity;
      var bestT = 0.0;
      for (var i = 0; i < 500; i++) {
        final x = FlickerPainter.cyanQuad(r, i / 100)[3].dx;
        if (x < best) {
          best = x;
          bestT = i / 100;
        }
      }
      return bestT;
    }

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

    testWidgets('選択していない時は、欠片も揺れも出ない', (tester) async {
      final key = await _pump(tester, selected: false);
      FlickerClock.instance.debugSetSeconds(cyanPeak());
      await tester.pump();
      final d = await _shot(tester, key);
      const w = 160 + 2 * 24;
      expect(_px(d, w, 20, 44), const Color(0x00000000));
      expect(_px(d, w, 186, 33), const Color(0x00000000));
      final r0 = tester.getRect(find.byKey(_boxKey));
      FlickerClock.instance.debugSetSeconds(1.7);
      await tester.pump();
      expect(tester.getRect(find.byKey(_boxKey)), r0);
    });

    testWidgets('揺らぎでない選択の動きでは、欠片が出ない', (tester) async {
      final key = await _pump(
        tester,
        selected: true,
        motion: SelectionMotion.none,
      );
      FlickerClock.instance.debugSetSeconds(cyanPeak());
      await tester.pump();
      final d = await _shot(tester, key);
      expect(_px(d, 160 + 48, 20, 44), const Color(0x00000000));
    });

    testWidgets('選択中は、ピンクが上へ、水色が下へのぞき、重なりは塗らない（背景が見える）', (tester) async {
      final key = await _pump(tester, selected: true);
      // 箱は x=40..200, y=40..80（層の余白40）。揺れは±1.5pxなので、余裕を持って、ピンクだけが上に、
      // 水色だけが下に有る時刻を探す。
      const r = Rect.fromLTWH(40, 40, 160, 40);
      const above = Offset(120, 34);
      const below = Offset(120, 86);
      double? tt;
      for (var i = 0; i < 500 && tt == null; i++) {
        final t = i / 100;
        final pink = FlickerPainter.quadPath(FlickerPainter.pinkQuad(r, t));
        final cyan = FlickerPainter.quadPath(FlickerPainter.cyanQuad(r, t));
        bool only(Path a, Path b, Offset o) =>
            a.contains(o) &&
            !b.contains(o) &&
            a.contains(o + const Offset(0, -2)) &&
            a.contains(o + const Offset(0, 2));
        if (only(pink, cyan, above) && only(cyan, pink, below)) {
          tt = t;
        }
      }
      expect(tt, isNotNull);
      FlickerClock.instance.debugSetSeconds(tt!);
      await tester.pump();
      final d = await _shot(tester, key);
      const w = 160 + 2 * 40;
      final top = _px(d, w, 120, 34);
      expect(top.r, greaterThan(top.g + 0.3), reason: 'pink above: $top');
      expect(top.a, greaterThan(0.9), reason: 'pink above: $top');
      final bottom = _px(d, w, 120, 86);
      expect(
        bottom.b,
        greaterThan(bottom.r + 0.2),
        reason: 'cyan below: $bottom',
      );
    });

    testWidgets('選択中のラベルは、子の後ろに有り、子は隠れない', (tester) async {
      await _pump(tester, selected: true);
      FlickerClock.instance.debugSetSeconds(0.2);
      await tester.pump();
      final stack = tester.widget<Stack>(
        find
            .descendant(
              of: find.byType(FlickerOverlay),
              matching: find.byType(Stack),
            )
            .first,
      );
      expect(stack.children.length, 2);
      expect(stack.children.last, isA<SizedBox>());
    });

    testWidgets('選択中の項目は、時刻が進んでも動かない。揺れるのはラベルだけ', (tester) async {
      await _pump(tester, selected: true);
      FlickerClock.instance.debugSetSeconds(0.1);
      await tester.pump();
      final a = tester.getTopLeft(find.byKey(_boxKey));
      FlickerClock.instance.debugSetSeconds(0.5);
      await tester.pump();
      final b = tester.getTopLeft(find.byKey(_boxKey));
      expect(a, b);
    });

    testWidgets('選択が変わっても、中身の状態を失わない', (tester) async {
      _Probe.created = 0;
      Future<void> pumpWith(bool selected) => tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
            initialSelectionMotionProvider.overrideWithValue(
              SelectionMotion.flicker,
            ),
            initialAccentColorProvider.overrideWithValue(
              const Color(0xFFC10010),
            ),
            initialGekigaBackgroundColorProvider.overrideWithValue(
              const Color(0xFFC10010),
            ),
          ],
          child: MaterialApp(
            home: Center(
              child: SizedBox(
                width: 100,
                height: 40,
                child: FlickerOverlay(
                  selected: selected,
                  child: const _Probe(),
                ),
              ),
            ),
          ),
        ),
      );
      await pumpWith(false);
      await pumpWith(true);
      await pumpWith(false);
      expect(_Probe.created, 1);
    });
  });

  test('スイッチ・ラジオ・チェックボックスには、揺らぎを付けない', () {
    // 実装範囲は、他の選択の動きと同様（2026-12-12、ユーザー指示）。
    for (final f in ['app_switch', 'app_radio', 'app_checkbox']) {
      final src = File('lib/widgets/toggles/$f.dart').readAsStringSync();
      expect(src.contains('Flicker'), isFalse, reason: f);
    }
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

class _Probe extends StatefulWidget {
  const _Probe();
  static int created = 0;
  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    _Probe.created++;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
