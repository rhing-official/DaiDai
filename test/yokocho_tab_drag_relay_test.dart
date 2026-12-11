import 'dart:async';

import 'package:daidai/features/yokocho/yokocho_tab_drag_relay.dart';
import 'package:daidai/providers/home_shell_providers.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PointerRouter router;
  late HomeTabDragController controller;
  late List<double> deltas;
  late List<double> ends;

  setUp(() {
    router = PointerRouter();
    deltas = [];
    ends = [];
    controller = HomeTabDragController();
    controller.onDelta = (dx) {
      deltas.add(dx);
    };
    controller.onEnd = (v) {
      ends.add(v);
    };
  });

  PointerMoveEvent move(double dx, {int pointer = 1, int ms = 0}) =>
      PointerMoveEvent(
        pointer: pointer,
        timeStamp: Duration(milliseconds: ms),
        position: Offset(100 + dx, 200),
        delta: Offset(dx, 0),
      );

  testWidgets('確認が済んだ後の指の動きは、そのまま渡し、離した時に速さを渡す', (tester) async {
    final relay = YokochoTabDragRelay(
      controller: controller,
      router: router,
      isTop: () async => true,
    );
    relay.start();
    await tester.pump();
    router.route(move(10, ms: 10));
    router.route(move(20, ms: 20));
    expect(deltas, [10, 20]);
    router.route(
      const PointerUpEvent(
        pointer: 1,
        timeStamp: Duration(milliseconds: 30),
        position: Offset(130, 200),
      ),
    );
    expect(ends, hasLength(1));
    expect(relay.active, isFalse);
    // 終わった後の動きは渡さない。
    router.route(move(5, ms: 40));
    expect(deltas, [10, 20]);
  });

  testWidgets('確認が済むまでの動きは合算して持ち、済んでから渡す', (tester) async {
    final gate = Completer<bool>();
    final relay = YokochoTabDragRelay(
      controller: controller,
      router: router,
      isTop: () => gate.future,
    );
    relay.start();
    router.route(move(10, ms: 10));
    router.route(move(15, ms: 20));
    expect(deltas, isEmpty);
    gate.complete(true);
    await tester.pump();
    expect(deltas, [25]);
    relay.dispose();
  });

  testWidgets('確認が済む前に離しても、済んでから動きと終わりを渡す', (tester) async {
    final gate = Completer<bool>();
    final relay = YokochoTabDragRelay(
      controller: controller,
      router: router,
      isTop: () => gate.future,
    );
    relay.start();
    router.route(move(30, ms: 10));
    router.route(
      const PointerUpEvent(
        pointer: 1,
        timeStamp: Duration(milliseconds: 20),
        position: Offset(130, 200),
      ),
    );
    expect(ends, isEmpty);
    gate.complete(true);
    await tester.pump();
    expect(deltas, [30]);
    expect(ends, hasLength(1));
    expect(relay.active, isFalse);
  });

  testWidgets('横丁のトップでなければ、何も渡さない', (tester) async {
    final relay = YokochoTabDragRelay(
      controller: controller,
      router: router,
      isTop: () async => false,
    );
    relay.start();
    router.route(move(10, ms: 10));
    await tester.pump();
    router.route(move(10, ms: 20));
    expect(deltas, isEmpty);
    expect(ends, isEmpty);
    expect(relay.active, isFalse);
  });

  testWidgets('取り消しは、速さ0で終える。別の指は無視する', (tester) async {
    final relay = YokochoTabDragRelay(
      controller: controller,
      router: router,
      isTop: () async => true,
    );
    relay.start();
    await tester.pump();
    router.route(move(10, pointer: 1, ms: 10));
    router.route(move(99, pointer: 2, ms: 11));
    expect(deltas, [10]);
    router.route(
      const PointerCancelEvent(
        pointer: 1,
        timeStamp: Duration(milliseconds: 20),
      ),
    );
    expect(ends, [0]);
  });

  testWidgets('指の動きが途絶えたら、取り消しとして終える', (tester) async {
    final relay = YokochoTabDragRelay(
      controller: controller,
      router: router,
      isTop: () async => true,
      idleTimeout: const Duration(milliseconds: 20),
    );
    relay.start();
    await tester.pump(const Duration(milliseconds: 60));
    expect(ends, [0]);
    expect(relay.active, isFalse);
  });
}
