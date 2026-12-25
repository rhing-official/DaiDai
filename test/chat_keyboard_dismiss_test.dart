import 'package:daidai/features/chat/chat_screen.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/chat_layout_style.dart';
import 'package:daidai/models/message.dart';
import 'package:daidai/models/message_time_format.dart';
import 'package:daidai/models/send_key_mode.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/chat_layout_style_provider.dart';
import 'package:daidai/providers/message_time_format_provider.dart';
import 'package:daidai/providers/send_key_mode_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 実際のメッセージ画面で、本文の部品がタップを横取りせず、キーボードが閉じることの確認。
void main() {
  testWidgets('縦画面で本文の吹き出しをタップすると、入力欄のフォーカスが外れる', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialSendKeyModeProvider.overrideWithValue(SendKeyMode.enterToSend),
          initialMessageTimeFormatProvider.overrideWithValue(
            MessageTimeFormat.h24,
          ),
          initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
          initialChatLayoutStyleProvider.overrideWithValue(
            ChatLayoutStyle.sideBySide,
          ),
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
        ],
        child: MaterialApp(
          home: ChatScreen(
            title: 'test',
            currentUserId: 'u1',
            isDm: true,
            messagesStream: Stream.value([
              Message(
                messageId: 'm1',
                conversationId: 'c1',
                conversationType: 'dm',
                senderId: 'u1',
                content: 'こんにちは',
                contentType: 'text',
              ),
            ]),
            onSend:
                (
                  content, {
                  silent = false,
                  replyTo,
                  mentions = MessageMentions.none,
                  sendAt,
                }) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final field = find.byType(TextField);
    bool focused() => tester.widget<TextField>(field).focusNode!.hasFocus;
    await tester.tap(field);
    await tester.pumpAndSettle();
    expect(focused(), isTrue);

    await tester.tap(find.textContaining('こんにちは', findRichText: true).first);
    await tester.pumpAndSettle();
    expect(focused(), isFalse);
  });
}
