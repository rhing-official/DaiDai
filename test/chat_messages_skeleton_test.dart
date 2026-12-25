import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:daidai/features/chat/chat_screen.dart';
import 'package:daidai/features/yokocho/yokocho_skeleton.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/chat_layout_style.dart';
import 'package:daidai/models/message.dart';
import 'package:daidai/models/message_time_format.dart';
import 'package:daidai/models/send_key_mode.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/chat_layout_style_provider.dart';
import 'package:daidai/providers/message_time_format_provider.dart';
import 'package:daidai/providers/send_key_mode_provider.dart';
import 'package:daidai/widgets/skeleton_shape.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 読み込み中の骨組み（2026-12-25）。吹き出しとアイコンの塊が、同じ中身の本物の行と
// 同じ位置・大きさになることを確かめる。
Widget _app(
  Stream<List<Message>> stream,
  AppUiStyle style,
  ChatLayoutStyle layout,
  bool isDm,
) => ProviderScope(
  overrides: [
    initialSendKeyModeProvider.overrideWithValue(SendKeyMode.enterToSend),
    initialMessageTimeFormatProvider.overrideWithValue(MessageTimeFormat.h24),
    initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
    initialChatLayoutStyleProvider.overrideWithValue(layout),
    initialAppUiStyleProvider.overrideWithValue(style),
    initialAccentColorProvider.overrideWithValue(const Color(0xFF3D2EE0)),
  ],
  child: MaterialApp(
    home: ChatScreen(
      title: 'test',
      currentUserId: 'me',
      isDm: isDm,
      messagesStream: stream,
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
);

/// 下から順の、塊の矩形。
List<Rect> _shapes(WidgetTester tester) {
  final finder = find.byType(SkeletonShape, skipOffstage: false);
  return [
    for (var i = 0; i < finder.evaluate().length; i++)
      tester.getRect(finder.at(i)),
  ]..sort((a, b) => b.bottom.compareTo(a.bottom));
}

void main() {
  testWidgets('少し待ってから、骨組みを出し、届いたら消す', (tester) async {
    final controller = StreamController<List<Message>>();
    addTearDown(controller.close);
    await tester.pumpWidget(
      _app(
        controller.stream,
        AppUiStyle.flat,
        ChatLayoutStyle.sideBySide,
        true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(TypedSkeletonBlock), findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(find.byType(TypedSkeletonBlock), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    final barBottom = tester.getBottomLeft(find.byType(AppBar)).dy;
    final clip = find
        .ancestor(
          of: find.byType(TypedSkeletonBlock).first,
          matching: find.byType(ClipRect),
        )
        .first;
    expect(tester.getTopLeft(clip).dy, barBottom);
    controller.add(const []);
    await tester.pump();
    await tester.pump();
    expect(find.byType(TypedSkeletonBlock), findsNothing);
  });

  for (final style in AppUiStyle.values) {
    for (final (layout, isDm, width) in const [
      (ChatLayoutStyle.sideBySide, true, 412.0),
      (ChatLayoutStyle.sideBySide, false, 1200.0),
      (ChatLayoutStyle.allLeft, true, 412.0),
    ]) {
      testWidgets('塊は本物の行と同じ位置: ${style.name} ${layout.name} isDm=$isDm', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final controller = StreamController<List<Message>>();
        addTearDown(controller.close);
        await tester.pumpWidget(_app(controller.stream, style, layout, isDm));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 100));
        final skeleton = _shapes(tester);
        controller.add([
          for (var i = 0; i < 5; i++)
            () {
              final (:message, :isMine) = chatSkeletonMessage(i);
              return Message(
                messageId: message.messageId,
                conversationId: 'c',
                conversationType: 'dm',
                senderId: isMine ? 'me' : message.senderId,
                botName: message.botName,
                content: message.content,
                contentType: 'text',
                sentAt: Timestamp.fromDate(DateTime(2000)),
              );
            }(),
        ]);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        final real = _shapes(tester);
        expect(tester.takeException(), isNull);
        expect(real, isNotEmpty);
        for (var i = 0; i < 4; i++) {
          final a = skeleton[i], b = real[i];
          for (final (x, y) in [
            (a.left, b.left),
            (a.top, b.top),
            (a.right, b.right),
            (a.bottom, b.bottom),
          ]) {
            expect(x, moreOrLessEquals(y, epsilon: 0.5), reason: '$i: $a / $b');
          }
        }
      });
    }
  }
}
