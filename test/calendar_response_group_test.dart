import 'package:daidai/features/calendar/calendar_chip.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/app_user.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/contact_alias_providers.dart';
import 'package:daidai/widgets/gekiga/gekiga_panel_box.dart';
import 'package:daidai/widgets/style_choice_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, {required AppUiStyle style}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
        initialAppUiStyleProvider.overrideWithValue(style),
        myContactAliasesProvider.overrideWith(
          (ref) => Stream.value(const <String, String>{}),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: CalendarResponseGroup(
            label: '未回答',
            users: const [
              AppUser(userId: 'u1', rhingSeed: 'alice'),
              AppUser(userId: 'u2', rhingSeed: 'bob'),
            ],
            conversationId: 'c',
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  // どの画面のメンバーのピルも、UIスタイルの共通部品で出す（2026-12-07）。
  for (final style in [AppUiStyle.flat, AppUiStyle.block, AppUiStyle.gekiga]) {
    testWidgets('$style: 標準のChipではなく、デザインのピルで出す', (tester) async {
      await _pump(tester, style: style);
      expect(find.byType(Chip), findsNothing);
      expect(find.byType(StylePill), findsNWidgets(2));
      expect(find.textContaining('alice'), findsOneWidget);
      expect(
        find.byType(GekigaJointedTileList),
        style == AppUiStyle.gekiga ? findsNWidgets(2) : findsNothing,
      );
    });
  }
}
