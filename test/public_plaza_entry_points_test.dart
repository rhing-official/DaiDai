import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/features/chat/talks_search.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/widgets/two_choice_dialog.dart';

Widget _results({String? label, VoidCallback? onTap}) => ProviderScope(
  overrides: [
    initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
    initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
  ],
  child: MaterialApp(
    home: Scaffold(
      body: TalksSearchResultsView(
        sections: TalksSearchSections.empty,
        dmSectionLabel: '一対',
        groupSectionLabel: '広場',
        messageSectionLabel: 'メッセージ',
        noResultsLabel: '該当なし',
        isGekiga: false,
        showFilter: false,
        dmTileBuilder: (_, _) => const SizedBox(),
        groupTileBuilder: (_, _) => const SizedBox(),
        messageTileBuilder: (_, _) => const SizedBox(),
        publicSearchLabel: label,
        onSearchPublic: onTap,
      ),
    ),
  ),
);

void main() {
  testWidgets('検索結果の下に、公開の広場で探す行が出て、押せる', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _results(label: '公開の広場で「ねこ」を探す', onTap: () => taps++),
    );
    expect(find.text('公開の広場で「ねこ」を探す'), findsOneWidget);
    await tester.tap(find.text('公開の広場で「ねこ」を探す'));
    expect(taps, 1);
  });

  testWidgets('ラベルがnullなら出さない', (tester) async {
    await tester.pumpWidget(_results());
    expect(find.byIcon(Icons.travel_explore), findsNothing);
  });

  for (final style in [AppUiStyle.flat, AppUiStyle.gekiga, AppUiStyle.block]) {
    testWidgets('「＋」は、下の1項目が上の2つとは別に押せる（$style）', (tester) async {
      var left = 0;
      var right = 0;
      var bottom = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
            initialAppUiStyleProvider.overrideWithValue(style),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => showTwoChoiceDialog<void>(
                  context: context,
                  barrierLabel: 'b',
                  left: TwoChoiceOption(
                    icon: Icons.person,
                    title: '左',
                    subtitle: '左の説明',
                    onTap: (_) => left++,
                  ),
                  right: TwoChoiceOption(
                    icon: Icons.groups,
                    title: '右',
                    subtitle: '右の説明',
                    onTap: (_) => right++,
                  ),
                  bottom: TwoChoiceOption(
                    icon: Icons.travel_explore,
                    title: '公開の広場を探す',
                    subtitle: '探します',
                    onTap: (_) => bottom++,
                  ),
                ),
                child: const Text('開く'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('開く'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('公開の広場を探す')).dy,
        greaterThan(tester.getTopLeft(find.text('左')).dy),
      );
      await tester.tap(find.text('公開の広場を探す'));
      await tester.tap(find.text('左'));
      await tester.tap(find.text('右'));
      expect([left, right, bottom], [1, 1, 1]);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('bottomがnullなら、下の項目は出ない', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showTwoChoiceDialog<void>(
                context: context,
                barrierLabel: 'b',
                left: TwoChoiceOption(
                  icon: Icons.person,
                  title: '左',
                  subtitle: 's',
                  onTap: (_) {},
                ),
                right: TwoChoiceOption(
                  icon: Icons.groups,
                  title: '右',
                  subtitle: 's',
                  onTap: (_) {},
                ),
              ),
              child: const Text('開く'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('開く'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.travel_explore), findsNothing);
  });
}
