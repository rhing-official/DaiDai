import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/features/chat/call_presence_mark.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/conversation_call_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  _roomMarkTest();
  testWidgets('badgeは白い丸に黒いアイコン・人数で出る', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
          conversationCallsProvider('g1').overrideWith(
            (ref) => const [
              ConversationCallPresence(
                users: [
                  CallPresenceUser(userId: 'a', rhingSeed: 'a'),
                  CallPresenceUser(userId: 'b', rhingSeed: 'b'),
                ],
                isVideo: false,
                isMine: false,
              ),
            ],
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: CallPresenceMark(
              conversationId: 'g1',
              color: Colors.red,
              badge: true,
            ),
          ),
        ),
      ),
    );
    final icon = tester.widget<Icon>(find.byIcon(Icons.call));
    expect(icon.color, Colors.black);
    expect(find.text('2'), findsOneWidget);
    final decoration =
        tester.widget<DecoratedBox>(find.byType(DecoratedBox).first).decoration
            as ShapeDecoration;
    expect(decoration.color, Colors.white);
  });
}

// 通話は寄合ごとに別々に同時進行できる（2026-12-06）。寄合を指定した標は、その寄合の通話だけを出す。
void _roomMarkTest() {
  testWidgets('寄合ごとの標は、その寄合の通話の人数だけを出す', (tester) async {
    Widget mark(String roomId) => CallPresenceMark(
      conversationId: 'g1',
      roomId: roomId,
      color: Colors.red,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
          conversationCallsProvider('g1').overrideWith(
            (ref) => const [
              ConversationCallPresence(
                users: [CallPresenceUser(userId: 'a', rhingSeed: 'a')],
                isVideo: false,
                isMine: false,
                roomId: 'r1',
              ),
              ConversationCallPresence(
                users: [
                  CallPresenceUser(userId: 'b', rhingSeed: 'b'),
                  CallPresenceUser(userId: 'c', rhingSeed: 'c'),
                  CallPresenceUser(userId: 'd', rhingSeed: 'd'),
                ],
                isVideo: true,
                isMine: false,
                roomId: 'r2',
              ),
            ],
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Column(children: [mark('r1'), mark('r2'), mark('r3')]),
          ),
        ),
      ),
    );
    expect(find.text('1'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.byIcon(Icons.videocam), findsOneWidget);
    expect(find.byIcon(Icons.call), findsOneWidget);
  });
}
