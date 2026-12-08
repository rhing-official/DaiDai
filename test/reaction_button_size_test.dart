import 'dart:async';

import 'package:daidai/features/chat/chat_screen.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/chat_layout_style.dart';
import 'package:daidai/models/message.dart';
import 'package:daidai/models/message_time_format.dart';
import 'package:daidai/models/send_key_mode.dart';
import 'package:daidai/models/sticker.dart';
import 'package:daidai/models/sticker_role.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/chat_layout_style_provider.dart';
import 'package:daidai/providers/group_providers.dart';
import 'package:daidai/providers/message_time_format_provider.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/providers/send_key_mode_provider.dart';
import 'package:daidai/providers/user_providers.dart';
import 'package:daidai/repositories/sticker_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Stickers implements StickerRepository {
  @override
  Stream<List<StickerRole>> watchRoles() => const Stream.empty();

  @override
  Stream<List<StickerPack>> watchOwnedPacks(String userId) =>
      const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Message _message(
  String id,
  String content,
  int minute, [
  Map<String, List<String>> reactions = const {
    'u1': ['😢', '👍'],
    'u2': ['😢'],
  },
]) => Message(
  messageId: id,
  conversationId: 'r',
  conversationType: 'room',
  senderId: 'u1',
  content: content,
  contentType: 'text',
  sentAt: Timestamp.fromDate(DateTime(2026, 12, 8, 10, minute)),
  reactions: reactions,
);

// 回帰テスト（2026-12-08）: リアクションの絵文字のチップと＋ボタンは、同じ大きさにする。
void main() {
  testWidgets('人数の出入りで、チップの幅が滑らかに伸び縮みする', (tester) async {
    final messages = StreamController<List<Message>>();
    addTearDown(messages.close);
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
          initialAccentColorProvider.overrideWithValue(Colors.orange),
          stickerRepositoryProvider.overrideWithValue(_Stickers()),
          watchedUserProvider.overrideWith((ref, id) => Stream.value(null)),
          watchedGroupProvider.overrideWith((ref, id) => Stream.value(null)),
        ],
        child: MaterialApp(
          home: ChatScreen(
            title: 'a',
            currentUserId: 'u1',
            isDm: false,
            messagesStream: messages.stream,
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
    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    double width() =>
        tester.getSize(find.byKey(const ValueKey('reaction-chip-👍'))).width;

    List<Message> reactedBy(List<String> users) => [
      _message('m', '本文', 1, {
        for (final user in users) user: ['👍'],
      }),
    ];

    messages.add(reactedBy(['u1']));
    await settle();
    final one = width();

    messages.add(reactedBy(['u1', 'u2']));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final growing = width();
    await settle();
    final two = width();
    expect(growing, greaterThan(one));
    expect(growing, lessThan(two));

    messages.add(reactedBy(['u1']));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    // 消える間も、数字は残っている。
    expect(find.text('2'), findsOneWidget);
    expect(width(), lessThan(two));
    expect(width(), greaterThan(one));
    await settle();
    expect(find.text('2'), findsNothing);
    expect(width(), one);
  });

  for (final style in AppUiStyle.values) {
    testWidgets('チップと＋ボタンの大きさが揃う（${style.name}）', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialSendKeyModeProvider.overrideWithValue(
              SendKeyMode.enterToSend,
            ),
            initialMessageTimeFormatProvider.overrideWithValue(
              MessageTimeFormat.h24,
            ),
            initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
            initialChatLayoutStyleProvider.overrideWithValue(
              ChatLayoutStyle.sideBySide,
            ),
            initialAppUiStyleProvider.overrideWithValue(style),
            initialAccentColorProvider.overrideWithValue(Colors.orange),
            stickerRepositoryProvider.overrideWithValue(_Stickers()),
            watchedUserProvider.overrideWith((ref, id) => Stream.value(null)),
            watchedGroupProvider.overrideWith((ref, id) => Stream.value(null)),
          ],
          child: MaterialApp(
            home: ChatScreen(
              title: 'a',
              currentUserId: 'u1',
              isDm: false,
              messagesStream: Stream.value([_message('m', '本文', 1)]),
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
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      Size size(String key) => tester.getSize(find.byKey(ValueKey(key)));
      final add = size('reaction-add');
      final one = size('reaction-chip-👍');
      final two = size('reaction-chip-😢');
      expect(add, const Size(36, 24));
      expect(two.height, add.height);
      // テストの字体は絵文字の幅が実機と違う為、1つの絵文字の幅は高さだけを比べる。
      expect(one.height, add.height);
      expect(two.width, greaterThanOrEqualTo(add.width));
      expect(tester.takeException(), isNull);
    });
  }
}
