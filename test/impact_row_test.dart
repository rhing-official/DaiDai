import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/liquid_tile_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 語らい・寄合の一覧の行は、衝撃で、選ばれた行だけが揺れる（2026-12-12）。
// 行は`DrawSelectionTile`と`LiquidRowIndex`を通り、並び（`LiquidTileGroup`）の動きに任される。
void main() {
  testWidgets('一覧の行: 衝撃で、選ばれた行だけが揺れる', (tester) async {
    var selected = 0;
    late StateSetter set;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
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
                  itemCount: 4,
                  selectedIndex: selected,
                  child: ListView(
                    children: [
                      for (var i = 0; i < 4; i++)
                        LiquidRowIndex(
                          index: i,
                          child: DrawSelectionTile(
                            selected: i == selected,
                            builder: (context, sel) => SizedBox(
                              key: Key('row$i'),
                              height: 40,
                              child: Text('row $i $sel'),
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
    final base = [
      for (var i = 0; i < 4; i++)
        tester.getTopLeft(find.byKey(Key('row$i')).first),
    ];
    set(() => selected = 2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    // 外れた行は、残るずれ（3px）が消えるだけで、蹴られない。
    expect(
      tester.getTopLeft(find.byKey(const Key('row0')).first).dy,
      base[0].dy,
    );
    for (final i in [1, 3]) {
      expect(tester.getTopLeft(find.byKey(Key('row$i')).first), base[i]);
    }
    expect(
      tester.getTopLeft(find.byKey(const Key('row2')).first).dx - base[2].dx,
      greaterThan(10),
    );
    await tester.pump(const Duration(seconds: 1));
  });
}
