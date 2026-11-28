import 'package:daidai/features/yokocho/yokocho_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('横丁の骨組みは、少し経ってから出て、打たれるように伸びる', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: YokochoSkeleton())),
    );
    // 出して直後は、何も描かない（読み込みが速い時のちらつき対策）。
    expect(find.byType(DecoratedBox), findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(DecoratedBox), findsWidgets);
    expect(tester.takeException(), isNull);
    // 数コマ進めても例外が出ない。
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 130));
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
