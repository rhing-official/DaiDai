import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/widgets/pressable_scale.dart';

double _scaleOf(WidgetTester tester) =>
    tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

Widget _host({bool? override}) => MaterialApp(
  home: Center(
    child: PressableScale(
      pressedOverride: override,
      child: const SizedBox(width: 40, height: 40),
    ),
  ),
);

void main() {
  testWidgets('上書きが有る間は、押下の検出ではなく、上書きの値で縮む', (tester) async {
    await tester.pumpWidget(_host(override: false));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SizedBox)),
    );
    await tester.pump();
    // 押しているのに、上書きがfalseなので縮まない。
    expect(_scaleOf(tester), 1);

    await tester.pumpWidget(_host(override: true));
    expect(_scaleOf(tester), lessThan(1));
    await gesture.up();
  });

  testWidgets('上書きが終わると、押下の検出の状態は捨てて、縮みが残らない', (tester) async {
    await tester.pumpWidget(_host(override: true));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SizedBox)),
    );
    await tester.pump();
    // 押下を検出した後、上書きを外す。指はまだ離していないが、縮みは戻る。
    await tester.pumpWidget(_host());
    expect(_scaleOf(tester), 1);
    await gesture.up();
  });
}
