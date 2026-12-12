import 'package:daidai/features/chat/room_list_pane.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/ring_list_scope.dart';
import 'package:daidai/widgets/unread_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 回帰テスト（2026-12-08）: アクセントカラーで塗られた選択中の行だけ、未読件数の配色を
// 入れ替える。「囲み」も選択中の項目を塗るので入れ替える（2026-12-12に修正）。
void main() {
  for (final style in AppUiStyle.values) {
    for (final motion in [SelectionMotion.none, SelectionMotion.ring]) {
      testWidgets('寄合とお触れの件数の配色（${style.name}・${motion.name}）', (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
              initialAppUiStyleProvider.overrideWithValue(style),
              initialAccentColorProvider.overrideWithValue(Colors.orange),
              initialSelectionMotionProvider.overrideWithValue(motion),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: RoomListPane(
                  conversationName: 'g',
                  rooms: const [(roomId: 'r1', name: '寄合1', unreadCount: 3)],
                  selectedRoomId: 'r1',
                  onSelectRoom: (_) {},
                  notices: const [
                    (
                      noticeId: 'n1',
                      name: 'お触れ1',
                      isPrivate: false,
                      unreadCount: 5,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        bool onAccent(int count) => tester
            .widgetList<UnreadBadge>(find.byType(UnreadBadge))
            .where((b) => b.count == count)
            .first
            .onAccent;
        // 囲みは、選択中の項目をアクセントで塗る（ガラスだけは塗りが半透明で、配色を変えない）。
        expect(
          onAccent(3),
          motion != SelectionMotion.ring || ringNeedsOnPrimary(style),
        );
        expect(onAccent(5), isFalse);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('配色を入れ替えると、塗りと文字の色が逆になる', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            UnreadBadge(count: 1),
            UnreadBadge(count: 2, onAccent: true),
          ],
        ),
      ),
    );
    Color fill(String label) =>
        (tester
                    .widget<Container>(
                      find.ancestor(
                        of: find.text(label),
                        matching: find.byType(Container),
                      ),
                    )
                    .decoration!
                as BoxDecoration)
            .color!;
    Color ink(String label) =>
        tester.widget<Text>(find.text(label)).style!.color!;
    expect(fill('2'), ink('1'));
    expect(ink('2'), fill('1'));
  });
}
