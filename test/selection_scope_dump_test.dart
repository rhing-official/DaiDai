import 'dart:io';
import 'dart:ui' as ui;

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/flicker_motion.dart';
import 'package:daidai/widgets/liquid_tile_group.dart';
import 'package:daidai/widgets/toggles/app_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

/// 揺らぎ・衝撃の実装範囲（トグル・並びの外の行）を、全スタイルで描いてPNGへ書き出す（2026-12-13）。
/// `SCOPE_DUMP_DIR`を指定した時だけ動く。
final _key = GlobalKey();

void main() {
  const dir = String.fromEnvironment('SCOPE_DUMP_DIR');
  if (dir.isEmpty) return;
  for (final motion in [SelectionMotion.flicker, SelectionMotion.impact]) {
    testWidgets('トグルと並びの外の行を書き出す（${motion.name}）', (tester) async {
      await loadJapaneseFont();
      FlickerClock.debugFrozen = true;
      for (final style in AppUiStyle.values) {
        FlickerClock.instance.seconds = 1.1;
        Future<void> pump(bool on) async {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                initialAppUiStyleProvider.overrideWithValue(style),
                initialSelectionMotionProvider.overrideWithValue(motion),
                initialGekigaBackgroundColorProvider.overrideWithValue(
                  const Color(0xFFC1272D),
                ),
              ],
              child: MaterialApp(
                theme: ThemeData(
                  fontFamily: 'NotoSansJP',
                  colorScheme: ColorScheme.fromSeed(
                    seedColor: const Color(0xFFE0457B),
                  ),
                ),
                home: Scaffold(
                  body: RepaintBoundary(
                    key: _key,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppSwitch(value: false, onChanged: (_) {}),
                              const SizedBox(width: 24),
                              AppSwitch(value: on, onChanged: (_) {}),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: 260,
                            child: DrawSelectionTile(
                              selected: on,
                              builder: (c, sel) => Container(
                                padding: const EdgeInsets.all(14),
                                color: sel
                                    ? Theme.of(c).colorScheme.primary
                                    : Theme.of(c).colorScheme.surface,
                                child: Text(
                                  '並びの外の行',
                                  style: TextStyle(
                                    color: sel
                                        ? Theme.of(c).colorScheme.onPrimary
                                        : Theme.of(c).colorScheme.onSurface,
                                  ),
                                ),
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
        }

        await pump(false);
        await pump(true);
        await tester.pump(const Duration(milliseconds: 60));
        final b =
            _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img = (await tester.runAsync(() => b.toImage(pixelRatio: 2)))!;
        final bytes = (await tester.runAsync(
          () => img.toByteData(format: ui.ImageByteFormat.png),
        ))!;
        File('$dir/${motion.name}-${style.name}.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes.buffer.asUint8List());
      }
    });
  }
}
