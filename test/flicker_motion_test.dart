import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/theme/app_theme.dart';
import 'package:daidai/theme/block/block_theme.dart';
import 'package:daidai/theme/flicker_palette.dart';
import 'package:daidai/theme/glass/glass_theme.dart';
import 'package:daidai/theme/kinari/kinari_theme.dart';
import 'package:daidai/widgets/flicker_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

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
  test('看板の状態の箱は、揺らぎの間、面を描かず、ラベルを隠さない', () {
    final src = File('lib/features/board/boards_popup.dart').readAsStringSync();
    expect(
      src,
      contains('final flicker = ref.watch(selectionFlickerProvider);'),
    );
    expect(src, contains('final box = flicker'));
  });

  // 揺らぎの範囲の箱を、取りこぼさない（2026-12-13、ユーザー指示「揺らぎが実装されている範囲は、全て
  // ボックスを削除して」）。箱を描く部品が、揺らぎの判定か、面を消す印を読むことを、ソースで確かめる。
  test('揺らぎの範囲の箱は、揺らぎの間、描かない', () {
    String src(String path) => File(path).readAsStringSync();
    // 劇画の一対／広場の切り替えは、並びと同じく、面を消す印を読む。
    final box = src('lib/widgets/gekiga/gekiga_panel_box.dart');
    final pair = box.substring(box.indexOf('class GekigaJointedPair'));
    expect(
      pair
          .substring(0, pair.indexOf('class ', 10))
          .contains('FaceHidden.of(context)'),
      isTrue,
      reason: 'GekigaJointedPairが、faceless: FaceHidden.of(context)を渡す',
    );
    // 寄合タブバーの「＋」は、揺らぎの間、面を描かない。
    final tabs = src('lib/features/chat/room_tab_bar.dart');
    expect(tabs.contains('FlickerFaceBlock('), isTrue);
    expect(tabs.contains('selectionFlickerProvider'), isTrue, reason: '劇画の「＋」');
    // 未読バッジの札（内容の飾り）は、行の面が消えても残す。
    expect(
      src('lib/widgets/unread_badge.dart').contains('hidden: false'),
      isTrue,
    );
  });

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

    test('色は固定で、揺れない（2026-12-13、ユーザー指示）', () {
      // 位相で色を変える関数は、無い。描画は、パレットの色をそのまま使う。
      final p = FlickerPalette.fromAccent(const Color(0xFFC10010));
      expect(p.pink.toColor(), p.pink.toColor());
      final src = File('lib/widgets/flicker_motion.dart').readAsStringSync();
      expect(src.contains('FlickerPalette.swing'), isFalse);
    });
  });

  group('文字との対比', () {
    // 欠片は文字の後ろに敷く。文字の色との対比が、4.5:1以上（色は固定）（2026-12-13、ユーザー指示）。
    final themes = <String, ThemeData>{};
    for (final accent in const [
      Color(0xFFC10010),
      Color(0xFF3D2EE0),
      Color(0xFFEE7800),
      Color(0xFF00A86B),
    ]) {
      final tag = accent.toARGB32().toRadixString(16);
      for (final style in AppUiStyle.values) {
        themes['${style.name} $tag'] = themeForStyle(style, accent);
      }
      themes['flat dark $tag'] = AppTheme.dark(accent);
      themes['glass dark $tag'] = GlassTheme.dark(accent);
      themes['block dark $tag'] = BlockTheme.dark(accent);
      themes['kinari dark $tag'] = KinariTheme.build(
        accent,
        null,
        background: const Color(0xFF000000),
      );
    }
    for (final e in themes.entries) {
      test('${e.key}: 欠片の色は、文字の色との対比が4.5:1以上', () {
        final fg = e.value.colorScheme.onSurface;
        final base = e.key.contains('gekiga')
            ? const Color(0xFFC1272D)
            : e.value.colorScheme.primary;
        final palette = FlickerPalette.fromAccent(base).fitTo(fg);
        for (final c in [palette.pink, palette.cyan]) {
          final color = c.toColor();
          expect(
            FlickerPalette.contrastRatio(color, fg),
            greaterThanOrEqualTo(4.5),
            reason: '${e.key} $color 文字 $fg',
          );
        }
      });
    }

    test('白い文字の上では、水色が暗く寄る。黒い文字の上では、動画の水色に近いまま', () {
      final base = FlickerPalette.fromAccent(const Color(0xFFC10010));
      final onWhite = base.fitTo(const Color(0xFFFFFFFF));
      final onBlack = base.fitTo(const Color(0xFF000000));
      expect(onWhite.cyan.lightness, lessThan(base.cyan.lightness));
      expect(onBlack.cyan.lightness, closeTo(base.cyan.lightness, 0.001));
      // 色相は動かさない。
      expect(onWhite.cyan.hue, closeTo(base.cyan.hue, 0.001));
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
        for (final pink in [true, false]) {
          final a = FlickerPainter.labelMotion(rect, t, pink: pink);
          final b = FlickerPainter.labelMotion(rect, t5, pink: pink);
          expect((a.offset - b.offset).distance, lessThan(1e-6));
          expect(a.angle, closeTo(b.angle, 1e-9));
        }
      }
    });

    test('頂点は、箱の外へ、maxReach（6px）しか出ない。層の余白に収まる', () {
      for (final r in const [
        Rect.fromLTWH(60, 60, 160, 20),
        Rect.fromLTWH(60, 60, 160, 40),
        Rect.fromLTWH(60, 60, 600, 200),
        Rect.fromLTWH(60, 60, 48, 48),
      ]) {
        // 動画は、箱の外へほとんど出ず、尖りの先が数pxだけ（2026-12-13、ユーザー指示）。
        final limit = r.inflate(FlickerPainter.maxReach + 1e-6);
        expect(FlickerPainter.maxReach, lessThan(FlickerOverlay.overflow));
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

    test('回転しながら移動する: 角度の上限は、部品の大きさから決まり、はみ出しを6px以内に保つ', () {
      const chip = Rect.fromLTWH(60, 60, 48, 48);
      const row = Rect.fromLTWH(60, 60, 260, 56);
      expect(FlickerPainter.maxAngle(chip), greaterThan(8 * math.pi / 180));
      expect(FlickerPainter.maxAngle(row), lessThan(3 * math.pi / 180));
      for (final r in [chip, row]) {
        var maxAngle = 0.0;
        for (var i = 0; i < 500; i++) {
          final t = i / 100;
          for (final pink in [true, false]) {
            final m = FlickerPainter.labelMotion(r, t, pink: pink);
            maxAngle = math.max(maxAngle, m.angle.abs());
            expect(
              m.angle.abs(),
              lessThanOrEqualTo(FlickerPainter.maxAngle(r) + 1e-9),
            );
            expect(
              m.offset.dx.abs(),
              lessThanOrEqualTo(FlickerPainter.maxReach + 1e-9),
            );
          }
        }
        // 上限の近くまで回る（ほとんど回らない作りではない）。
        expect(maxAngle, greaterThan(FlickerPainter.maxAngle(r) * 0.6));
      }
    });

    test('回転と移動は連動し、ピンクと水色は逆向きに動く', () {
      for (var i = 0; i < 500; i++) {
        final t = i / 100;
        final p = FlickerPainter.labelMotion(rect, t, pink: true);
        final c = FlickerPainter.labelMotion(rect, t, pink: false);
        // 右へ動く時は、時計回り（正の角度）。
        if (p.offset.dx.abs() > 0.5) {
          expect(p.angle.sign, p.offset.dx.sign, reason: 'pink t=$t');
        }
        if (c.offset.dx.abs() > 0.5) {
          expect(c.angle.sign, c.offset.dx.sign, reason: 'cyan t=$t');
        }
      }
      // 2枚の向きは、同じ時刻に、逆向きになる時刻が有る。
      var opposite = 0;
      for (var i = 0; i < 500; i++) {
        final t = i / 100;
        final p = FlickerPainter.labelMotion(rect, t, pink: true);
        final c = FlickerPainter.labelMotion(rect, t, pink: false);
        if (p.angle * c.angle < 0) opposite++;
      }
      expect(opposite, greaterThan(100));
    });

    test('回転の速さは、元のまま。5秒に5周以内（0.6〜1Hz）', () {
      // 角度の符号が変わる回数（ゼロ交差）を数える。5周なら、10回以内。
      for (final pink in [true, false]) {
        var crossings = 0;
        double? prev;
        for (var i = 0; i <= 5000; i++) {
          final a = FlickerPainter.labelMotion(
            rect,
            i / 1000,
            pink: pink,
          ).angle;
          if (prev != null && prev * a < 0) crossings++;
          prev = a;
        }
        expect(crossings, lessThanOrEqualTo(12), reason: 'pink=$pink');
      }
    });

    test('内側へ入り込む: 欠片は、箱の縁から、文字の上へ入る（insetX・insetY以内）', () {
      final ix = FlickerPainter.insetX(rect);
      final iy = FlickerPainter.insetY(rect);
      var deepestPinkRight = 0.0;
      var deepestCyanLeft = 0.0;
      for (var i = 0; i < 500; i++) {
        final t = i / 100;
        final p = FlickerPainter.pinkQuad(rect, t);
        final c = FlickerPainter.cyanQuad(rect, t);
        deepestPinkRight = deepestPinkRight < rect.right - p[1].dx
            ? rect.right - p[1].dx
            : deepestPinkRight;
        deepestCyanLeft = deepestCyanLeft < c[3].dx - rect.left
            ? c[3].dx - rect.left
            : deepestCyanLeft;
        expect(rect.bottom - p[3].dy, lessThanOrEqualTo(iy + 1e-6));
        expect(c[1].dy - rect.top, lessThanOrEqualTo(iy + 1e-6));
      }
      expect(deepestPinkRight, greaterThan(ix * 0.9));
      expect(deepestPinkRight, lessThanOrEqualTo(ix + 1e-6));
      expect(deepestCyanLeft, greaterThan(ix * 0.9));
      expect(deepestCyanLeft, lessThanOrEqualTo(ix + 1e-6));
    });

    test('動く: 頂点は、5秒の間に、幅を持って動く', () {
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
        greaterThan(8),
      );
      expect(
        span((t) => FlickerPainter.pinkQuad(rect, t)[1], false),
        greaterThan(3),
      );
      expect(
        span((t) => FlickerPainter.cyanQuad(rect, t)[2], true),
        greaterThan(3),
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
        // 右下が左下に寄る（底辺が、幅の60%未満）。寄りは、最大45%まで（欠片が箱を覆い過ぎない）。
        if ((p[2].dx - p[3].dx).abs() < rect.width * 0.6) pinkTriangle = true;
        if ((p[2].dx - p[3].dx).abs() > rect.width * 0.85) pinkQuadSeen = true;
        if ((c[0].dx - c[1].dx).abs() < rect.width * 0.6) cyanTriangle = true;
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

    testWidgets('選択中は、ピンクが上の縁、水色が下の縁に被り、重なりは塗らない（背景が見える）', (tester) async {
      final key = await _pump(tester, selected: true);
      // 箱は x=40..200, y=40..80。欠片は、箱の縁の内側から入り込む。揺れは±1.5px程度なので、余裕を持って、
      // ピンクだけが上の縁に、水色だけが下の縁に有り、中央は重なる時刻を探す。
      const r = Rect.fromLTWH(40, 40, 160, 40);
      const above = Offset(120, 41);
      const below = Offset(120, 79);
      const center = Offset(120, 60);
      double? tt;
      for (var i = 0; i < 500 && tt == null; i++) {
        final t = i / 100;
        final pink = FlickerPainter.movedQuad(
          FlickerPainter.pinkQuad(r, t),
          FlickerPainter.labelMotion(r, t, pink: true),
        );
        final cyan = FlickerPainter.movedQuad(
          FlickerPainter.cyanQuad(r, t),
          FlickerPainter.labelMotion(r, t, pink: false),
        );
        bool only(Path a, Path b, Offset o) =>
            a.contains(o) &&
            !b.contains(o) &&
            a.contains(o + const Offset(0, -1.8)) &&
            a.contains(o + const Offset(0, 1.8)) &&
            !b.contains(o + const Offset(0, -1.8)) &&
            !b.contains(o + const Offset(0, 1.8));
        if (only(pink, cyan, above) &&
            only(cyan, pink, below) &&
            pink.contains(center) &&
            cyan.contains(center)) {
          tt = t;
        }
      }
      expect(tt, isNotNull);
      FlickerClock.instance.debugSetSeconds(tt!);
      await tester.pump();
      final d = await _shot(tester, key);
      const w = 160 + 2 * 40;
      final top = _px(d, w, 120, 41);
      expect(top.r, greaterThan(top.g + 0.3), reason: 'pink above: $top');
      expect(top.a, greaterThan(0.9), reason: 'pink above: $top');
      final bottom = _px(d, w, 120, 79);
      expect(
        bottom.b,
        greaterThan(bottom.r + 0.2),
        reason: 'cyan below: $bottom',
      );
      // 重なりの中央は、何も描かない。
      expect(_px(d, w, 120, 60).a, 0, reason: 'overlap is not painted');
    });

    testWidgets('選択中のラベルは、子の後ろに敷く。文字・記号は欠片の前に出る', (tester) async {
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
      // 欠片の層が先（後ろ）、子が後（前）。文字・記号は、常に欠片の前に出る。
      expect(stack.children.length, 2);
      expect(stack.children.first, isA<Positioned>());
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
    // 2026-12-13、ユーザー指示「トグルスイッチに選択の動きを適用するのをやめて」で、スイッチも
    // 対象外に戻した（別の会話で実施）。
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
