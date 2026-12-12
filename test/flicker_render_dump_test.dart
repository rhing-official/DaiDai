import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/flicker_motion.dart';
import 'package:daidai/widgets/nav_chip.dart';
import 'package:daidai/widgets/toggles/app_checkbox.dart';
import 'package:daidai/widgets/toggles/app_radio.dart';
import 'package:daidai/widgets/toggles/app_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

/// 揺らぎを、スタイルごとに描いて、PNGへ書き出す（2026-12-12）。見た目を自分の目で確かめる道具。
/// `FLICKER_DUMP_DIR`を指定した時だけ書き出す。例:
/// `flutter test --dart-define=FLICKER_DUMP_DIR=/tmp/flicker test/flicker_render_dump_test.dart`。
void main() {
  const dir = String.fromEnvironment('FLICKER_DUMP_DIR');
  if (dir.isEmpty) return;
  const accent = Color(0xFFC10010);
  for (final style in AppUiStyle.values) {
    testWidgets('揺らぎを描いて書き出す（${style.name}）', (tester) async {
      final key = GlobalKey();
      await tester.binding.setSurfaceSize(const Size(700, 260));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialAppUiStyleProvider.overrideWithValue(style),
            initialSelectionMotionProvider.overrideWithValue(
              SelectionMotion.flicker,
            ),
            initialAccentColorProvider.overrideWithValue(accent),
            initialGekigaBackgroundColorProvider.overrideWithValue(accent),
          ],
          child: MaterialApp(
            theme: themeForStyle(style, accent),
            home: Scaffold(
              body: RepaintBoundary(
                key: key,
                child: Container(
                  color: themeForStyle(style, accent).scaffoldBackgroundColor,
                  padding: const EdgeInsets.all(24),
                  child: Wrap(
                    spacing: 24,
                    runSpacing: 24,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final s in [true, false])
                        NavChip(
                          icon: Icons.chat_bubble_outline,
                          iconSize: 22,
                          label: 'x',
                          selected: s,
                          popped: false,
                          vertical: false,
                          onTap: () {},
                        ),
                      AppSwitch(value: true, onChanged: (_) {}),
                      AppSwitch(value: false, onChanged: (_) {}),
                      const AppRadioMark(selected: true),
                      const AppRadioMark(selected: false),
                      AppCheckbox(value: true, onChanged: (_) {}),
                      AppCheckbox(value: false, onChanged: (_) {}),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      for (final t in [0.2, 1.6]) {
        FlickerClock.instance.debugSetSeconds(t);
        await tester.pump(const Duration(milliseconds: 600));
        while (tester.takeException() != null) {}
        await writePng(tester, key, '$dir/flicker_${style.name}_$t.png');
      }
    });
  }
}
