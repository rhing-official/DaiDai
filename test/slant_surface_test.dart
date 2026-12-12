import 'package:daidai/theme/slant/slant_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _slantApp(Widget child) => MaterialApp(
  theme: SlantTheme.build(const Color(0xFFD80000), null),
  home: Scaffold(body: Center(child: child)),
);

Widget _plainApp(Widget child) => MaterialApp(
  theme: ThemeData(),
  home: Scaffold(body: Center(child: child)),
);

/// 描いた画素の、左上の隅（1,1）が塗られているかを返す。
Future<bool> _topLeftPainted(WidgetTester tester, GlobalKey key) async {
  final boundary = key.currentContext!
      .findAncestorRenderObjectOfType<RenderRepaintBoundary>()!;
  final image = await tester.runAsync(() => boundary.toImage());
  final data = await tester.runAsync(() => image!.toByteData());
  // RGBA の A（透明度）を読む。
  return data!.getUint8((1 * image!.width + 1) * 4 + 3) != 0;
}

void main() {
  const radius = BorderRadius.all(Radius.circular(16));

  testWidgets('斜陽: 長方形の箱は、左上の隅が削れた平行四辺形で塗られる', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      _slantApp(
        RepaintBoundary(
          child: Builder(
            builder: (context) => Container(
              key: key,
              width: 200,
              height: 80,
              decoration: appBoxDecoration(
                context,
                color: Colors.red,
                borderRadius: radius,
              ),
            ),
          ),
        ),
      ),
    );
    expect(await _topLeftPainted(tester, key), isFalse);
  });

  testWidgets('斜陽以外: 同じ箱は、これまでどおりの角丸の BoxDecoration', (tester) async {
    late Decoration d;
    await tester.pumpWidget(
      _plainApp(
        Builder(
          builder: (context) {
            d = appBoxDecoration(
              context,
              color: Colors.red,
              borderRadius: radius,
            );
            return const SizedBox();
          },
        ),
      ),
    );
    expect(d, isA<BoxDecoration>());
    expect((d as BoxDecoration).borderRadius, radius);
  });

  testWidgets('斜陽: 円も、平行四辺形になる', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      _slantApp(
        RepaintBoundary(
          child: Builder(
            builder: (context) => Container(
              key: key,
              width: 40,
              height: 40,
              decoration: appBoxDecoration(
                context,
                color: Colors.red,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
    // 円なら、左上の隅（1,1）は塗られない。平行四辺形でも、左上は削れる。区別は、
    // 右上の隅（38,1）。円は塗られず、平行四辺形は塗られる。
    final boundary = key.currentContext!
        .findAncestorRenderObjectOfType<RenderRepaintBoundary>()!;
    final image = (await tester.runAsync(() => boundary.toImage()))!;
    final data = (await tester.runAsync(() => image.toByteData()))!;
    int alpha(int x, int y) => data.getUint8((y * image.width + x) * 4 + 3);
    expect(alpha(1, 1), 0);
    expect(alpha(38, 1), isNot(0), reason: '右上の隅が残る（円ではない）');
  });

  testWidgets('斜陽: appCircle・appClipOval・appCircleAvatar も斜め', (tester) async {
    late ShapeBorder circle;
    await tester.pumpWidget(
      _slantApp(
        Builder(
          builder: (context) {
            circle = appCircle(context);
            return Row(
              children: [
                appCircleAvatar(
                  context,
                  radius: 20,
                  backgroundColor: Colors.red,
                ),
                appClipOval(
                  context,
                  child: const SizedBox(width: 40, height: 40),
                ),
              ],
            );
          },
        ),
      ),
    );
    expect(
      circle
          .getOuterPath(const Rect.fromLTWH(0, 0, 40, 40))
          .contains(const Offset(38, 1)),
      isTrue,
    );
    expect(find.byType(CircleAvatar), findsNothing);
    expect(find.byType(ClipOval), findsNothing);
  });

  testWidgets('斜陽: 4隅の半径が違う箱（上だけ丸いシート）は、丸いまま', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      _slantApp(
        RepaintBoundary(
          child: Builder(
            builder: (context) => Container(
              key: key,
              width: 200,
              height: 80,
              decoration: appBoxDecoration(
                context,
                color: Colors.red,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final boundary = key.currentContext!
        .findAncestorRenderObjectOfType<RenderRepaintBoundary>()!;
    final image = (await tester.runAsync(() => boundary.toImage()))!;
    final data = (await tester.runAsync(() => image.toByteData()))!;
    int alpha(int x, int y) => data.getUint8((y * image.width + x) * 4 + 3);
    // 平行四辺形なら右下の隅（198,78）が削れる。丸いままなら、下の隅は直角で、塗られる。
    expect(alpha(198, 78), isNot(0));
  });

  testWidgets('斜陽: appClipRRect は、子を平行四辺形で切り抜く', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      _slantApp(
        RepaintBoundary(
          child: Builder(
            builder: (context) => appClipRRect(
              context,
              borderRadius: radius,
              child: Container(
                key: key,
                width: 200,
                height: 80,
                color: Colors.red,
              ),
            ),
          ),
        ),
      ),
    );
    expect(await _topLeftPainted(tester, key), isFalse);
  });

  testWidgets('斜陽以外: appClipRRect は、そのまま ClipRRect', (tester) async {
    await tester.pumpWidget(
      _plainApp(
        Builder(
          builder: (context) => appClipRRect(
            context,
            borderRadius: radius,
            child: const SizedBox(width: 10, height: 10),
          ),
        ),
      ),
    );
    expect(find.byType(ClipRRect), findsOneWidget);
  });

  testWidgets('appShape・appStadium・appInkShape: 斜陽は斜め、それ以外は元のまま', (
    tester,
  ) async {
    late ShapeBorder slantShape, slantStadium;
    ShapeBorder? slantInk;
    await tester.pumpWidget(
      _slantApp(
        Builder(
          builder: (context) {
            slantShape = appShape(context, 16);
            slantStadium = appStadium(context);
            slantInk = appInkShape(context, radius);
            return const SizedBox();
          },
        ),
      ),
    );
    const rect = Rect.fromLTWH(0, 0, 200, 80);
    for (final s in [slantShape, slantStadium, slantInk!]) {
      expect(
        s.getOuterPath(rect).contains(const Offset(1, 1)),
        isFalse,
        reason: '$s の左上の隅が削れていない',
      );
    }
  });

  testWidgets('appShape・appStadium・appInkShape: 斜陽以外は、元のまま', (tester) async {
    late ShapeBorder plainShape, plainStadium;
    ShapeBorder? plainInk;
    await tester.pumpWidget(
      _plainApp(
        Builder(
          builder: (context) {
            plainShape = appShape(context, 16);
            plainStadium = appStadium(context);
            plainInk = appInkShape(context, radius);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(plainShape, isA<RoundedRectangleBorder>());
    expect(plainStadium, isA<StadiumBorder>());
    expect(plainInk, isNull);
  });

  test('平行四辺形の傾きは、低い箱で、高さの1/4に頭打ちになる', () {
    // メニューチップ（高さ48、ずれ10）は、そのまま10。
    final chip = slantParallelogramPath(const Rect.fromLTWH(0, 0, 48, 48));
    expect(chip.contains(const Offset(9, 1)), isFalse);
    expect(chip.contains(const Offset(11, 1)), isTrue);
    // 高さ8の細い帯は、ずれが2に抑えられ、斜めの線に潰れない。
    final bar = slantParallelogramPath(const Rect.fromLTWH(0, 0, 200, 8));
    expect(bar.contains(const Offset(3, 1)), isTrue);
  });

  testWidgets('斜陽: 縁の指定が無い箱にも、メニューチップと同じ白い縁が付く。細い箱は付かない', (tester) async {
    Future<(Color, Color)> topEdge(
      Size size,
      GlobalKey key, {
      bool edge = true,
    }) async {
      await tester.pumpWidget(
        _slantApp(
          RepaintBoundary(
            child: Builder(
              builder: (context) => Container(
                key: key,
                width: size.width,
                height: size.height,
                decoration: appBoxDecoration(
                  context,
                  color: const Color(0xFF202020),
                  borderRadius: radius,
                  edge: edge,
                ),
              ),
            ),
          ),
        ),
      );
      final boundary = key.currentContext!
          .findAncestorRenderObjectOfType<RenderRepaintBoundary>()!;
      final image = (await tester.runAsync(() => boundary.toImage()))!;
      final data = (await tester.runAsync(() => image.toByteData()))!;
      Color px(int x, int y) {
        final i = (y * image.width + x) * 4;
        return Color.fromARGB(
          data.getUint8(i + 3),
          data.getUint8(i),
          data.getUint8(i + 1),
          data.getUint8(i + 2),
        );
      }

      // 上の辺の中ほど。縁なら白、縁なしなら塗りの色。
      return (px(size.width ~/ 2, 0), px(size.width ~/ 2, 1));
    }

    final (a, b) = await topEdge(const Size(200, 80), GlobalKey());
    expect(a.r > 0.9 || b.r > 0.9, isTrue, reason: '縁が白');
    final (c, d) = await topEdge(const Size(200, 12), GlobalKey());
    expect(c.r < 0.5 && d.r < 0.5, isTrue, reason: '細い箱は縁なし');
    // 長押しメニューの項目など、外枠の中に重なる箱は、縁を描かない（`edge: false`）。
    final (e, f) = await topEdge(const Size(200, 80), GlobalKey(), edge: false);
    expect(e.r < 0.5 && f.r < 0.5, isTrue, reason: 'edge: false は縁なし');
  });

  testWidgets('斜陽: 非選択のラジオとチェックボックスにも、外枠が出る（小さな箱でも縁が落ちない）', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      _slantApp(
        RepaintBoundary(
          child: Builder(
            builder: (context) => Container(
              key: key,
              width: 22,
              height: 22,
              decoration: appBoxDecoration(
                context,
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: SlantColors.edge, width: 1.5),
                keepSmallEdge: true,
              ),
            ),
          ),
        ),
      ),
    );
    final boundary = key.currentContext!
        .findAncestorRenderObjectOfType<RenderRepaintBoundary>()!;
    final image = (await tester.runAsync(() => boundary.toImage()))!;
    final data = (await tester.runAsync(() => image.toByteData()))!;
    // 上の辺の中ほど（y=0..2）のどこかが白い。
    var white = false;
    for (var y = 0; y < 3; y++) {
      final i = (y * image.width + image.width ~/ 2) * 4;
      if (data.getUint8(i) > 230 && data.getUint8(i + 3) > 200) white = true;
    }
    expect(white, isTrue, reason: '22pxの箱でも、縁が描かれる');
  });
}
