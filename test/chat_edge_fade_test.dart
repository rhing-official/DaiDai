import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/widgets/chat_edge_fade.dart';

void main() {
  // 回帰テスト（2026-12-25）: 透明にするだけでは、吹き出しの枠線が、薄くてもくっきり残った。
  testWidgets('上下の端の近くは、線の輪郭がぼける', (tester) async {
    tester.view.physicalSize = const Size(100, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: key,
          child: ColoredBox(
            color: const Color(0xFF000000),
            child: ChatEdgeFade(
              topClear: 100,
              boxTopFromBottom: 80,
              child: Column(
                children: [
                  // 2pxの白い線を、8pxおきに並べる。
                  for (var i = 0; i < 75; i++) ...[
                    const SizedBox(
                      height: 2,
                      width: 100,
                      child: ColoredBox(color: Color(0xFFFFFFFF)),
                    ),
                    const SizedBox(height: 6),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    late ByteData data;
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    });
    int red(int y) => data.getUint8((y * 100 + 50) * 4);
    // [from]から線の1周期分の、明暗の差と平均の明るさの比。くっきりした線なら4になる。
    double contrast(int from) {
      final v = [for (var y = from; y < from + 8; y++) red(y)];
      final max = v.reduce(math.max), min = v.reduce(math.min);
      return (max - min) / (v.reduce((a, b) => a + b) / v.length);
    }

    expect(contrast(296), closeTo(4, 0.1), reason: '中ほど');
    expect(contrast(104), lessThan(3), reason: '上部バーの下端');
    expect(contrast(504), lessThan(3), reason: '入力欄の上端の手前');
    expect(red(524), 0, reason: '入力欄より下は見せない');
  });

  group('ChatEdgeFade.buildMask', () {
    test('端に着いた時（フェード幅0）は、上部バーの下端から不透明', () {
      final m = ChatEdgeFade.buildMask(height: 600, topClear: 100, topFade: 0);
      expect(m.alphas.last, 1);
      final i = m.stops.lastIndexWhere((t) => (t - 100 / 600).abs() < 1e-9);
      expect(m.alphas[i], 1);
    });

    double alphaAt(({List<double> alphas, List<double> stops}) m, double y) {
      final t = y / 600;
      for (var i = 1; i < m.stops.length; i++) {
        if (t <= m.stops[i]) {
          final span = m.stops[i] - m.stops[i - 1];
          if (span == 0) return m.alphas[i];
          final u = (t - m.stops[i - 1]) / span;
          return m.alphas[i - 1] + (m.alphas[i] - m.alphas[i - 1]) * u;
        }
      }
      return m.alphas.last;
    }

    // 回帰テスト（2026-12-25）: 上部バーの下端と入力欄の上端で消し切ると、そこが境目に見えた。
    test('上端は画面の端まで薄くなり、下端は入力欄の上端で消える', () {
      final m = ChatEdgeFade.buildMask(
        height: 600,
        topClear: 100,
        topFade: 32,
        boxTopFromBottom: 80,
      );
      expect(alphaAt(m, 0), 0);
      expect(alphaAt(m, 100), greaterThan(0.3));
      expect(alphaAt(m, 100), lessThan(0.8));
      expect(alphaAt(m, 132), closeTo(1, 1e-6));
      expect(alphaAt(m, 496), closeTo(1, 1e-6)); // 入力欄の上端の24px上
      expect(alphaAt(m, 520), closeTo(0, 1e-6)); // 入力欄の上端
      expect(alphaAt(m, 600), 0);
      // 急に濃さが変わる所が無い。
      for (var y = 0; y < 600; y++) {
        expect(
          (alphaAt(m, y + 1.0) - alphaAt(m, y + 0.0)).abs(),
          lessThan(0.09),
        );
      }
    });

    test('キーボードでずれた分は、透明から始める', () {
      final m = ChatEdgeFade.buildMask(
        height: 600,
        topStart: 200,
        topClear: 300,
        topFade: 32,
      );
      expect(alphaAt(m, 199), 0);
      expect(alphaAt(m, 300), greaterThan(0.3));
    });

    test('高さが無くても壊れない', () {
      final m = ChatEdgeFade.buildMask(
        height: 0,
        topClear: 100,
        topFade: 32,
        boxTopFromBottom: 80,
      );
      expect(m.stops, [0.0, 1.0]);
    });

    test('上下のフェードが重なっても、位置は単調に増える', () {
      final m = ChatEdgeFade.buildMask(
        height: 100,
        topClear: 40,
        topFade: 32,
        boxTopFromBottom: 90,
      );
      for (var i = 1; i < m.stops.length; i++) {
        expect(m.stops[i], greaterThanOrEqualTo(m.stops[i - 1]));
      }
    });
  });

  test('topStrength は止まっている時0、24px動くと1', () {
    expect(ChatEdgeFade.topStrength(0), 0);
    expect(ChatEdgeFade.topStrength(-5), 0);
    expect(ChatEdgeFade.topStrength(12), 0.5);
    expect(ChatEdgeFade.topStrength(100), 1);
  });
}
