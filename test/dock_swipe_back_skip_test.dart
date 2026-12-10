import 'package:daidai/router/back_stack.dart';
import 'package:daidai/widgets/interactive_swipe_back.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// ぺったんドックを開いたまま右スワイプしても、ドックを閉じるだけで終わらず、画面を戻せること
// （2026-12-10）。システムの戻るでは、従来どおり先にドックを閉じる。
void main() {
  test('システムの戻る（層を閉じる）では、スワイプ用に飛ばす層も閉じる', () {
    final controller = BackStackController();
    var closed = false;
    controller.add(() => closed = true, layer: true, skipOnSwipe: true);
    expect(controller.closeTopLayer(), isTrue);
    expect(closed, isTrue);
  });

  testWidgets('右スワイプで戻ると決まった間は、スワイプ用に飛ばす層を閉じず、画面を戻せる', (tester) async {
    final controller = BackStackController();
    var dockClosed = false;
    controller.add(() => dockClosed = true, layer: true, skipOnSwipe: true);

    var committed = false;
    final swipe = InteractiveSwipeBackController(
      vsync: const TestVSync(),
      onCommit: () => committed = true,
      consumeBack: controller.closeTopLayer,
      notifyNavigator: false,
    )..maxDrag = 400;
    addTearDown(swipe.dispose);
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );

    swipe.syncFromExternalDrag(context, 300);
    swipe.endExternalDrag(context, 800);
    await tester.pumpAndSettle();
    expect(committed, isTrue, reason: '画面が戻る');
    expect(dockClosed, isFalse, reason: 'ドックは閉じる処理を通らない');
    // 画面を戻す処理（onExit）が、同じ間に層の確認をしても、閉じない。
    expect(controller.closeTopLayer(), isFalse);
    expect(dockClosed, isFalse);
  });
}
