import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/widgets/background_particles.dart';

void main() {
  testWidgets('画面の外で組み立てた後に移しても、今の位置に合わせて描く', (tester) async {
    particleField.resize(const Size(800, 600));
    final left = ValueNotifier<double>(2000);
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<double>(
          valueListenable: left,
          // 子は`const`で、位置が変わっても組み直さない（横丁タブと同じ）。
          child: const SizedBox(
            width: 100,
            height: 100,
            child: BackgroundParticlesOverlay(),
          ),
          builder: (context, x, child) => Stack(
            children: [Positioned(left: x, top: 30, child: child!)],
          ),
        ),
      ),
    );
    await tester.pump();
    left.value = 10;
    await tester.pump();
    particleField.step(0);
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(BackgroundParticlesOverlay),
        matching: find.byType(CustomPaint),
      ),
      paints..translate(x: -10.0, y: -30.0),
    );
  });
}
