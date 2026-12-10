import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/text_size_provider.dart';
import 'package:daidai/utils/sidebar_width.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// 設定・身だしなみ・語らいのサイドバー幅は、フォントサイズ別（2026-11-06）。
void main() {
  categoryWidthTests();
  test('フォントサイズ別の幅（小230・中270・大310、2026-11-12に広げた）', () {
    expect(sidebarWidthFor(AppTextSize.large), 310);
    expect(sidebarWidthFor(AppTextSize.medium), 270);
    expect(sidebarWidthFor(AppTextSize.small), 230);
    expect(sidebarWidthFor(AppTextSize.xsmall), 210);
    expect(sidebarWidthFor(AppTextSize.xlarge), 350);
  });

  test('倍率の間は、幅を線形に補間する', () {
    expect(sidebarWidthForScale(0.5), 210);
    expect(sidebarWidthForScale(2.0), 350);
    expect(sidebarWidthForScale(1.0), 230);
    expect(sidebarWidthForScale(1.125), closeTo(250, 0.001));
    expect(sidebarWidthForScale(1.625), closeTo(330, 0.001));
  });

  test('小<中<大の順に広がる', () {
    expect(
      sidebarWidthFor(AppTextSize.small) < sidebarWidthFor(AppTextSize.medium),
      isTrue,
    );
    expect(
      sidebarWidthFor(AppTextSize.medium) < sidebarWidthFor(AppTextSize.large),
      isTrue,
    );
  });
}

// 設定・身だしなみは、項目名の実寸に合わせて詰める（2026-12-05）。語らいは据え置き。
void categoryWidthTests() {
  Future<double> measure(
    WidgetTester tester, {
    required AppUiStyle style,
    required AppTextSize size,
    required bool ring,
    required List<String> titles,
  }) async {
    late double width;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            width = categorySidebarWidth(
              context,
              style: style,
              size: size,
              ring: ring,
              titles: titles,
            );
            return const SizedBox();
          },
        ),
      ),
    );
    return width;
  }

  testWidgets('全スタイル・全サイズで、標準の幅を超えず、下限を割らない', (tester) async {
    for (final style in AppUiStyle.values) {
      for (final size in AppTextSize.values) {
        for (final ring in [false, true]) {
          final w = await measure(
            tester,
            style: style,
            size: size,
            ring: ring,
            titles: const ['アカウント', '使い心地', '語らい', '通知', '運営'],
          );
          expect(w, lessThanOrEqualTo(sidebarWidthFor(size)));
          expect(w, greaterThanOrEqualTo(kCategorySidebarMinWidth));
        }
      }
    }
  });

  testWidgets('短い項目名なら、標準の幅より狭くなる', (tester) async {
    final w = await measure(
      tester,
      style: AppUiStyle.flat,
      size: AppTextSize.medium,
      ring: false,
      titles: const ['蔵', '仕立て', '縁結び'],
    );
    expect(w, lessThan(sidebarWidthFor(AppTextSize.medium)));
  });

  testWidgets('版画・チョークは、フラットより余白の分だけ広い', (tester) async {
    Future<double> w(AppUiStyle s) => measure(
      tester,
      style: s,
      size: AppTextSize.small,
      ring: false,
      titles: const ['蔵', '仕立て', '縁結び'],
    );
    expect(await w(AppUiStyle.block), greaterThan(await w(AppUiStyle.flat)));
    expect(await w(AppUiStyle.chalk), greaterThan(await w(AppUiStyle.flat)));
  });
}
