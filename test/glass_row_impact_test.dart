import 'package:daidai/features/chat/talks_tab.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/group.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/impact_motion.dart';
import 'package:daidai/widgets/liquid_tile_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/home_initials.dart';

/// 回帰テスト（2026-12-12、ユーザー指示）: 語らい一覧の広場の行は、全てのスタイルで、衝撃の時に、
/// 選ばれた行だけが揺れる。ガラスと劇画の枝が[DrawSelectionTile]を通っておらず、並びの動きが
/// 届かなかった。
void main() {
  for (final style in [
    AppUiStyle.glass,
    AppUiStyle.gekiga,
    AppUiStyle.flat,
    AppUiStyle.block,
  ]) {
    testWidgets('広場の行は、衝撃で、選ばれた行だけが揺れる（${style.name}）', (tester) async {
      tester.view.physicalSize = const Size(500, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var selected = 0;
      late StateSetter set;
      Group group(int i) => Group(
        groupId: 'g$i',
        name: '広場$i',
        ownerId: 'u',
        memberIds: const ['u'],
        memberRoles: const {},
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...homeInitialOverrides(),
            initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
            initialAppUiStyleProvider.overrideWithValue(style),
            initialAccentColorProvider.overrideWithValue(
              const Color(0xFF4FB6B8),
            ),
            initialSelectionMotionProvider.overrideWithValue(
              SelectionMotion.impact,
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  set = setState;
                  return LiquidTileGroup(
                    itemCount: 3,
                    selectedIndex: selected,
                    child: ListView(
                      children: [
                        for (var i = 0; i < 3; i++)
                          LiquidRowIndex(
                            index: i,
                            child: SizedBox(
                              height: 80,
                              child: GroupTile(
                                key: Key('tile$i'),
                                currentUserId: 'u',
                                group: group(i),
                                pinned: false,
                                muted: false,
                                unreadCount: 0,
                                selected: i == selected,
                                onTap: () {},
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.descendant(
          of: find.byKey(const Key('tile2')),
          matching: find.byType(ImpactTile),
        ),
        findsOneWidget,
        reason: '行が衝撃の部品を通っていない',
      );
      // 行の外側の部品は動かない。揺れるのは中身なので、名前の文字の位置で測る。
      final name = find.descendant(
        of: find.byKey(const Key('tile2')),
        matching: find.text('広場2'),
      );
      final base = tester.getTopLeft(name.first);
      set(() => selected = 2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      expect(
        tester.getTopLeft(name.first).dx - base.dx,
        greaterThan(10),
        reason: '選ばれた行が蹴られない',
      );
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
