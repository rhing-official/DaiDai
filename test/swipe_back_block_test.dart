import 'package:daidai/widgets/interactive_swipe_back.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// 談論の看板で箱を掴んで動かす間は、右スワイプの「戻る」を止める（2026-12-05）。
void main() {
  testWidgets('止めている間は、戻る操作が始まらず、解除すると働く', (tester) async {
    var backed = 0;
    late InteractiveSwipeBackController controller;
    late BuildContext inner;
    await tester.pumpWidget(
      MaterialApp(
        home: InteractiveSwipeBackTransition(
          onBack: () => backed++,
          child: Builder(
            builder: (context) {
              inner = context;
              controller = InteractiveSwipeBackScope.maybeOf(context)!;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    controller.block();
    expect(controller.blocked, isTrue);
    controller.syncFromExternalDrag(inner, 200);
    expect(controller.isGestureActive, isFalse);
    expect(controller.progress.value, 0);

    // ドラッグ中に止めると、始まっていた戻るは取り消される。
    controller.unblock();
    expect(controller.blocked, isFalse);
    controller.syncFromExternalDrag(inner, 200);
    expect(controller.isGestureActive, isTrue);
    controller.block();
    await tester.pumpAndSettle();
    expect(controller.isGestureActive, isFalse);
    expect(backed, 0);
    controller.unblock();
  });

  testWidgets('止めている間の水平ドラッグでは、画面が動かない', (tester) async {
    late InteractiveSwipeBackController controller;
    await tester.pumpWidget(
      MaterialApp(
        home: InteractiveSwipeBackTransition(
          onBack: () {},
          child: Builder(
            builder: (context) {
              controller = InteractiveSwipeBackScope.maybeOf(context)!;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    controller.block();
    await tester.dragFrom(const Offset(100, 300), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(controller.progress.value, 0);
    controller.unblock();
  });
}
