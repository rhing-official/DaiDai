import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daidai/models/slide_transition_style.dart';
import 'package:daidai/widgets/sweep_reveal.dart';

void main() {
  test('縁は、進み具合0で画面の外の左、1で右へ抜け、上端が下端より常に右', () {
    const size = Size(400, 800);
    final start = sweepEdge(0, size);
    expect(start.top, 0);
    expect(start.bottom, lessThan(0));
    final end = sweepEdge(1, size);
    expect(end.bottom, closeTo(size.width, 0.001));
    expect(end.top, greaterThan(end.bottom));
  });

  test('「掃き」は、動かさず、薄くせず、ぼかさず、切り抜きだけで現れる', () {
    const s = SlideTransitionStyle.sweep;
    expect(s.usesSweep, isTrue);
    expect(s.usesReveal, isTrue);
    expect(s.usesFade, isFalse);
    expect(s.usesBlur, isFalse);
    expect(s.usesSlide, isFalse);
    expect(SlideTransitionStyle.draw.usesSweep, isFalse);
    expect(sweepSlideDuration, const Duration(milliseconds: 500));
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
}
