import 'package:daidai/models/app_ui_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

/// 設定>語らいの2列は、列ごとに独立して縦スクロールする（2026-12-12、ユーザー指示）。
/// 片方の列をスクロールしても、もう片方は動かない。
void main() {
  testWidgets('設定>語らい: 2列が、独立してスクロールする', (tester) async {
    // 縦を低くして、中身が列の高さを超えるようにする。
    await pumpSettingsTab(
      tester,
      uiStyle: AppUiStyle.flat,
      size: const Size(1400, 500),
    );
    while (tester.takeException() != null) {}
    await tester.tap(find.text('語らい').first);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    while (tester.takeException() != null) {}

    final scrollables = find.byType(SingleChildScrollView);
    // 2列のページの列（高さが決まっている時だけ、列ごとのスクロールになる）。
    final columns = scrollables.evaluate().where((e) {
      final box = e.renderObject! as RenderBox;
      return box.size.width > 400 && box.size.width < 800;
    }).toList();
    expect(
      columns.length,
      greaterThanOrEqualTo(2),
      reason: '列ごとにスクロールする部品が2つ有る',
    );

    final left = columns[0];
    final right = columns[1];
    double offset(Element e) =>
        (e.findAncestorStateOfType<ScrollableState>()?.position.pixels) ?? 0;
    final leftState = (left.widget as SingleChildScrollView);
    expect(leftState, isNotNull);

    final leftScroll = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byWidget(left.widget),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    final rightScroll = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byWidget(right.widget),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(offset(left), 0);
    leftScroll.position.jumpTo(leftScroll.position.maxScrollExtent);
    await tester.pump();
    expect(leftScroll.position.pixels, greaterThan(0), reason: '左の列は動く');
    expect(rightScroll.position.pixels, 0, reason: '右の列は動かない');
  });
}
