import 'dart:io';
import 'dart:ui' as ui;

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/impact_motion.dart';
import 'package:daidai/widgets/nav_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 回帰テスト（2026-12-12、ユーザー指示）: 衝撃の時、メニューチップは、ブロックと同じ作りで動く。
/// 選ばれた瞬間に、チップ全体（枠・塗り・記号）が、減衰する往復で揺れ、選択色が、縁が走って満ちる。
/// 記号だけを揺らすのではない。選ばれていないチップは動かない。
void main() {
  const dump = String.fromEnvironment('CHIP_DUMP_DIR');
  for (final style in AppUiStyle.values) {
    testWidgets('衝撃: チップ全体が揺れる（${style.name}）', (tester) async {
      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      var selected = 0;
      late StateSetter set;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialAppUiStyleProvider.overrideWithValue(style),
            initialAccentColorProvider.overrideWithValue(
              const Color(0xFF4FB6B8),
            ),
            initialSelectionMotionProvider.overrideWithValue(
              SelectionMotion.impact,
            ),
          ],
          child: MaterialApp(
            home: RepaintBoundary(
              key: key,
              child: Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) {
                    set = setState;
                    return ChipNavShell(
                      icons: const [Icons.chat, Icons.person, Icons.settings],
                      iconSizes: const [28, 28, 28],
                      labels: const ['a', 'b', 'c'],
                      selectedIndex: selected,
                      onSelected: (_) {},
                      child: const SizedBox.expand(),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final outer = find.byWidgetPredicate(
        (w) => w is NavChip && !w.impactLayer,
      );
      final chip = outer.at(2);
      final other = outer.at(1);
      expect(
        find.descendant(of: chip, matching: find.byType(ImpactTile)),
        findsOneWidget,
        reason: 'チップが、ブロックと同じ衝撃の部品を通っていない',
      );
      // 揺れる部品は、チップの中に有る。中の描きの位置を測る。
      final body = find
          .descendant(of: chip, matching: find.byType(NavChip))
          .first;
      final before = tester.getRect(body);
      final otherBefore = tester.getRect(other);
      set(() => selected = 2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final moved = tester.getRect(body).topLeft - before.topLeft;
      expect(moved.distance, greaterThan(1), reason: '選んだ直後にチップ全体が揺れない');
      expect(
        moved.distance,
        lessThan(kNavChipGap),
        reason: '隣のチップに重なる大きさ: $moved',
      );
      expect(tester.getRect(other), otherBefore, reason: '選ばれていないチップが動いた');
      // 選択色は、満ちている途中。選ばれていない見た目と、選ばれた見た目の2枚を重ねる。
      expect(
        find.descendant(of: chip, matching: find.byType(NavChip)).evaluate(),
        hasLength(2),
        reason: '満ちる途中の2枚の重なりが無い',
      );
      if (dump.isNotEmpty && style != AppUiStyle.gekiga) {
        await tester.runAsync(() async {
          final b =
              key.currentContext!.findRenderObject() as RenderRepaintBoundary;
          final img = await b.toImage(pixelRatio: 2);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File(
            '$dump/chip_impact_${style.name}.png',
          ).writeAsBytesSync(png!.buffer.asUint8List());
        });
      }
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.getRect(body), before, reason: '揺れが止まって、元の位置へ戻らない');
    });
  }
}
