import 'package:daidai/features/board/boards_popup.dart';
import 'package:daidai/l10n/board_strings.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/board.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/widgets/gekiga/gekiga_rect_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 談論を開くと、まず看板（状態ごとの区画とカードの縦の一覧）を出す（2026-12-06）。
// カードを開いていなくても描画でき、右端に「＋」とハンバーガーが並び、状態の三点リーダが出る。
void main() {
  const board = Board(
    boardId: 'b1',
    parentId: 'g1',
    name: '談論',
    isPrivate: false,
    memberIds: ['u1'],
    columns: [
      BoardColumn(id: 'c1', name: '未着手'),
      BoardColumn(id: 'c2', name: '進行中'),
    ],
    createdBy: 'u1',
  );
  const cards = [
    BoardCard(
      cardId: 'k1',
      boardId: 'b1',
      title: 'aaa',
      columnId: 'c1',
      order: 1,
      createdBy: 'u1',
    ),
    BoardCard(
      cardId: 'k2',
      boardId: 'b1',
      title: 'bbb',
      columnId: 'c2',
      order: 1,
      createdBy: 'u1',
    ),
  ];

  Widget host({
    required bool canManage,
    List<String>? log,
    AppUiStyle style = AppUiStyle.flat,
  }) => ProviderScope(
    overrides: [initialAppUiStyleProvider.overrideWithValue(style)],
    child: MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 300,
          child: BoardStatusPanel(
            board: board,
            cards: cards,
            selectedCardId: null,
            openedColumnId: null,
            canManage: canManage,
            s: BoardStrings.japanese,
            onOpenCard: (c) => log?.add('open:${c.cardId}'),
            onAddCard: (_) {},
            onMove: (_, _, _) {},
            onColumnAction: (_, _) {},
            onAddColumn: canManage ? () => log?.add('addColumn') : null,
            menuButton: canManage ? const Icon(Icons.menu) : null,
          ),
        ),
      ),
    ),
  );

  testWidgets('カードを開いていなくても、全ての状態が展開されて、カードが並ぶ', (tester) async {
    await tester.pumpWidget(host(canManage: true));
    await tester.pumpAndSettle();
    expect(find.textContaining('未着手'), findsOneWidget);
    expect(find.textContaining('進行中'), findsOneWidget);
    expect(find.text('aaa'), findsOneWidget);
    expect(find.text('bbb'), findsOneWidget);
  });

  testWidgets('権限が有れば、右端に「＋」とハンバーガー、状態ごとに三点リーダが出る', (tester) async {
    await tester.pumpWidget(host(canManage: true));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.menu), findsOneWidget);
    expect(find.byIcon(Icons.more_vert), findsNWidgets(2));
    expect(find.text('看板へ戻る'), findsNothing);
  });

  testWidgets('権限が無ければ、「＋」・ハンバーガー・三点リーダは出ない', (tester) async {
    await tester.pumpWidget(host(canManage: false));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.menu), findsNothing);
    expect(find.byIcon(Icons.more_vert), findsNothing);
  });

  testWidgets('カードを押すと、開く通知が出る', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(host(canManage: false, log: log));
    await tester.pumpAndSettle();
    await tester.tap(find.text('aaa'));
    expect(log, ['open:k1']);
  });

  // 劇画の枠は箱の内側へ約8.6px食い込む。カードがその枠に触れて重ならない（2026-12-12）。
  testWidgets('劇画: カードの端が、状態の箱の枠の太さより内側から始まる', (tester) async {
    await tester.pumpWidget(host(canManage: false, style: AppUiStyle.gekiga));
    await tester.pumpAndSettle();
    final box = tester.getRect(find.byType(GekigaRectBox).first);
    final card = tester.getRect(
      find
          .ancestor(of: find.text('aaa'), matching: find.byType(Container))
          .first,
    );
    // 枠（約8.6px）の内側に、さらに余白が残る。
    expect(card.left - box.left, greaterThan(8.6 + 4));
    expect(box.right - card.right, greaterThan(8.6 + 4));
  });
}
