import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daidai/widgets/impact_motion.dart';

void main() {
  test('蹴りの向きと大きさ: 選ばれた項目は右、外れた項目は左、近くは反対向き', () {
    expect(impactKickFor(2, 1, 2), kImpactSelectedKick);
    expect(impactKickFor(1, 1, 2), kImpactDeselectedKick);
    // 選択の隣は反対向き（左）で、2つ離れると半分。
    expect(impactKickFor(3, 1, 2).dx, -kImpactNeighbourKick);
    expect(impactKickFor(4, 1, 2).dx, -kImpactNeighbourKick / 2);
    // 届かない距離は動かない。
    expect(impactKickFor(9, 1, 2), Offset.zero);
  });

  test('蹴りは指数的に減衰し、約0.1秒で1割を切る', () {
    expect(impactDecay(0), 1);
    expect(impactDecay(0.1), lessThan(0.1));
    expect(impactDecay(0.22), lessThan(0.01));
  });

  testWidgets('選択が変わると蹴られて、約0.22秒で元の位置へ戻る', (tester) async {
    final bus = ImpactBus();
    var selected = false;
    late StateSetter set;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return Align(
              alignment: Alignment.topLeft,
              child: ImpactTile(
                index: 2,
                selected: selected,
                bus: bus,
                builder: (context, sel) => SizedBox(
                  key: const Key('box'),
                  width: 100,
                  height: 40,
                  child: ColoredBox(color: sel ? Colors.red : Colors.black),
                ),
              ),
            );
          },
        ),
      ),
    );
    final base = tester.getTopLeft(find.byKey(const Key('box')).first);
    set(() => selected = true);
    bus.fire(1, 2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    final kicked = tester.getTopLeft(find.byKey(const Key('box')).first);
    // 蹴りの始点は+10、残るずれは+3。最初のコマは、ほぼ始点。
    expect(kicked.dx - base.dx, greaterThan(8));
    expect(kicked.dy - base.dy, lessThan(-2));
    await tester.pump(const Duration(milliseconds: 300));
    final rest = tester.getTopLeft(find.byKey(const Key('box')).first);
    expect(rest.dx - base.dx, closeTo(kImpactRestShift, 0.01));
    expect(rest.dy - base.dy, closeTo(0, 0.01));
  });
}
