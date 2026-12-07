import 'package:daidai/widgets/swipe_gestures.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 拡大表示と同じ重ね方（ページ送り・タップ・拡大操作）で、下スワイプを確かめる。
void main() {
  late int dismissed;

  Future<void> pump(WidgetTester tester) async {
    dismissed = 0;
    final controller = TransformationController();
    await tester.pumpWidget(
      MaterialApp(
        home: PinchPriorityPageView(
          controller: PageController(),
          itemCount: 2,
          onDismiss: () => dismissed++,
          itemBuilder: (_, _) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: SizedBox.expand(
              child: ZoomReporter(
                controller: controller,
                child: InteractiveViewer(
                  transformationController: controller,
                  child: const ColoredBox(color: Colors.blue),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  const start = Offset(400, 150);

  for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('速く払うと閉じる: $kind', (tester) async {
      await pump(tester);
      await tester.flingFrom(
        start,
        const Offset(0, 200),
        800,
        deviceKind: kind,
      );
      await tester.pumpAndSettle();
      expect(dismissed, 1);
    });

    testWidgets('ゆっくり下へ引いて、止めてから離しても閉じる: $kind', (tester) async {
      await pump(tester);
      final gesture = await tester.startGesture(start, kind: kind);
      for (var i = 1; i <= 20; i++) {
        await gesture.moveBy(
          const Offset(1, 8),
          timeStamp: Duration(milliseconds: 40 * i),
        );
      }
      await gesture.moveBy(
        Offset.zero,
        timeStamp: const Duration(milliseconds: 1500),
      );
      await gesture.up(timeStamp: const Duration(milliseconds: 1600));
      await tester.pumpAndSettle();
      expect(dismissed, 1);
    });
  }

  testWidgets('少しだけ引いた時は閉じない', (tester) async {
    await pump(tester);
    final gesture = await tester.startGesture(start);
    await gesture.moveBy(
      const Offset(0, 40),
      timeStamp: const Duration(milliseconds: 200),
    );
    await gesture.moveBy(
      Offset.zero,
      timeStamp: const Duration(milliseconds: 900),
    );
    await gesture.up(timeStamp: const Duration(milliseconds: 1000));
    await tester.pumpAndSettle();
    expect(dismissed, 0);
  });
}
