import 'dart:async';

import 'package:daidai/features/chat/chat_screen.dart';
import 'package:daidai/widgets/chat_edge_fade.dart';
import 'package:daidai/widgets/keyboard_stable_body.dart';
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
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

// 回帰テスト（2026-12-07）: `extendBodyBehindAppBar`の本体の中の`MediaQuery`は、上の余白が
// 上部バー全体の高さになる。そこへ上部バーの高さをもう一度足して、一覧の上端が、
// 上部バーより大きく下で切れていた。
void main() {
  for (final size in const [Size(412, 868), Size(1200, 800)]) {
    testWidgets('一覧の上端は、上部バーの下端に揃う（幅${size.width.toInt()}）', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 40);
      addTearDown(tester.view.reset);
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
                  conversationId: 'c',
                  conversationType: 'dm',
                  senderId: 'u1',
                  content: 'a',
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
      final barBottom = tester.getBottomLeft(find.byType(AppBar)).dy;
      expect(
        tester.widget<ChatEdgeFade>(find.byType(ChatEdgeFade)).topClear,
        barBottom,
        reason: '薄くする範囲',
      );
      final list = tester.widget<ScrollablePositionedList>(
        find.byType(ScrollablePositionedList),
      );
      expect(list.padding!.resolve(TextDirection.ltr).top, 12 + barBottom);
      expect(
        tester
            .widget<KeyboardStableBody>(find.byType(KeyboardStableBody))
            .topClip,
        0,
        reason: 'キーボード表示中も、上部バーの裏を切り取らない',
      );
    });
  }
}
