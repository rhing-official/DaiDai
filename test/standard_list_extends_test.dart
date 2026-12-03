import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/features/chat/talks_tab.dart';
import 'package:daidai/models/talks_list_layout_style.dart';

Future<bool> _extends(
  WidgetTester tester,
  Size size,
  TalksListLayoutStyle style,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  late bool result;
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) {
          result = standardListExtendsToBottom(context, style: style);
          return const SizedBox();
        },
      ),
    ),
  );
  return result;
}

void main() {
  testWidgets('アイコンのみ（標準）のスマホ幅だけ、下限まで伸ばす', (tester) async {
    expect(
      await _extends(
        tester,
        const Size(400, 800),
        TalksListLayoutStyle.standard,
      ),
      isTrue,
    );
    expect(
      await _extends(
        tester,
        const Size(400, 800),
        TalksListLayoutStyle.iconSplit,
      ),
      isFalse,
    );
    expect(
      await _extends(
        tester,
        const Size(900, 700),
        TalksListLayoutStyle.standard,
      ),
      isFalse,
    );
  });
}
