import 'package:daidai/features/chat/chat_name_line.dart';
import 'package:daidai/features/chat/chat_screen.dart' show MemberAvatar;
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/group.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/group_providers.dart';
import 'package:daidai/providers/user_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
