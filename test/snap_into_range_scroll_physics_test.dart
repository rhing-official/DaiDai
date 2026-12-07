import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'package:daidai/utils/snap_into_range_scroll_physics.dart';

void main() {
  /// メッセージ一覧と同じ向きの一覧で、[from]の行を表示してから[to]の行を中央へ飛ばし、
  /// 直後と2秒後の、飛び先の位置を返す。
  Future<(double, double)> jump(WidgetTester tester, int from, int to) async {
    final controller = ItemScrollController();
    await tester.pumpWidget(
      MaterialApp(
        home: ScrollablePositionedList.builder(
          key: UniqueKey(),
          itemScrollController: controller,
          reverse: true,
          physics: const SnapIntoRangeScrollPhysics(),
          itemCount: 60,
          itemBuilder: (_, i) => SizedBox(key: ValueKey('row-$i'), height: 50),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // 端でない位置へ指で動かしてから飛ぶ（直前の位置が0でない時に跳ねる）。
    controller.jumpTo(index: from, alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(ScrollablePositionedList),
      const Offset(0, 40),
    );
    await tester.pumpAndSettle();

    // 描かれた行の下端が、画面の下から何割の所に有るか。
    double edge() =>
        (600 - tester.getRect(find.byKey(ValueKey('row-$to'))).bottom) / 600;
    controller.jumpTo(index: to, alignment: 0.5);
    await tester.pump();
    final first = edge();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    return (first, edge());
  }

  testWidgets('最新に近い行へ飛んでも、跳ねない', (tester) async {
    final (first, later) = await jump(tester, 30, 1);
    expect(first, closeTo(later, 0.001));
    // 最新の行が下端に着く位置。
    expect(first, closeTo(50 / 600, 0.001));
  });

  testWidgets('最上部の行へ飛んでも、跳ねない', (tester) async {
    final (first, later) = await jump(tester, 20, 59);
    expect(first, closeTo(later, 0.001));
    expect(first, closeTo(1 - 50 / 600, 0.001));
  });

  testWidgets('両側に十分な行が有れば、中央に置く', (tester) async {
    final (first, later) = await jump(tester, 5, 30);
    expect(first, closeTo(0.5, 0.001));
    expect(later, closeTo(0.5, 0.001));
  });
}
