import 'package:daidai/widgets/uniform_block_column.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(List<Widget> children, {double extra = 0, double width = 400}) =>
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width),
            child: UniformBlockColumn(extraWidth: extra, children: children),
          ),
        ),
      ),
    );

Widget _box(String key, double w, double h) =>
    SizedBox(key: ValueKey(key), width: w, height: h);

void main() {
  testWidgets('全ての子が、一番大きい子の幅と高さに揃う', (tester) async {
    await tester.pumpWidget(
      _app([_box('a', 80, 30), _box('b', 200, 50), _box('c', 120, 40)]),
    );
    for (final k in ['a', 'b', 'c']) {
      expect(tester.getSize(find.byKey(ValueKey(k))), const Size(200, 50));
    }
    expect(tester.getTopLeft(find.byKey(const ValueKey('b'))).dy, 50);
    expect(
      tester.getSize(find.byType(UniformBlockColumn)),
      const Size(200, 150),
    );
  });

  testWidgets('extraWidthが足され、親の最大幅を超えない', (tester) async {
    await tester.pumpWidget(
      _app([_box('a', 100, 20), _box('b', 60, 20)], extra: 32),
    );
    expect(tester.getSize(find.byKey(const ValueKey('b'))).width, 132);
    await tester.pumpWidget(_app([_box('a', 100, 20)], extra: 500, width: 300));
    expect(tester.getSize(find.byKey(const ValueKey('a'))).width, 300);
  });

  testWidgets('子が0でも、1つでも壊れない', (tester) async {
    await tester.pumpWidget(_app([]));
    expect(tester.getSize(find.byType(UniformBlockColumn)), Size.zero);
    await tester.pumpWidget(_app([_box('a', 70, 20)]));
    expect(tester.getSize(find.byKey(const ValueKey('a'))), const Size(70, 20));
  });
}
