import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/features/chat/talks_header_metrics.dart';
import 'package:daidai/models/app_ui_style.dart';

Future<double> _w(
  WidgetTester tester,
  AppUiStyle style, {
  String dm = '一対',
  String group = '広場',
  int dmCount = 3,
  int groupCount = 2,
}) async {
  late double result;
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) {
          result = talksListMinWidth(
            context,
            style,
            dmLabel: dm,
            dmCount: dmCount,
            groupLabel: group,
            groupCount: groupCount,
          );
          return const SizedBox();
        },
      ),
    ),
  );
  return result;
}

void main() {
  testWidgets('劇画は他より広く、英語は日本語より広い', (tester) async {
    final flat = await _w(tester, AppUiStyle.flat);
    expect(await _w(tester, AppUiStyle.gekiga), greaterThan(flat));
    expect(
      await _w(tester, AppUiStyle.flat, dm: 'Private', group: 'Plaza'),
      greaterThan(flat),
    );
  });

  testWidgets('どのデザインでも、一対・広場の入れ替えで値は変わらない', (tester) async {
    for (final style in AppUiStyle.values) {
      final a = await _w(tester, style, dmCount: 3, groupCount: 12);
      final b = await _w(
        tester,
        style,
        dm: '広場',
        dmCount: 12,
        group: '一対',
        groupCount: 3,
      );
      expect(a, closeTo(b, 0.01));
    }
  });
}
