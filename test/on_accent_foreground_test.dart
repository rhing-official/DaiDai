import 'package:daidai/features/chat/room_list_pane.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 回帰テスト（2026-12-12、ユーザー指示）: アクセントで塗った選択中の行の上の記号は、塗りの反対色
// （onPrimary）にする。非選択の行は onSurface のまま。劇画は白黒反転、ガラスは塗りが半透明なので除く。
void main() {
  for (final style in AppUiStyle.values) {
    if (style == AppUiStyle.gekiga || style == AppUiStyle.glass) continue;
    for (final motion in [SelectionMotion.none, SelectionMotion.ring]) {
      testWidgets('寄合の記号の色（${style.name}・${motion.name}）', (tester) async {
        late ColorScheme scheme;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
              initialAppUiStyleProvider.overrideWithValue(style),
              initialAccentColorProvider.overrideWithValue(Colors.orange),
              initialSelectionMotionProvider.overrideWithValue(motion),
            ],
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  scheme = Theme.of(context).colorScheme;
                  return Scaffold(
                    body: RoomListPane(
                      conversationName: 'g',
                      rooms: const [
                        (roomId: 'r1', name: '寄合1', unreadCount: 0),
                        (roomId: 'r2', name: '寄合2', unreadCount: 0),
                      ],
                      selectedRoomId: 'r1',
                      onSelectRoom: (_) {},
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final icons = tester
            .widgetList<Icon>(find.byIcon(Icons.chat_bubble_outline))
            .toList();
        expect(icons.length, 2);
        expect(icons[0].color, scheme.onPrimary, reason: '選択中は塗りの反対色');
        expect(icons[1].color, scheme.onSurface, reason: '非選択はそのまま');
      });
    }
  }
}
