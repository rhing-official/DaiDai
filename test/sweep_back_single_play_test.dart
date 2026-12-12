import 'package:daidai/models/slide_transition_style.dart';
import 'package:daidai/theme/motion.dart';
import 'package:daidai/widgets/interactive_swipe_back.dart';
import 'package:daidai/widgets/sweep_reveal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 再発防止（2026-12-12）。掃きで、右スワイプで戻った後に、ルートの閉じる動きが、掃きをもう1回
/// 走らせない。スワイプの層が既に消しているので、ルート側の層は塗りを引かない（進みが1のまま）。
void main() {
  tearDown(() => activeSlideTransitionStyle = SlideTransitionStyle.pop);

  Future<double> routeProgressWhileReverse(
    WidgetTester tester, {
    required bool swiped,
  }) async {
    activeSlideTransitionStyle = SlideTransitionStyle.sweep;
    if (swiped) {
      final c = InteractiveSwipeBackController(
        vsync: const TestVSync(),
        onCommit: () {},
        notifyNavigator: false,
      )..maxDrag = 400;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              c
                ..syncFromExternalDrag(context, 300)
                ..endExternalDrag(context, 2000);
              return const SizedBox();
            },
          ),
        ),
      );
      addTearDown(c.dispose);
    }
    final controller = AnimationController(
      vsync: const TestVSync(),
      duration: sweepSlideDuration,
    )..value = 1;
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: buildSlideInFromRightTransition(controller, const Text('x')),
      ),
    );
    controller.reverse();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final w = tester.widget<SweepLayerReveal>(find.byType(SweepLayerReveal));
    controller.stop();
    return w.progress;
  }

  testWidgets('スワイプで戻った後の、ルートの閉じる動きは、掃きを引かない', (tester) async {
    expect(await routeProgressWhileReverse(tester, swiped: true), 1.0);
  });

  testWidgets('スワイプ以外で戻る時は、ルートの閉じる動きが掃きを引く', (tester) async {
    // 直前のテストの「スワイプで戻った」の記録が2秒残るので、時間を進めて消す。
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2100)),
    );
    expect(await routeProgressWhileReverse(tester, swiped: false), lessThan(1));
  });
}
