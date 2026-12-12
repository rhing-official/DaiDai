import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daidai/widgets/impact_motion.dart';

void main() {
  test('蹴られるのは、新しく選ばれた項目だけ', () {
    expect(impactKickFor(2, 1, 2), kImpactSelectedKick);
    // 外れた項目・隣・近くの項目は動かない。
    expect(impactKickFor(1, 1, 2), Offset.zero);
    expect(impactKickFor(3, 1, 2), Offset.zero);
    expect(impactKickFor(4, 1, 2), Offset.zero);
    expect(impactKickFor(9, 1, 2), Offset.zero);
    // 選択が無くなる時も、誰も蹴られない。
    expect(impactKickFor(1, 1, null), Offset.zero);
  });

  test('振幅は指数的に減衰し、約0.45秒で1%を切る', () {
    expect(impactDecay(0), 1);
    expect(impactDecay(0.2), lessThan(0.15));
    expect(impactDecay(0.45), lessThan(0.01));
  });

  test('揺れは、行き過ぎて反対側へ振れ、最後は元の位置で止まる', () {
    const start = kImpactSelectedKick;
    // 最初のコマは始点。
    expect(impactOffsetAt(0, start, Offset.zero), start);
    // 半周期の後は、反対側（負の側）へ行き過ぎる。
    final half = impactOffsetAt(0.5 / kImpactFrequency, start, Offset.zero);
    expect(half.dx, lessThan(0));
    // 少なくとも2回、符号が変わる。
    var signs = 0;
    var prev = 1.0;
    for (var ms = 0; ms <= 450; ms += 5) {
      final dx = impactOffsetAt(ms / 1000, start, Offset.zero).dx;
      if (dx * prev < 0) signs++;
      if (dx != 0) prev = dx;
    }
    expect(signs, greaterThanOrEqualTo(2));
    // 終わりは、残るずれの位置。
    final end = impactOffsetAt(0.45, start, const Offset(3, 0));
    expect((end - const Offset(3, 0)).distance, lessThan(0.3));
  });

  testWidgets('選択が変わると蹴られて、約0.45秒で元の位置で止まる', (tester) async {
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
    // 蹴りの始点は+18、残るずれは+3。最初のコマは、ほぼ始点。
    expect(kicked.dx - base.dx, greaterThan(14));
    expect(kicked.dy - base.dy, lessThan(-3));
    await tester.pump(const Duration(milliseconds: 600));
    final rest = tester.getTopLeft(find.byKey(const Key('box')).first);
    expect(rest.dx - base.dx, closeTo(kImpactRestShift, 0.01));
    expect(rest.dy - base.dy, closeTo(0, 0.01));
  });

  testWidgets('選択が変わっても、選ばれていない項目は動かない', (tester) async {
    final bus = ImpactBus();
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            for (var i = 0; i < 5; i++)
              ImpactTile(
                index: i,
                selected: i == 2,
                bus: bus,
                builder: (context, sel) => SizedBox(
                  key: Key('box$i'),
                  width: 100,
                  height: 40,
                  child: const ColoredBox(color: Colors.black),
                ),
              ),
          ],
        ),
      ),
    );
    final base = [
      for (var i = 0; i < 5; i++) tester.getTopLeft(find.byKey(Key('box$i'))),
    ];
    bus.fire(1, 2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    for (final i in [0, 1, 3, 4]) {
      expect(tester.getTopLeft(find.byKey(Key('box$i'))), base[i]);
    }
    expect(
      tester.getTopLeft(find.byKey(const Key('box2'))).dx - base[2].dx,
      greaterThan(0),
    );
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('チップ: 選ばれた時だけ揺れ、外れる時と再構築では動かない', (tester) async {
    var selected = false;
    late StateSetter set;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return Align(
              alignment: Alignment.topLeft,
              child: ImpactShake(
                selected: selected,
                child: const SizedBox(key: Key('chip'), width: 40, height: 40),
              ),
            );
          },
        ),
      ),
    );
    final base = tester.getTopLeft(find.byKey(const Key('chip')));
    // 同じ状態の再構築では動かない。
    set(() {});
    await tester.pump(const Duration(milliseconds: 1));
    expect(tester.getTopLeft(find.byKey(const Key('chip'))), base);
    // 選ばれると、蹴られる。
    set(() => selected = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(
      tester.getTopLeft(find.byKey(const Key('chip'))).dx - base.dx,
      greaterThan(14),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.getTopLeft(find.byKey(const Key('chip'))), base);
    // 外れる時は動かない。
    set(() => selected = false);
    await tester.pump(const Duration(milliseconds: 1));
    expect(tester.getTopLeft(find.byKey(const Key('chip'))), base);
  });
}
