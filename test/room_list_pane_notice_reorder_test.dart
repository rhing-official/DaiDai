import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/features/chat/room_list_pane.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';

void main() {
  testWidgets('寄合・談論・お触れを、種別をまたいで並べ替えられる', (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    List<String>? reordered;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: RoomListPane(
              conversationName: 'g',
              rooms: const [(roomId: 'r1', name: '寄合1', unreadCount: 0)],
              selectedRoomId: 'r1',
              onSelectRoom: (_) {},
              notices: const [
                (
                  noticeId: 'n1',
                  name: 'お触れ1',
                  isPrivate: false,
                  unreadCount: 0,
                ),
                (
                  noticeId: 'n2',
                  name: 'お触れ2',
                  isPrivate: false,
                  unreadCount: 0,
                ),
                (
                  noticeId: 'n3',
                  name: 'お触れ3',
                  isPrivate: false,
                  unreadCount: 0,
                ),
              ],
              boards: const [
                (boardId: 'b1', name: '談論1', isPrivate: false, unreadCount: 0),
              ],
              onReorderItems: (ids) async => reordered = ids,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final handles = find.byIcon(Icons.drag_indicator);
    expect(handles, findsNWidgets(5));
    // 寄合（先頭）を、お触れの間まで、種別をまたいで動かせる。
    await tester.drag(handles.first, const Offset(0, 230));
    await tester.pumpAndSettle();
    expect(reordered, isNotNull);
    expect(reordered!.first, isNot('r1'));
    expect(reordered!.toSet(), {
      'r1',
      'board:b1',
      'notice:n1',
      'notice:n2',
      'notice:n3',
    });
  });

  testWidgets('選択中の項目をドロップしても、文字の色が動かない', (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: RoomListPane(
              conversationName: 'g',
              rooms: const [
                (roomId: 'r1', name: 'ROOM-ONE', unreadCount: 0),
                (roomId: 'r2', name: 'ROOM-TWO', unreadCount: 0),
              ],
              selectedRoomId: 'r1',
              onSelectRoom: (_) {},
              boards: const [
                (boardId: 'b1', name: 'B', isPrivate: false, unreadCount: 3),
              ],
              onReorderItems: (ids) async {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Color? colorOf() {
      final element = find.text('ROOM-ONE').evaluate().first;
      return DefaultTextStyle.of(element).style.color;
    }

    final before = colorOf();
    final gesture = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.drag_indicator).first),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveBy(const Offset(0, 120));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    // 並べ替えで項目の位置が変わっても、鍵の下の部品が別の項目に入れ替わらないので、
    // 選択中の項目の文字の色は、最初のフレームから変わらない（濃い色から白への動きが出ない）。
    await tester.pump(const Duration(milliseconds: 16));
    expect(colorOf(), before);
  });

  testWidgets('談論にも、未読の件数を出す', (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: RoomListPane(
              conversationName: 'g',
              rooms: const [(roomId: 'r1', name: '寄合1', unreadCount: 0)],
              selectedRoomId: 'r1',
              onSelectRoom: (_) {},
              boards: const [
                (boardId: 'b1', name: '談論1', isPrivate: false, unreadCount: 7),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('7'), findsOneWidget);
  });
}
