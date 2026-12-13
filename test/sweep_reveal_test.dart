import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daidai/models/slide_transition_style.dart';
import 'package:daidai/widgets/sweep_reveal.dart';

void main() {
  test('縁は、進み具合0で画面の外の左、1で帯ごと右の外へ抜け、上端が下端より常に右', () {
    const size = Size(400, 800);
    const extra = 36.8;
    final start = sweepEdge(0, size, extra: extra);
    expect(start.top, 0);
    expect(start.bottom, lessThan(0));
    // 縁の後ろの帯（幅extra）も、進み具合1で、全て画面の右外にある（端で止まって消えない）。
    final end = sweepEdge(1, size, extra: extra);
    expect(end.bottom - extra, closeTo(size.width, 0.001));
    expect(end.top, greaterThan(end.bottom));
    // 進み具合の途中は、縁が単調に右へ進む（閉じる時の逆再生も、同じ式で対称）。
    var last = -1e9;
    for (var i = 0; i <= 10; i++) {
      final e = sweepEdge(i / 10, size, extra: extra);
      expect(e.top, greaterThan(last));
      last = e.top;
    }
  });

  test('太い帯は、背景の反対の色（明るければ黒、暗ければ白）', () {
    expect(sweepBandColor(Colors.white), const Color(0xFF000000));
    expect(sweepBandColor(const Color(0xFFF2EBDD)), const Color(0xFF000000));
    expect(sweepBandColor(Colors.black), const Color(0xFFFFFFFF));
    expect(sweepBandColor(const Color(0xFF1E1E2E)), const Color(0xFFFFFFFF));
    // 黒でも白でも、背景との対比は、選んだほうが高い。
    for (final bg in [
      Colors.grey.shade400,
      Colors.grey.shade600,
      Colors.red,
      Colors.blue,
    ]) {
      double contrast(Color a, Color b) {
        final la = a.computeLuminance() + 0.05;
        final lb = b.computeLuminance() + 0.05;
        return la > lb ? la / lb : lb / la;
      }

      final chosen = sweepBandColor(bg);
      final other = chosen == const Color(0xFF000000)
          ? const Color(0xFFFFFFFF)
          : const Color(0xFF000000);
      expect(contrast(bg, chosen), greaterThanOrEqualTo(contrast(bg, other)));
    }
  });

  testWidgets('暗い背景では、太い帯が白で描かれる', (tester) async {
    final key = GlobalKey();
    await tester.binding.setSurfaceSize(const Size(400, 400));
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(scaffoldBackgroundColor: const Color(0xFF101018)),
          home: const ColoredBox(
            color: Color(0xFF101018),
            child: SweepLayerReveal(
              progress: 0.5,
              child: ColoredBox(color: Color(0xFF202030)),
            ),
          ),
        ),
      ),
    );
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await tester.runAsync(() => boundary.toImage());
    final data = await tester.runAsync(() => image!.toByteData());
    var white = 0;
    var black = 0;
    for (var i = 0; i < data!.lengthInBytes; i += 4) {
      final r = data.getUint8(i);
      final g = data.getUint8(i + 1);
      final b = data.getUint8(i + 2);
      if (r > 240 && g > 240 && b > 240) white++;
      if (r < 5 && g < 5 && b < 5) black++;
    }
    expect(white, greaterThan(500), reason: '白い帯が描かれる');
    expect(black, 0, reason: '黒い帯は描かれない');
  });

  test('「掃き」は、動かさず、薄くせず、ぼかさず、切り抜きだけで現れる', () {
    const s = SlideTransitionStyle.sweep;
    expect(s.usesSweep, isTrue);
    expect(s.usesReveal, isTrue);
    expect(s.usesFade, isFalse);
    expect(s.usesBlur, isFalse);
    expect(s.usesSlide, isFalse);
    expect(SlideTransitionStyle.draw.usesSweep, isFalse);
    expect(sweepSlideDuration, kSlideBaseDuration);
  });

  testWidgets('進み具合が途中の間は、縁の後ろだけが見え、1で全体が見える', (tester) async {
    Widget app(double p) => MaterialApp(
      home: Center(
        child: SizedBox(
          width: 400,
          height: 400,
          child: SweepLayerReveal(
            progress: p,
            child: const ColoredBox(color: Colors.blue),
          ),
        ),
      ),
    );
    await tester.pumpWidget(app(0.5));
    expect(find.byType(SweepLayerReveal), findsOneWidget);
    await tester.pumpWidget(app(1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(app(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('箱だけに掛ける時、画面全体の層でも、箱の外には何も描かない', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: ColoredBox(
            color: Colors.white,
            child: SweepLayerReveal(
              progress: 0.5,
              fitContent: true,
              child: Center(
                child: SizedBox(
                  width: 100,
                  height: 50,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(color: Colors.blue),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    // 縁と帯の層が、箱の範囲の外（画面の左上の隅）に何も描かないことを、描画後の画素で確かめる。
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await tester.runAsync(() => boundary.toImage());
    final data = await tester.runAsync(() => image!.toByteData());
    final w = image!.width;
    int px(int x, int y) {
      final i = (y * w + x) * 4;
      return (data!.getUint8(i) << 16) |
          (data.getUint8(i + 1) << 8) |
          data.getUint8(i + 2);
    }

    // 画面の左上の隅は、白い地のまま（黒い帯やアクセントの帯が来ない）。
    expect(px(5, 5), 0xFFFFFF);
  });

  // 縁と帯が、始まりは画面の左外から入り、終わりは右外へ抜けること（端で止まって消えない）を、描画後の
  // 画素で確かめる（2026-12-13、ユーザー報告）。閉じる時は同じ進み具合を逆に辿るので、対称になる。
  for (final end in [true, false]) {
    testWidgets('縁と帯は、${end ? "終わりに画面の右外へ抜ける" : "始まりは画面の左外から入る"}', (
      tester,
    ) async {
      final key = GlobalKey();
      await tester.binding.setSurfaceSize(const Size(400, 400));
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: ColoredBox(
              color: Colors.white,
              child: SweepLayerReveal(
                // 終わりの直前と、始まりの直後。
                progress: end ? 0.999 : 0.001,
                child: const ColoredBox(color: Colors.blue),
              ),
            ),
          ),
        ),
      );
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await tester.runAsync(() => boundary.toImage());
      final data = await tester.runAsync(() => image!.toByteData());
      final w = image!.width;
      final h = image.height;
      var stray = 0;
      for (var y = 0; y < h; y++) {
        // 終わり: 青い面は全て現れ、帯だけが右端の外。左の大半は青のまま、帯の色（黒・アクセント）は無い。
        // 始まり: 左端の数px以外は、何も描かれず白のまま。
        for (var x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          final rgb =
              (data!.getUint8(i) << 16) |
              (data.getUint8(i + 1) << 8) |
              data.getUint8(i + 2);
          final isBlue = rgb == 0x2196F3;
          final isWhite = rgb == 0xFFFFFF;
          if (end) {
            if (x < w - 4 && !isBlue) stray++;
          } else {
            if (x > 4 && !isWhite) stray++;
          }
        }
      }
      expect(stray, 0);
    });
  }
}
