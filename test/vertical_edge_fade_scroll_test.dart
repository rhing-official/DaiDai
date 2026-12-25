import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:daidai/utils/no_vertical_overscroll_behavior.dart';
import 'package:daidai/widgets/vertical_edge_fade.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// 上下の滲みは、全ての縦の一覧に、続きが有る側だけ掛かる（2026-12-25）。
void main() {
  final key = GlobalKey();

  Widget app(Widget child) => MaterialApp(
    scrollBehavior: const NoVerticalOverscrollBehavior(),
    home: Center(
      child: RepaintBoundary(
        key: key,
        // 実際の画面と同じく、下地の上で濃さを見る（ぼかしは、下地ごとぼかす）。
        child: SizedBox(
          width: 100,
          height: 200,
          child: ColoredBox(color: Colors.black, child: child),
        ),
      ),
    ),
  );

  Widget list({ScrollController? controller, bool reverse = false}) => ListView(
    controller: controller,
    reverse: reverse,
    padding: EdgeInsets.zero,
    children: [
      for (var i = 0; i < 20; i++)
        const SizedBox(height: 40, child: ColoredBox(color: Color(0xFFFF0000))),
    ],
  );

  Future<int> alphaAt(WidgetTester tester, int y) async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    late ByteData data;
    await tester.runAsync(() async {
      final ui.Image image = await boundary.toImage();
      data = (await image.toByteData())!;
    });
    return data.getUint8((y * 100 + 50) * 4);
  }

  testWidgets('止まった先頭は不透明で、続きの有る下端だけ薄い', (tester) async {
    await tester.pumpWidget(app(list()));
    await tester.pump();
    expect(await alphaAt(tester, 0), 255);
    expect(await alphaAt(tester, 199), lessThan(20));
    expect(find.byType(BackdropFilter), findsWidgets);
  });

  testWidgets('途中では上下が薄く、末尾では下端が不透明。一覧は作り直されない', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(app(list(controller: controller)));
    await tester.pump();
    final state = tester.state(find.byType(Scrollable));
    controller.jumpTo(300);
    await tester.pump();
    expect(await alphaAt(tester, 0), lessThan(20));
    expect(await alphaAt(tester, 199), lessThan(20));
    expect(await alphaAt(tester, 100), 255);
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    expect(await alphaAt(tester, 199), 255);
    expect(await alphaAt(tester, 0), lessThan(20));
    expect(tester.state(find.byType(Scrollable)), same(state));
  });

  testWidgets('逆向きの一覧は、続きの有る上端が薄い', (tester) async {
    await tester.pumpWidget(app(list(reverse: true)));
    await tester.pump();
    expect(await alphaAt(tester, 0), lessThan(20));
    expect(await alphaAt(tester, 199), 255);
  });

  testWidgets('収まる一覧、横の一覧、入力欄、外した一覧には掛からない', (tester) async {
    await tester.pumpWidget(
      app(ListView(children: const [SizedBox(height: 40)])),
    );
    await tester.pump();
    expect(find.byType(BackdropFilter), findsNothing);

    await tester.pumpWidget(
      app(ListView(scrollDirection: Axis.horizontal, children: const [])),
    );
    expect(find.byType(VerticalEdgeFade), findsNothing);

    await tester.pumpWidget(app(const Material(child: TextField(maxLines: 3))));
    expect(find.byType(VerticalEdgeFade), findsNothing);

    await tester.pumpWidget(app(WithoutEdgeFade(child: list())));
    await tester.pump();
    expect(find.byType(VerticalEdgeFade), findsNothing);
    expect(await alphaAt(tester, 199), 255);
  });

  testWidgets('滲みの長さは、EdgeFadeExtentsで変えられる', (tester) async {
    await tester.pumpWidget(
      app(EdgeFadeExtents(top: 80, bottom: 80, child: list())),
    );
    await tester.pump();
    expect(await alphaAt(tester, 150), lessThan(200));
  });
}
