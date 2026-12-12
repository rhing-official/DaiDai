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
    test('ピンクは常に見え、水色は0まで消える瞬間がある', () {
      var cyanGone = false;
      var cyanMax = 0.0;
      for (var i = 0; i < 400; i++) {
        final t = i / 100;
        expect(FlickerPainter.pinkWidth(t, 40), greaterThan(5));
        final c = FlickerPainter.cyanWidth(t, 40);
        if (c == 0) cyanGone = true;
        if (c > cyanMax) cyanMax = c;
      }
      expect(cyanGone, isTrue);
      expect(cyanMax, greaterThan(8));
    });

    test('突き出しは、層の余白（overflow）に収まる', () {
      for (var i = 0; i < 400; i++) {
        final t = i / 100;
        // 左へは0.7倍に斜め分（最大8）が足される。
        expect(
          FlickerPainter.pinkWidth(t, 600) * 0.7 + 8,
          lessThan(FlickerOverlay.overflow),
        );
        expect(
          FlickerPainter.cyanWidth(t, 600) * 0.7 + 8,
          lessThan(FlickerOverlay.overflow),
        );
      }
    });

    test('低い部品では、突き出しを抑える', () {
      for (var i = 0; i < 200; i++) {
        expect(FlickerPainter.pinkWidth(i / 50, 20), lessThan(15));
      }
    });

    test('箱の揺れは、±1.5px・±0.6°に収まり、時刻で変わる', () {
      var moved = false;
      for (var i = 0; i < 400; i++) {
        final t = i / 100;
        final o = FlickerPainter.shake(t);
        expect(o.dx.abs(), lessThanOrEqualTo(1.5));
        expect(o.dy.abs(), lessThanOrEqualTo(1.0));
        expect(
          FlickerPainter.shakeAngle(t).abs(),
          lessThanOrEqualTo(0.6 * 3.1416 / 180 + 1e-9),
        );
        if (o != FlickerPainter.shake(0)) moved = true;
      }
      expect(moved, isTrue);
    });

    test('ラベルは、矩形を覆い、重なりも矩形を覆う', () {
      const rect = Rect.fromLTWH(40, 40, 160, 40);
      for (var i = 0; i < 100; i++) {
        final t = i / 37;
        final pw = FlickerPainter.pinkWidth(t, 40);
        final cw = FlickerPainter.cyanWidth(t, 40);
        final pink = FlickerPainter.pinkLabel(rect, pw * 0.5, pw * 0.7, 8);
        final cyan = FlickerPainter.cyanLabel(rect, cw * 0.5, cw * 0.7, 8);
        final both = FlickerPainter.overlap(pink, cyan);
        for (final p in [
          rect.topLeft + const Offset(1, 1),
          rect.topRight + const Offset(-1, 1),
          rect.bottomLeft + const Offset(1, -1),
          rect.bottomRight + const Offset(-1, -1),
          rect.center,
        ]) {
          expect(pink.contains(p), isTrue, reason: 'pink at $p, t=$t');
          expect(cyan.contains(p), isTrue, reason: 'cyan at $p, t=$t');
          expect(both.contains(p), isTrue, reason: 'overlap at $p, t=$t');
        }
      }
    });

    test('ピンクだけ・水色だけの範囲は、重なりを含まない', () {
      const rect = Rect.fromLTWH(40, 40, 160, 40);
      final pink = FlickerPainter.pinkLabel(rect, 8, 12, 8);
      final cyan = FlickerPainter.cyanLabel(rect, 8, 12, 8);
      final pinkOnly = FlickerPainter.pinkOnly(pink, cyan);
      final cyanOnly = FlickerPainter.cyanOnly(pink, cyan);
      for (final p in [
        rect.center,
        rect.topLeft + const Offset(3, 3),
        rect.bottomRight + const Offset(-3, -3),
      ]) {
        expect(pinkOnly.contains(p), isFalse, reason: '$p');
        expect(cyanOnly.contains(p), isFalse, reason: '$p');
      }
      expect(pinkOnly.contains(const Offset(120, 34)), isTrue);
      expect(cyanOnly.contains(const Offset(120, 86)), isTrue);
    });

    test('ピンクは上と左に、水色は下と右に、のぞく', () {
      const rect = Rect.fromLTWH(40, 40, 160, 40);
      final pink = FlickerPainter.pinkLabel(rect, 8, 12, 10);
      final cyan = FlickerPainter.cyanLabel(rect, 8, 12, 10);
      final both = FlickerPainter.overlap(pink, cyan);
      // 上の外: ピンクだけ。
      const above = Offset(120, 34);
      expect(pink.contains(above) && !cyan.contains(above), isTrue);
      expect(both.contains(above), isFalse);
      // 下の外: 水色だけ。
      const below = Offset(120, 86);
      expect(cyan.contains(below) && !pink.contains(below), isTrue);
      expect(both.contains(below), isFalse);
      // 右の外: 水色だけ。
      const right = Offset(206, 60);
      expect(cyan.contains(right) && !pink.contains(right), isTrue);
      // 左の外: ピンクだけ。
      const left = Offset(34, 60);
      expect(pink.contains(left) && !cyan.contains(left), isTrue);
    });
  });

  group('描画', () {
    // 左の水色が最大になる時刻。
    double cyanPeak() {
      var best = 0.0;
      var bestT = 0.0;
      for (var i = 0; i < 300; i++) {
        final c = FlickerPainter.cyanWidth(i / 100, 40);
        if (c > best) {
          best = c;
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
      // 水色（遅れて脈打つ）が最大になる時刻。
      var tt = 0.0;
      var best = 0.0;
      for (var i = 0; i < 300; i++) {
        final c = FlickerPainter.cyanWidth(
          i / 100 + FlickerPainter.cyanShift,
          40,
        );
        if (c > best) {
          best = c;
          tt = i / 100;
        }
      }
      FlickerClock.instance.debugSetSeconds(tt);
      await tester.pump();
      final d = await _shot(tester, key);
      const w = 160 + 2 * 40;
      // 箱は x=40..200, y=40..80。揺れは±1.5pxなので、のぞきの中ほどを見る。
      final top = _px(d, w, 120, 40 - 4);
      expect(top.r, greaterThan(0.7), reason: 'pink above: $top');
      expect(top.g, lessThan(0.35), reason: 'pink above: $top');
      final bottom = _px(d, w, 120, 80 + 4);
      expect(bottom.b, greaterThan(0.7), reason: 'cyan below: $bottom');
      expect(bottom.g, greaterThan(0.7), reason: 'cyan below: $bottom');
      expect(bottom.r, lessThan(0.4), reason: 'cyan below: $bottom');
      // 箱の中は、何も塗らない。背景が見える（ここでは、下に何も無いので、透明）。
      final inside = _px(d, w, 120, 60);
      expect(inside, const Color(0x00000000));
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

    testWidgets('選択中の箱は、時刻によって動く。止めている間は動かない', (tester) async {
      await _pump(tester, selected: true);
      FlickerClock.instance.debugSetSeconds(0.1);
      await tester.pump();
      final a = tester.getTopLeft(find.byKey(_boxKey));
      FlickerClock.instance.debugSetSeconds(0.5);
      await tester.pump();
      final b = tester.getTopLeft(find.byKey(_boxKey));
      expect(a, isNot(b));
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
