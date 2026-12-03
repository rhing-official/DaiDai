import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/features/chat/custom_emoji_popup.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/models/standard_emoji.dart';
import 'package:daidai/providers/group_emoji_providers.dart';
import 'package:daidai/widgets/linkified_text.dart';

Widget _wrap(Widget child) => ProviderScope(
  overrides: [
    emojiUrlProvider.overrideWith((ref, path) async => ''),
    initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
  ],
  child: MaterialApp(home: Scaffold(body: child)),
);

void main() {
  testWidgets('広場のカスタム絵文字のタップで、名前とパスが渡る', (tester) async {
    String? gotName;
    String? gotPath;
    await tester.pumpWidget(
      _wrap(
        LinkifiedText(
          'こんにちは :smile_x: です',
          style: const TextStyle(),
          linkColor: Colors.blue,
          customEmojis: const {'smile_x': 'groupEmojis/g1/e1.png'},
          onTapCustomEmoji: (name, path) {
            gotName = name;
            gotPath = path;
          },
        ),
      ),
    );
    await tester.tap(find.byType(GestureDetector).first);
    expect(gotName, 'smile_x');
    expect(gotPath, 'groupEmojis/g1/e1.png');
  });

  testWidgets('同梱の標準の絵文字は、タップの対象にならない', (tester) async {
    var called = false;
    await tester.pumpWidget(
      _wrap(
        LinkifiedText(
          ':smile_b:',
          style: const TextStyle(),
          linkColor: Colors.blue,
          customEmojis: {'smile_b': '${kBuiltinEmojiPrefix}smile'},
          onTapCustomEmoji: (_, _) => called = true,
        ),
      ),
    );
    expect(find.byType(GestureDetector), findsNothing);
    expect(called, isFalse);
  });

  testWidgets('ポップアップは、onInsertが有る時だけボタンを出す', (tester) async {
    var inserted = false;
    await tester.pumpWidget(
      _wrap(
        CustomEmojiPopup(name: 'a', path: 'p', onInsert: () => inserted = true),
      ),
    );
    expect(find.byType(FilledButton), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    expect(inserted, isTrue);

    await tester.pumpWidget(
      _wrap(const CustomEmojiPopup(name: 'a', path: 'p')),
    );
    expect(find.byType(FilledButton), findsNothing);
  });
}
