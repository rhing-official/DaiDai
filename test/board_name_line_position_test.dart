import 'package:daidai/features/board/boards_popup.dart';
import 'package:daidai/features/chat/chat_name_line.dart';
import 'package:daidai/features/chat/chat_screen.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/app_user.dart';
import 'package:daidai/models/board.dart';
import 'package:daidai/models/chat_layout_style.dart';
import 'package:daidai/models/message.dart';
import 'package:daidai/models/message_time_format.dart';
import 'package:daidai/models/send_key_mode.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/chat_layout_style_provider.dart';
import 'package:daidai/providers/group_providers.dart';
import 'package:daidai/providers/message_time_format_provider.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/providers/send_key_mode_provider.dart';
import 'package:daidai/providers/user_providers.dart';
import 'package:daidai/models/sticker.dart';
import 'package:daidai/models/sticker_role.dart';
import 'package:daidai/repositories/board_repository.dart';
import 'package:daidai/repositories/sticker_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo implements BoardRepository {
  @override
  Stream<List<Message>> watchReplies({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String cardId,
  }) => Stream.value(const []);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Stickers implements StickerRepository {
  @override
  Stream<List<StickerRole>> watchRoles() => const Stream.empty();

  @override
  Stream<List<StickerPack>> watchOwnedPacks(String userId) =>
      const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _members = ['u1', 'u2'];

// 回帰テスト（2026-12-08）: 人数とアイコンは、寄合・お触れと談論で、同じ高さに出す。
void main() {
  Future<(double, double)> measure(
    WidgetTester tester,
    Widget home, {
    int members = 2,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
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
          boardRepositoryProvider.overrideWithValue(_Repo()),
          stickerRepositoryProvider.overrideWithValue(_Stickers()),
          watchedUserProvider.overrideWith((ref, id) => Stream.value(null)),
          watchedGroupProvider.overrideWith((ref, id) => Stream.value(null)),
        ],
        child: MaterialApp(home: home),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final line = find.byType(ChatNameLine);
    expect(line, findsOneWidget);
    final count = find.descendant(
      of: line,
      matching: find.textContaining('$members)'),
    );
    return (tester.getCenter(line).dy, tester.getRect(count).top);
  }

  testWidgets('収納している間は、行き先の人数を出す', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await measure(
      tester,
      Scaffold(
        body: BoardCardView(
          board: const Board(
            boardId: 'b1',
            parentId: 'g1',
            name: 'b',
            isPrivate: false,
            memberIds: _members,
            columns: [BoardColumn(id: 'c1', name: 'c')],
            createdBy: 'u1',
          ),
          card: const BoardCard(
            cardId: 'k1',
            boardId: 'b1',
            title: 'a',
            columnId: 'c1',
            order: 1,
            createdBy: 'u1',
          ),
          isDm: false,
          currentUser: const AppUser(userId: 'u1', rhingSeed: 'u1'),
          canManage: true,
          panelOpen: true,
          onTogglePanel: () {},
          leaving: true,
          leavingMemberIds: const ['u1', 'u2', 'u3'],
        ),
      ),
      members: 3,
    );
  });

  for (final size in const [Size(412, 868), Size(1200, 800)]) {
    for (final top in const [0.0, 40.0]) {
      testWidgets(
        '人数の高さが寄合と同じ（幅${size.width.toInt()}・上の余白${top.toInt()}）',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          tester.view.padding = FakeViewPadding(top: top);
          addTearDown(tester.view.reset);

          final room = await measure(
            tester,
            ChatScreen(
              title: 'a',
              currentUserId: 'u1',
              isDm: false,
              nameLine: const ChatNameLineData(
                name: 'a',
                memberIds: _members,
                conversationId: 'g1',
              ),
              messagesStream: Stream.value(const []),
              onSend:
                  (
                    content, {
                    silent = false,
                    replyTo,
                    mentions = MessageMentions.none,
                    sendAt,
                  }) async {},
            ),
          );
          // 狭い画面の談論は、全画面のルートが`SafeArea`で包む。広い画面は、そのまま置く。
          final card = BoardCardView(
            board: const Board(
              boardId: 'b1',
              parentId: 'g1',
              name: 'b',
              isPrivate: false,
              memberIds: _members,
              columns: [BoardColumn(id: 'c1', name: 'c')],
              createdBy: 'u1',
            ),
            card: const BoardCard(
              cardId: 'k1',
              boardId: 'b1',
              title: 'a',
              columnId: 'c1',
              order: 1,
              createdBy: 'u1',
            ),
            isDm: false,
            currentUser: const AppUser(userId: 'u1', rhingSeed: 'u1'),
            canManage: true,
            panelOpen: true,
            onTogglePanel: () {},
          );
          final board = await measure(
            tester,
            Scaffold(body: size.width < 600 ? SafeArea(child: card) : card),
          );
          expect(board.$1, room.$1, reason: '行の中心');
          expect(board.$2, room.$2, reason: '人数の文字の上端');
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.linux,
          TargetPlatform.android,
        }),
      );
    }
  }
}
