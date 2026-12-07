import 'dart:async';

import 'package:daidai/features/board/boards_popup.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/app_user.dart';
import 'package:daidai/models/board.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/repositories/board_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _board = Board(
  boardId: 'b1',
  parentId: 'g1',
  name: '談論',
  isPrivate: false,
  memberIds: ['u1'],
  columns: [BoardColumn(id: 'c1', name: '未着手')],
  createdBy: 'u1',
);

/// [answer]がfalseの間は、何も届かない購読を返す。
class _Repo implements BoardRepository {
  bool answer = true;

  Stream<T> _stream<T>(T value) =>
      answer ? Stream.value(value) : StreamController<T>().stream;

  @override
  Stream<List<Board>> watchBoards({
    required bool isDm,
    required String parentId,
    required String userId,
  }) => _stream(const [_board]);

  @override
  Stream<List<BoardCard>> watchCards({
    required bool isDm,
    required String parentId,
    required String boardId,
  }) => _stream(const [
    BoardCard(
      cardId: 'k1',
      boardId: 'b1',
      title: 'aaa',
      columnId: 'c1',
      order: 1,
      createdBy: 'u1',
    ),
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// 一度開いた談論は、開き直した時に、届くのを待たずに前の内容を出す（2026-12-08）。
void main() {
  testWidgets('開き直すと、読み込み表示を出さない', (tester) async {
    final repo = _Repo();
    Widget app(bool open) => ProviderScope(
      overrides: [
        initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
        boardRepositoryProvider.overrideWithValue(repo),
        initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: open
                ? BoardPaneHost(
                    boardId: 'b1',
                    isDm: false,
                    parentId: 'g1',
                    currentUser: const AppUser(userId: 'u1', rhingSeed: 'u1'),
                    canManage: false,
                    allMemberIds: const ['u1'],
                    onGone: () {},
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );

    await tester.pumpWidget(app(true));
    await tester.pumpAndSettle();
    expect(find.text('aaa'), findsOneWidget);

    await tester.pumpWidget(app(false));
    repo.answer = false;
    await tester.pumpWidget(app(true));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('aaa'), findsOneWidget);
  });
}
