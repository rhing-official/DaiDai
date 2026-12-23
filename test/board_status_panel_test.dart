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
    List<BoardCard> cardList = cards,
  }) => ProviderScope(
    overrides: [initialAppUiStyleProvider.overrideWithValue(style)],
    child: MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 300,
          child: BoardStatusPanel(
            board: board,
            cards: cardList,
            selectedCardId: null,
            openedColumnId: null,
            canManage: canManage,
            s: BoardStrings.japanese,
            onOpenCard: (c) => log?.add('open:${c.cardId}'),
            onAddCard: (_) {},
            onMove: (card, column, index) =>
                log?.add('move:${card.cardId}:$column:$index'),
            onColumnAction: (_, _) {},
            onReorderColumns: (columns) =>
                log?.add('columns:${columns.map((c) => c.id).join(',')}'),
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

  // 同じ状態に3枚並べる（並び替えの確認用）。
  const three = [
    ...cards,
    BoardCard(
      cardId: 'k3',
      boardId: 'b1',
      title: 'ccc',
      columnId: 'c1',
      order: 2,
      createdBy: 'u1',
    ),
    BoardCard(
      cardId: 'k4',
      boardId: 'b1',
      title: 'ddd',
      columnId: 'c1',
      order: 3,
      createdBy: 'u1',
    ),
  ];

  final line = find.byKey(const ValueKey('board-drop-line'));

  // カードの面の矩形（線の隙間の判定と同じ、下余白を除いた箱）。
  Rect cardRect(WidgetTester tester, String title) => tester.getRect(
    find.ancestor(of: find.text(title), matching: find.byType(Opacity)).first,
  );

  Finder handleOf(String text) => find.descendant(
    of: find.ancestor(of: find.text(text), matching: find.byType(Row)).first,
    matching: find.byIcon(Icons.drag_indicator),
  );

  /// ドラッグボタンを押して[to]まで引く。ドラッグの最初の更新は、押し始めの座標を返すので、
  /// 実際の指と同じように、少し動かしてから行き先へ動かす。
  Future<TestGesture> dragTo(
    WidgetTester tester,
    String handleText,
    Offset to,
  ) async {
    final gesture = await tester.startGesture(
      tester.getCenter(handleOf(handleText)),
    );
    await tester.pump();
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveTo(to);
    await tester.pump();
    return gesture;
  }

  testWidgets('ドラッグボタンは、カードには常に、状態の箱には権限が有る時だけ出る', (tester) async {
    await tester.pumpWidget(host(canManage: true));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.drag_indicator), findsNWidgets(4));
    await tester.pumpWidget(host(canManage: false));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.drag_indicator), findsNWidgets(2));
  });

  testWidgets('カードの本体を長押しして引いても、動かない', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(host(canManage: true, log: log, cardList: three));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('aaa')),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveBy(const Offset(0, 100));
    await tester.pump();
    expect(line, findsNothing);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(log.where((e) => e.startsWith('move:')), isEmpty);
  });

  testWidgets('ドラッグ中は、落とす隙間にアクセントカラーの線が出て、そこへ入る', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(host(canManage: true, log: log, cardList: three));
    await tester.pumpAndSettle();
    final second = cardRect(tester, 'ccc');
    final third = cardRect(tester, 'ddd');
    final gesture = await dragTo(
      tester,
      'aaa',
      third.center - const Offset(0, 4),
    );
    expect(line, findsOneWidget);
    expect(
      tester.getRect(line).center.dy,
      moreOrLessEquals((second.bottom + third.top) / 2),
    );
    expect(tester.getRect(line).left, moreOrLessEquals(second.left));
    final color = tester
        .widget<ColoredBox>(
          find.descendant(of: line, matching: find.byType(ColoredBox)),
        )
        .color;
    expect(color, Theme.of(tester.element(line)).colorScheme.primary);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(line, findsNothing);
    // 自分を除いた並び（ccc・ddd）の1番目。
    expect(log, ['move:k1:c1:1']);
  });

  testWidgets('元の位置と看板の外で離しても、何もしない', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(host(canManage: true, log: log, cardList: three));
    await tester.pumpAndSettle();
    for (final to in [
      cardRect(tester, 'aaa').center + const Offset(0, 2),
      const Offset(600, 300),
    ]) {
      final gesture = await dragTo(tester, 'aaa', to);
      await gesture.up();
      await tester.pumpAndSettle();
    }
    expect(log, isEmpty);
  });

  testWidgets('別の状態の見出しの下の方へ落とすと、その状態へ移る', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(host(canManage: true, log: log));
    await tester.pumpAndSettle();
    final gesture = await dragTo(
      tester,
      'aaa',
      cardRect(tester, 'bbb').center + const Offset(0, 5),
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(log, ['move:k1:c2:1']);
  });

  testWidgets('状態の箱を下へ引くと、線が出て、並びが入れ替わる', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(host(canManage: true, log: log));
    await tester.pumpAndSettle();
    final bottom = tester.getCenter(find.text('bbb'));
    final gesture = await dragTo(
      tester,
      '未着手  1',
      bottom + const Offset(0, 60),
    );
    expect(line, findsOneWidget);
    expect(tester.getRect(line).center.dy, greaterThan(bottom.dy));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(log, ['columns:c2,c1']);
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
