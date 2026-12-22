import 'package:daidai/features/chat/talks_tab.dart';
import 'package:daidai/providers/icon_split_layout_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 区切り線の長押しで、幅の調整に入る・終わる（2026-12-22）。

Future<(ProviderContainer, List<double>, List<int>)> _pump(
  WidgetTester tester,
) async {
  late ProviderContainer container;
  final changes = <double>[];
  final dragEnds = <int>[];
  await tester.pumpWidget(
    ProviderScope(
      child: Consumer(
        builder: (context, ref, _) {
          container = ProviderScope.containerOf(context);
          return MaterialApp(
            home: Scaffold(
              body: Row(
                children: [
                  SplitDivider(
                    width: 112,
                    mirrored: false,
                    onChanged: changes.add,
                    onDragEnd: () => dragEnds.add(1),
                    onReset: () {},
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
  return (container, changes, dragEnds);
}

void main() {
  testWidgets('区切り線の長押しで調整に入り、もう一度長押しで終わる', (tester) async {
    final (container, _, _) = await _pump(tester);
    expect(container.read(iconSplitAdjustingProvider), isFalse);

    await tester.longPress(find.byType(SplitDivider));
    await tester.pump();
    expect(container.read(iconSplitAdjustingProvider), isTrue);

    await tester.longPress(find.byType(SplitDivider));
    await tester.pump();
    expect(container.read(iconSplitAdjustingProvider), isFalse);
  });

  testWidgets('長押しのまま指を動かすと、離さずに幅が変わる', (tester) async {
    final (container, changes, dragEnds) = await _pump(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SplitDivider)),
    );
    await tester.pump(const Duration(milliseconds: 700));
    expect(container.read(iconSplitAdjustingProvider), isTrue);
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    expect(changes, isNotEmpty);
    expect(changes.last, closeTo(142, 1));
    await gesture.up();
    await tester.pump();
    expect(dragEnds, isNotEmpty);
    expect(container.read(iconSplitAdjustingProvider), isTrue);
  });

  testWidgets('短いタップでは、調整に入らない', (tester) async {
    final (container, _, _) = await _pump(tester);
    await tester.tap(find.byType(SplitDivider));
    await tester.pump(const Duration(milliseconds: 500));
    expect(container.read(iconSplitAdjustingProvider), isFalse);
  });
}
