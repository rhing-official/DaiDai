import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/theme/gekiga/gekiga_theme.dart';
import 'package:daidai/widgets/gekiga/gekiga_panel_box.dart';
import 'package:daidai/widgets/flicker_motion.dart';
import 'package:daidai/widgets/liquid_tile_group.dart';
import 'package:daidai/widgets/nav_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

/// 劇画の揺らぎを、メニューチップと一覧の行で描き、PNGへ書き出す（2026-12-13）。見た目の比較用。
/// `GEKIGA_FLICKER_DUMP`に、書き出すファイル名の頭を指定した時だけ動く。
void main() {
  const out = String.fromEnvironment('GEKIGA_FLICKER_DUMP');
  const variant = String.fromEnvironment('GEKIGA_VARIANT', defaultValue: 'A');
  if (out.isEmpty) return;
  const bg = Color(0xFFC1272D);
  for (final t in [0.4, 1.3, 2.2]) {
    testWidgets('劇画の揺らぎ t=$t', (tester) async {
      await loadJapaneseFont();
      final key = GlobalKey();
      await tester.binding.setSurfaceSize(const Size(640, 300));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialAppUiStyleProvider.overrideWithValue(AppUiStyle.gekiga),
            initialSelectionMotionProvider.overrideWithValue(
              SelectionMotion.flicker,
            ),
            initialAccentColorProvider.overrideWithValue(bg),
            initialGekigaBackgroundColorProvider.overrideWithValue(bg),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: GekigaTheme.build(bg, fontFamily: 'NotoSansJP'),
            home: RepaintBoundary(
              key: key,
              child: Scaffold(
                backgroundColor: bg,
                body: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 200,
                        child: Column(
                          children: [
                            for (final (i, icon) in [
                              Icons.chat,
                              Icons.person,
                              Icons.settings,
                            ].indexed)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: NavChip(
                                  icon: icon,
                                  iconSize: 24,
                                  label: 'ラベル',
                                  selected: i == 1,
                                  popped: false,
                                  vertical: true,
                                  onTap: () {},
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      SizedBox(
                        width: 320,
                        child: LiquidTileGroup(
                          itemCount: 3,
                          selectedIndex: 1,
                          child: variant == 'A'
                              ? GekigaJointedTileList(
                                  uniform: true,
                                  seeds: const [11, 22, 33],
                                  selectedFlags: const [false, true, false],
                                  children: [
                                    for (var i = 0; i < 3; i++)
                                      LiquidTile(
                                        index: i,
                                        builder: (context, sel) =>
                                            GekigaTileContent(
                                              title: Text(
                                                ['語らい', '身だしなみ', '設定'][i],
                                              ),
                                              leading: const Icon(Icons.folder),
                                              selected: sel,
                                            ),
                                      ),
                                  ],
                                )
                              // B: 面（ブロック）を持たない行。他のスタイルと同じ作り。
                              : Column(
                                  children: [
                                    for (var i = 0; i < 3; i++)
                                      LiquidTile(
                                        index: i,
                                        builder: (context, sel) =>
                                            GekigaTileContent(
                                              title: Text(
                                                ['語らい', '身だしなみ', '設定'][i],
                                              ),
                                              leading: const Icon(Icons.folder),
                                              selected: false,
                                            ),
                                      ),
                                  ],
                                ),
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
      FlickerClock.instance.debugSetSeconds(t);
      await tester.pump(const Duration(milliseconds: 50));
      await writePng(tester, key, '$out-$t.png');
    });
  }
}
