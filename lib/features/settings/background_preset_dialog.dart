import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/background_schedule_strings.dart';
import '../../l10n/strings.dart';
import '../../providers/custom_appearance_provider.dart';
import '../../providers/custom_background_colors_provider.dart';
import '../../providers/removed_default_color_presets_provider.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/honeycomb_color_picker.dart';
import 'settings_tab.dart' show PresetColorSwatch;

export '../../providers/custom_appearance_provider.dart'
    show kBackgroundFixedPresets;

/// [kBackgroundFixedPresets]の名前（同じ並び）。
List<String> backgroundFixedPresetNames(Strings s) => [
  s.settingsAppearanceLight,
  s.darkVariantStandard,
  s.darkVariantSoft,
  s.darkVariantBlack,
  s.settingsBackgroundPresetBoard,
];

String _hex(Color c) =>
    (c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

/// 背景色のプリセットから色を選ぶポップアップ（2026-12-05）。固定のプリセットと登録色が並び、
/// 見本をタップするとその色を返して閉じる。ハニカムで自由な色も選べる。外側のタップは`null`。
///
/// [allowCustom]が偽（極みでない人）の間は、固定のプリセットだけ。登録色とハニカムは出さない
/// （プリセット以外の色を自作するのは、極みの機能、2026-12-05）。
Future<Color?> showBackgroundPresetDialog(
  BuildContext context, {
  Color? current,
  bool allowCustom = true,
}) {
  return showAppDialog<Color>(
    context: context,
    builder: (_) =>
        _BackgroundPresetDialog(current: current, allowCustom: allowCustom),
  );
}

class _BackgroundPresetDialog extends ConsumerWidget {
  const _BackgroundPresetDialog({this.current, this.allowCustom = true});

  final Color? current;
  final bool allowCustom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final names = backgroundFixedPresetNames(strings);
    final removed = ref.watch(removedDefaultColorPresetsProvider);
    final saved = allowCustom
        ? ref.watch(customBackgroundColorsProvider)
        : const <Color>[];
    final cur = current?.withAlpha(0xFF);
    final visibleFixed = [
      for (var i = 0; i < kBackgroundFixedPresets.length; i++)
        if (!removed.contains(_hex(kBackgroundFixedPresets[i]))) i,
    ];
    // 見本の数に合わせて、1行の個数（最大6）と、ポップアップの横幅を決める。
    final count = visibleFixed.length + saved.length;
    final perRow = count.clamp(4, 6);
    const swatch = 40.0, gap = 12.0, pad = 20.0;
    final contentWidth = perRow * swatch + (perRow - 1) * gap;
    final maxWidth = MediaQuery.sizeOf(context).width - 2 * 40 - 2 * pad;
    // アプリ全体の`dialogTheme`の幅の固定を、この範囲だけ既定に戻す。
    return Theme(
      data: Theme.of(context).copyWith(dialogTheme: const DialogThemeData()),
      child: AlertDialog(
        contentPadding: const EdgeInsets.all(pad),
        title: Text(ref.watch(backgroundScheduleStringsProvider).pickColor),
        content: SizedBox(
          width: contentWidth.clamp(0, maxWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (var i = 0; i < kBackgroundFixedPresets.length; i++)
                    if (!removed.contains(_hex(kBackgroundFixedPresets[i])))
                      Tooltip(
                        message: names[i],
                        child: PresetColorSwatch(
                          hex: _hex(kBackgroundFixedPresets[i]),
                          selected: kBackgroundFixedPresets[i] == cur,
                          onTap: () => Navigator.of(
                            context,
                          ).pop(kBackgroundFixedPresets[i]),
                        ),
                      ),
                  for (final c in saved)
                    PresetColorSwatch(
                      hex: _hex(c),
                      selected: c == cur,
                      onTap: () => Navigator.of(context).pop(c),
                    ),
                ],
              ),
              if (allowCustom) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: HoneycombColorButton(
                    current: cur,
                    onPicked: (c) => Navigator.of(context).pop(c),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
