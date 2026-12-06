import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:daidai/widgets/vertical_edge_fade.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

Future<int> _alphaAt(WidgetTester tester, GlobalKey key, int y) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  late ui.Image image;
  await tester.runAsync(() async {
    image = await boundary.toImage();
  });
  late ByteData data;
  await tester.runAsync(() async {
    data = (await image.toByteData())!;
  });
  final x = image.width ~/ 2;
  return data.getUint8((y * image.width + x) * 4 + 3);
}

Future<int> _alphaAtX(WidgetTester tester, GlobalKey key, int x) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  late ui.Image image;
  await tester.runAsync(() async {
    image = await boundary.toImage();
  });
  late ByteData data;
  await tester.runAsync(() async {
    data = (await image.toByteData())!;
  });
  final y = image.height ~/ 2;
  return data.getUint8((y * image.width + x) * 4 + 3);
}

Widget _horizontalApp(GlobalKey key, {required bool enabled}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(
    child: RepaintBoundary(
      key: key,
      child: SizedBox(
        width: 200,
        height: 100,
        child: HorizontalEdgeFade(
          enabled: enabled,
          child: const ColoredBox(color: Color(0xFFFF0000)),
        ),
      ),
    ),
  ),
);

Widget _app(GlobalKey key, {required bool enabled, double height = 200}) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: key,
          child: SizedBox(
            width: 100,
            height: height,
            child: VerticalEdgeFade(
              enabled: enabled,
              child: const ColoredBox(color: Color(0xFFFF0000)),
            ),
          ),
        ),
      ),
    );

void main() {
  backdropLayeredTests();
  testWidgets('上端・下端が薄く、中央は不透明', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(_app(key, enabled: true));
    expect(await _alphaAt(tester, key, 0), lessThan(20));
    expect(await _alphaAt(tester, key, 199), lessThan(20));
    expect(await _alphaAt(tester, key, 100), 255);
    final mid = await _alphaAt(tester, key, 12);
    expect(mid, inInclusiveRange(60, 200));
  });

  testWidgets('enabled: false なら、端まで不透明', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(_app(key, enabled: false));
    expect(await _alphaAt(tester, key, 0), 255);
    expect(await _alphaAt(tester, key, 199), 255);
  });

  testWidgets('横の滲み: 左端・右端が薄く、中央は不透明', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(_horizontalApp(key, enabled: true));
    expect(await _alphaAtX(tester, key, 0), lessThan(20));
    expect(await _alphaAtX(tester, key, 199), lessThan(20));
    expect(await _alphaAtX(tester, key, 100), 255);
    expect(await _alphaAtX(tester, key, 8), inInclusiveRange(60, 200));
  });

  testWidgets('横の滲み: enabled: false なら、端まで不透明', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(_horizontalApp(key, enabled: false));
    expect(await _alphaAtX(tester, key, 0), 255);
    expect(await _alphaAtX(tester, key, 199), 255);
  });

  test('高さが短くても、境目は重ならず単調に増える', () {
    final (a, b) = VerticalEdgeFade.fadeFractions(30, 24, 24);
    expect(a, lessThanOrEqualTo(b));
    expect(a, closeTo(0.5, 1e-9));
    expect(VerticalEdgeFade.fadeFractions(0, 24, 24), (0.0, 1.0));
  });
}

void backdropLayeredTests() {
  testWidgets('画面の塗りが透明な時だけ、背景の層が見えているとみなす', (tester) async {
    late bool opaque;
    late bool clear;
    Widget probe(Color bg, void Function(bool) set) => MaterialApp(
      theme: ThemeData(scaffoldBackgroundColor: bg),
      home: Builder(
        builder: (context) {
          set(backdropLayered(context));
          return const SizedBox();
        },
      ),
    );
    await tester.pumpWidget(probe(const Color(0xFF123456), (v) => opaque = v));
    await tester.pumpWidget(probe(const Color(0x00000000), (v) => clear = v));
    // テーマの切り替えは補間されるので、終わるまで進める。
    await tester.pump(const Duration(seconds: 1));
    expect(opaque, isFalse);
    expect(clear, isTrue);
  });
}
