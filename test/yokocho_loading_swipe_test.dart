import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/features/yokocho/yokocho_loading_swipe.dart';
import 'package:daidai/providers/home_shell_providers.dart';

void main() {
  testWidgets('横に引いた量と、離した時の速さを、タブの追従へ渡す', (tester) async {
    final controller = HomeTabDragController();
    var sum = 0.0;
    double? end;
    controller.onDelta = (dx) {
      sum += dx;
    };
    controller.onEnd = (v) {
      end = v;
    };
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: YokochoLoadingSwipeLayer(controller: controller),
      ),
    );
    await tester.fling(
      find.byType(YokochoLoadingSwipeLayer),
      const Offset(-200, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(sum, lessThan(-100));
    expect(end, isNotNull);
    expect(end!, lessThan(0));
  });

  testWidgets('縦に引いても、タブの追従へ渡さない', (tester) async {
    final controller = HomeTabDragController();
    var calls = 0;
    controller.onDelta = (_) {
      calls++;
    };
    controller.onEnd = (_) {
      calls++;
    };
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: YokochoLoadingSwipeLayer(controller: controller),
      ),
    );
    await tester.fling(
      find.byType(YokochoLoadingSwipeLayer),
      const Offset(0, -200),
      1000,
    );
    await tester.pumpAndSettle();
    expect(calls, 0);
  });

  testWidgets('引いている途中で層が外れたら、取り消しとして終える', (tester) async {
    final controller = HomeTabDragController();
    double? end;
    controller.onDelta = (_) {};
    controller.onEnd = (v) => end = v;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: YokochoLoadingSwipeLayer(controller: controller),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(YokochoLoadingSwipeLayer)),
    );
    await gesture.moveBy(const Offset(-60, 0));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(end, 0);
    await gesture.up();
  });
}
