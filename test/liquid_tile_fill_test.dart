import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/liquid_tile_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 談論のカードのように、幅いっぱいに広がる項目は、選択の動きの途中でも、幅を保つ（2026-12-05）。
// 動いている間に2つの版を重ねる`Stack`が、子の制約を緩め、幅が中身の幅へ縮んでいた。
void main() {
  const key = ValueKey('card1');
  Finder inner() =>
      find.descendant(of: find.byKey(key), matching: find.byType(Container));

  Widget app({
    required SelectionMotion motion,
    required int selected,
    required bool fill,
  }) {
    return ProviderScope(
      overrides: [
        initialSelectionMotionProvider.overrideWithValue(motion),
        initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: LiquidTileGroup(
                itemCount: 3,
                selectedIndex: selected,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < 3; i++)
                      LiquidTile(
                        key: i == 1 ? key : null,
                        index: i,
                        fill: fill,
                        builder: (context, sel) => Container(
                          height: 40,
                          color: sel ? Colors.purple : Colors.white,
                          child: const Text('a'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  for (final motion in [
    SelectionMotion.liquid,
    SelectionMotion.draw,
    SelectionMotion.slide,
  ]) {
    testWidgets('${motion.name}: fillなら、動きの途中でも幅が変わらない', (tester) async {
      await tester.pumpWidget(app(motion: motion, selected: 0, fill: true));
      await tester.pumpAndSettle();
      await tester.pumpWidget(app(motion: motion, selected: 1, fill: true));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 40));
        for (final c in tester.widgetList<Container>(inner())) {
          expect(
            tester.getSize(find.byWidget(c)).width,
            300,
            reason: '${motion.name} ${i * 40}ms',
          );
        }
      }
      await tester.pumpAndSettle();
    });
  }

  testWidgets('fillを付けない時は、従来どおり（動きの途中で縮みうる）', (tester) async {
    await tester.pumpWidget(
      app(motion: SelectionMotion.draw, selected: 0, fill: false),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      app(motion: SelectionMotion.draw, selected: 1, fill: false),
    );
    await tester.pump(const Duration(milliseconds: 200));
    // 既定の挙動を変えていないことの確認（縮む場合は300より小さい）。
    final widths = [
      for (final c in tester.widgetList<Container>(inner()))
        tester.getSize(find.byWidget(c)).width,
    ];
    expect(widths.any((w) => w < 300), isTrue);
    await tester.pumpAndSettle();
  });
}
