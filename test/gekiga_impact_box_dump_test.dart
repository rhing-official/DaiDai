import 'dart:io';
import 'dart:ui' as ui;

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/theme/gekiga/gekiga_colors.dart';
import 'package:daidai/widgets/gekiga/gekiga_panel_box.dart';
import 'package:daidai/widgets/liquid_tile_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

/// 劇画の箱の一覧で、衝撃の途中に、箱の面と中身の反転が揃うかを描いて確かめる（2026-12-13）。
/// `GK_IMPACT_DIR`を指定した時だけ動く。
final _key = GlobalKey();

void main() {
  const dir = String.fromEnvironment('GK_IMPACT_DIR');
  if (dir.isEmpty) return;
  testWidgets('劇画の箱の衝撃の途中を書き出す', (tester) async {
    await loadJapaneseFont();
    int selected = 0;
    late StateSetter set;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.gekiga),
          initialSelectionMotionProvider.overrideWithValue(
            SelectionMotion.impact,
          ),
          initialGekigaBackgroundColorProvider.overrideWithValue(
            const Color(0xFFC1272D),
          ),
        ],
        child: MaterialApp(
          theme: ThemeData(fontFamily: 'NotoSansJP'),
          home: Scaffold(
            backgroundColor: const Color(0xFFC1272D),
            body: StatefulBuilder(
              builder: (context, setState) {
                set = setState;
                return RepaintBoundary(
                  key: _key,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: SizedBox(
                      width: 300,
                      child: GekigaJointedTileList(
                        seeds: const [1, 2, 3],
                        selectedFlags: [
                          for (var i = 0; i < 3; i++) i == selected,
                        ],
                        children: [
                          for (var i = 0; i < 3; i++)
                            DrawSelectionTile(
                              selected: i == selected,
                              builder: (c, sel) => Padding(
                                padding: const EdgeInsets.all(14),
                                child: Text(
                                  '行 $i',
                                  style: TextStyle(
                                    color: sel
                                        ? Colors.black
                                        : GekigaColors.onPanel,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    set(() => selected = 1);
    var n = 0;
    for (final ms in [1, 30, 40, 60, 300]) {
      await tester.pump(Duration(milliseconds: ms));
      final b =
          _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = (await tester.runAsync(() => b.toImage(pixelRatio: 2)))!;
      final bytes = (await tester.runAsync(
        () => img.toByteData(format: ui.ImageByteFormat.png),
      ))!;
      File('$dir/gk-impact-${n++}.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes.buffer.asUint8List());
    }
  });
}
