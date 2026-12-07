import 'package:daidai/features/chat/proposal_banner.dart';
import 'package:daidai/widgets/chalk_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const accent = Color(0xFF3D2EE0);
  final theme = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: accent,
    ).copyWith(primary: accent, onPrimary: Colors.white),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: Colors.black),
    ),
  );

  Color? textColor(WidgetTester tester, String text) => tester
      .widget<RichText>(
        find.descendant(of: find.text(text), matching: find.byType(RichText)),
      )
      .text
      .style
      ?.color;

  Finder accentSurface() =>
      find.byWidgetPredicate((w) => w is Material && w.color == accent);

  testWidgets('提案のバナーは、アクセントカラーの面に、読める色で描く', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: ProposalBannerLayout(
            message: const Text('提案'),
            actions: [
              TextButton(onPressed: () {}, child: const Text('断る')),
              FilledButton(
                style: proposalAcceptButtonStyle(),
                onPressed: () {},
                child: const Text('同意'),
              ),
            ],
          ),
        ),
      ),
    );
    expect(accentSurface(), findsOneWidget);
    expect(textColor(tester, '提案'), Colors.white);
    expect(textColor(tester, '断る'), Colors.white);
    expect(textColor(tester, '同意'), Colors.white);
  });

  testWidgets('承認待ちなどの簡素なバナーも、同じ色の付け方', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Builder(
            builder: (context) =>
                plainBannerSurface(context, child: const Text('承認待ち')),
          ),
        ),
      ),
    );
    expect(accentSurface(), findsOneWidget);
    expect(textColor(tester, '承認待ち'), Colors.white);
  });
}
