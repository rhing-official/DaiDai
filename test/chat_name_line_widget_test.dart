import 'package:daidai/features/chat/chat_name_line.dart';
import 'package:daidai/features/chat/chat_screen.dart' show MemberAvatar;
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/group.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/models/app_user.dart';
import 'package:daidai/providers/group_providers.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/repositories/user_repository.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:daidai/providers/user_providers.dart';
import 'package:daidai/widgets/pane_visibility.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 画面に出ている文字をつなげたもの。数を送る間は、文字が分かれる。
List<String> texts(WidgetTester tester) => [
  for (final t in tester.widgetList<Text>(find.byType(Text))) t.data ?? '',
];

class _Users implements UserRepository {
  final requested = <String>[];

  @override
  Future<AppUser?> getUser(String userId) async {
    requested.add(userId);
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Me implements User {
  @override
  String get uid => 'me';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(resetNameLineCarry);

  testWidgets('メンバーの一覧は大きく出し、押すとその人のプロフィールを開く', (tester) async {
    final users = _Users();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
          watchedUserProvider.overrideWith((ref, id) => Stream.value(null)),
          authStateProvider.overrideWith((ref) => Stream.value(_Me())),
          userRepositoryProvider.overrideWithValue(users),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 28,
              child: ChatNameLine(
                data: ChatNameLineData(
                  name: 'n',
                  memberIds: ['a'],
                  conversationId: 'c',
                  ownerFirst: false,
                ),
                color: Colors.black,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('n (1)'));
    await tester.pumpAndSettle();
    final avatar = find.descendant(
      of: find.byType(ListTile),
      matching: find.byType(MemberAvatar),
    );
    expect(tester.getSize(avatar), const Size(44, 44));
    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();
    expect(users.requested, ['me', 'a']);
  });

  Widget line(
    int members, {
    String conversationId = 'c',
    bool visible = true,
  }) => PaneVisibility(
    visible: visible,
    child: SizedBox(
      width: 400,
      height: 28,
      child: ChatNameLine(
        data: ChatNameLineData(
          name: 'n',
          memberIds: [for (var i = 0; i < members; i++) '$conversationId$i'],
          conversationId: conversationId,
          ownerFirst: false,
        ),
        color: Colors.black,
      ),
    ),
  );

  Widget app(List<Widget> children) => ProviderScope(
    overrides: [
      initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
      watchedUserProvider.overrideWith((ref, id) => Stream.value(null)),
    ],
    child: MaterialApp(
      home: Scaffold(body: Column(children: children)),
    ),
  );

  testWidgets('人数は、途中の数を順に送って変わる', (tester) async {
    await tester.pumpWidget(app([line(2)]));
    await tester.pumpAndSettle();
    await tester.pumpWidget(app([line(7)]));
    await tester.pump();
    final seen = <String>{};
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 15));
      seen.addAll(texts(tester));
    }
    expect(seen, containsAll(['3', '4', '5', '6']));
    await tester.pumpAndSettle();
    expect(find.text('n (7)'), findsOneWidget);
  });

  testWidgets('動きの途中で画面が切り替わっても、途中の数から続ける', (tester) async {
    Widget keyed(String key, int members) =>
        app([KeyedSubtree(key: ValueKey(key), child: line(members))]);
    await tester.pumpWidget(keyed('board', 2));
    await tester.pumpAndSettle();
    await tester.pumpWidget(keyed('board', 12));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    await tester.pumpWidget(keyed('room', 12));
    await tester.pump();
    // 終わりの値へ飛ばず、途中の数のまま。
    expect(find.text('n (12)'), findsNothing);
    expect(texts(tester).any(['6', '7', '8', '9'].contains), isTrue);
    // 残りの時間だけで終わる。
    await tester.pump(const Duration(milliseconds: 240));
    await tester.pump();
    expect(find.text('n (12)'), findsOneWidget);
  });

  testWidgets('人数の無い語らいへ移るとアイコンは転がって消え、戻ると数が下から現れる', (tester) async {
    const empty = SizedBox(
      width: 400,
      height: 28,
      child: ChatNameLine(
        data: ChatNameLineData(
          memberIds: [],
          conversationId: 'dm',
          showCount: false,
          ownerFirst: false,
        ),
        color: Colors.black,
        showName: false,
      ),
    );
    Widget keyed(String key, Widget child) =>
        app([KeyedSubtree(key: ValueKey(key), child: child)]);
    await tester.pumpWidget(keyed('g', line(3)));
    await tester.pumpAndSettle();
    await tester.pumpWidget(keyed('dm', empty));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(MemberAvatar), findsNWidgets(3));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();

    await tester.pumpWidget(keyed('g2', line(3)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    // 前の数を経由せず、新しい数が現れる途中。
    expect(texts(tester), contains('3'));
    expect(find.text('n (3)'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('n (3)'), findsOneWidget);
  });

  testWidgets('残してある別の語らいを見せ直すと、直前の数から動く', (tester) async {
    Widget both(bool second) => app([
      line(2, conversationId: 'a', visible: !second),
      line(7, conversationId: 'b', visible: second),
    ]);
    await tester.pumpWidget(both(true));
    await tester.pumpAndSettle();
    await tester.pumpWidget(both(false));
    await tester.pumpAndSettle();
    await tester.pumpWidget(both(true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 225));
    // 2と7の途中の数が出ている。
    expect(texts(tester).any(['3', '4', '5', '6'].contains), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('n (7)'), findsOneWidget);
  });

  testWidgets('縦画面で別の語らいへ移ると、前の数を経由せずに現れる', (tester) async {
    tester.view.physicalSize = const Size(500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app([line(2, conversationId: 'a')]));
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      app([
        KeyedSubtree(
          key: UniqueKey(),
          child: line(7, conversationId: 'b'),
        ),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(texts(tester), contains('7'));
    expect(texts(tester).any(['2', '3', '4', '5', '6'].contains), isFalse);
    // 前の語らいのアイコンは残さず、新しい7人が左から入ってくる。
    expect(find.byType(MemberAvatar), findsNWidgets(7));
    await tester.pumpAndSettle();
    expect(find.text('n (7)'), findsOneWidget);
  });

  testWidgets('縦画面では、同じ語らいへ入り直しても、毎回現れる', (tester) async {
    tester.view.physicalSize = const Size(500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app([line(7, conversationId: 'a')]));
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      app([
        KeyedSubtree(
          key: UniqueKey(),
          child: line(7, conversationId: 'a'),
        ),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // 動かず7のままではなく、数字が下から入る途中の状態になる。
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(find.text('n (7)'), findsOneWidget);
  });

  Future<void> pump(
    WidgetTester tester,
    double width,
    String name, {
    Group? group,
    bool pending = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
          watchedUserProvider.overrideWith((ref, id) => Stream.value(null)),
          watchedGroupProvider.overrideWith((ref, id) => Stream.value(group)),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                height: 28,
                child: ChatNameLine(
                  data: ChatNameLineData(
                    name: name,
                    memberIds: const ['a', 'b', 'c', 'd', 'e'],
                    conversationId: 'c',
                    ownerFirst: group != null,
                    pending: pending,
                  ),
                  color: Colors.black,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool truncated(WidgetTester tester, String label) =>
      tester.renderObject<RenderParagraph>(find.text(label)).didExceedMaxLines;

  testWidgets('名前と人数は切れず、余った幅にアイコンを出す', (tester) async {
    const name = 'デバッグ';
    await pump(tester, 400, name);
    expect(truncated(tester, '$name (5)'), isFalse);
    expect(find.byType(MemberAvatar), findsNWidgets(5));

    // 以前の上限の6割より長い名前でも、全部出す。
    await pump(tester, 220, name);
    expect(truncated(tester, '$name (5)'), isFalse);
    expect(find.textContaining('+'), findsOneWidget);
  });

  testWidgets('空きが無ければ、アイコンも+nも出さず、長い名前は縮めて全部出す', (tester) async {
    const name = 'とてもとてもとても長い寄合の名前';
    await pump(tester, 150, name);
    expect(truncated(tester, '$name (5)'), isFalse);
    expect(find.byType(MemberAvatar), findsNothing);
    expect(find.textContaining('+'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('メンバーが分からない間は、数字も+nも出さない', (tester) async {
    const name = 'デバッグ';
    await pump(tester, 220, name, pending: true);
    expect(find.text(name), findsOneWidget);
    expect(find.textContaining('('), findsNothing);
    expect(find.textContaining('+'), findsNothing);
  });

  testWidgets('広場に居ない住人は、人数にもアイコンにも出さない', (tester) async {
    await pump(
      tester,
      400,
      'デバッグ',
      group: Group.fromJson('c', const {
        'name': 'g',
        'ownerId': 'a',
        'memberIds': ['a', 'b', 'c'],
        'memberRoles': <String, String>{},
      }),
    );
    expect(find.text('デバッグ (3)'), findsOneWidget);
    // 消える人は、動きが終わった後も透明なまま木に残るので、見えているものを数える。
    final visible = tester
        .widgetList<Opacity>(
          find.ancestor(
            of: find.byType(MemberAvatar),
            matching: find.byType(Opacity),
          ),
        )
        .where((o) => o.opacity > 0);
    expect(visible.length, 3);
  });
}
