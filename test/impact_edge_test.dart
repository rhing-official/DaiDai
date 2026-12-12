import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/widgets/impact_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

// 衝撃で選択色が満ちる時の先頭の縁は、スタイルごとの作りに合わせる（2026-12-12）。
void main() {
  const expected = {
    AppUiStyle.block: ImpactEdge.straight,
    AppUiStyle.kinari: ImpactEdge.soft,
    AppUiStyle.chalk: ImpactEdge.rough,
    AppUiStyle.slant: ImpactEdge.diagonal,
    AppUiStyle.flat: ImpactEdge.diagonal,
  };
  for (final e in expected.entries) {
    testWidgets('縁の形（${e.key.name}）', (tester) async {
      late ImpactEdge got;
      await tester.pumpWidget(
        MaterialApp(
          theme: themeForStyle(e.key, const Color(0xFFD80000)),
          home: Builder(
            builder: (context) {
              got = impactEdgeOf(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(got, e.value);
    });
  }

  const dump = String.fromEnvironment('SLANT_DUMP_DIR');
  for (final style in [AppUiStyle.block, AppUiStyle.kinari, AppUiStyle.chalk]) {
    testWidgets('満ちる途中の描画（${style.name}）', (tester) async {
      final key = GlobalKey();
      var selected = false;
      late StateSetter set;
      final bus = ImpactBus();
      await tester.pumpWidget(
        MaterialApp(
          theme: themeForStyle(style, const Color(0xFFD80000)),
          home: Scaffold(
            body: Center(
              child: RepaintBoundary(
                key: key,
                child: StatefulBuilder(
                  builder: (context, setState) {
                    set = setState;
                    return ImpactTile(
                      index: 0,
                      selected: selected,
                      bus: bus,
                      builder: (context, sel) => Container(
                        width: 240,
                        height: 56,
                        color: sel ? Colors.red : Colors.white,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      set(() => selected = true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 55));
      if (dump.isNotEmpty) {
        await writePng(tester, key, '$dump/impact_edge_${style.name}.png');
      }
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
