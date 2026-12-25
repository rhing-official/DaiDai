import '../theme/slant/slant_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_ui_style.dart';
import '../providers/app_ui_style_provider.dart';
import '../theme/block/block_theme.dart';
import '../theme/kinari/kinari_theme.dart';
import '../utils/color_hex.dart';
import 'clearable_text_field.dart';
import 'copy_link_row.dart';
import 'gekiga/gekiga_icon_badge.dart';
import 'gekiga/gekiga_panel_box.dart';
import 'honeycomb_color_picker.dart';
import '../theme/gekiga/gekiga_theme.dart';

/// カラーコード欄の横幅（設定>外観・アクセントカラーと同じ）。
const double kColorCodeFieldWidth = 296;

/// カラーコード（6桁）の入力欄の共通部品（2026-12-05）。設定>外観のカラーコード欄と同じ作りで、
/// `#`付き・アクセントカラーの枠・右端にハニカムの色選びとコピーのボタン。劇画は、個別の箱の中に置く。
/// 横幅は[kColorCodeFieldWidth]に固定する。色のカラーコードを入力させる画面は、素の`TextField`ではなく、この部品を使う。
/// 6桁そろうたびに[onApply]を呼ぶ。ハニカムで選んだ色も、6桁の文字にして[onApply]へ渡す。
/// 欄の文字は、[controller]で持つ。外からの変更は、呼び出し側が[controller]へ書く。
class ColorCodeField extends ConsumerWidget {
  const ColorCodeField({
    required this.controller,
    required this.onApply,
    this.errorText,
    this.hintText,
    this.currentColor,
    this.extraActions = const [],
    this.allowAlpha = false,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onApply;
  final String? errorText;
  final String? hintText;

  /// ハニカムの色選びを開く時に、選択中として示す色。
  final Color? currentColor;

  /// コピーボタンの右に足すボタン（登録の「+」など）。
  final List<Widget> extraActions;

  /// 透明度つきの8桁（`RRGGBBAA`）も受け付ける。
  final bool allowAlpha;

  static String hexOf(Color c) =>
      (c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      SizedBox(width: kColorCodeFieldWidth, child: _build(context, ref));

  Widget _build(BuildContext context, WidgetRef ref) {
    final isGekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    final scheme = Theme.of(context).colorScheme;
    final inset = isBlockTheme(context) || isKinariTheme(context);
    void pick(Color c) {
      controller.text = hexOf(c);
      onApply(hexOf(c));
    }

    final formatters = [
      FilteringTextInputFormatter.allow(RegExp('[0-9a-fA-F]')),
      LengthLimitingTextInputFormatter(allowAlpha ? 8 : 6),
    ];
    if (isGekiga) {
      return GekigaJointedTileList(
        seeds: [controller.hashCode],
        selectedFlags: const [false],
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: ClearableTextField(
                    controller: controller,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: formatters,
                    style: TextStyle(color: gekigaTextColor(context)),
                    cursorColor: gekigaTextColor(context),
                    decoration: InputDecoration(
                      prefixText: '#',
                      prefixStyle: TextStyle(color: gekigaTextColor(context)),
                      hintText: hintText,
                      hintStyle: TextStyle(
                        color: gekigaTextColor(context).withValues(alpha: 0.5),
                      ),
                      errorText: errorText,
                      isDense: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                    ),
                    onChanged: (t) {
                      if (t.length == 6 || (allowAlpha && t.length == 8))
                        onApply(t);
                    },
                    onSubmitted: onApply,
                  ),
                ),
                GekigaIconButton(
                  icon: Icons.hexagon_outlined,
                  onPressed: () async {
                    final picked = await showHoneycombColorDialog(
                      context,
                      current:
                          tryParseHexColor(controller.text) ?? currentColor,
                    );
                    if (picked != null) pick(picked);
                  },
                ),
                CopyIconButton(
                  gekiga: true,
                  textBuilder: () => hexCopyText(controller.text),
                ),
                ...extraActions,
              ],
            ),
          ),
        ],
      );
    }
    final slant = isSlantTheme(context);
    // 斜陽は、全ての箱と同じ白い縁にし、アクセントカラーを枠に使わない（2026-12-12）。
    InputBorder border(double width) => slant
        ? SlantInputBorder(
            borderSide: BorderSide(color: SlantColors.edge, width: width),
          )
        : appOutlineInputBorder(
            context,
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: scheme.primary, width: width),
          );
    return BlockFieldFrame(
      child: ClearableTextField(
        controller: controller,
        textCapitalization: TextCapitalization.characters,
        inputFormatters: formatters,
        decoration: InputDecoration(
          prefixText: '#',
          hintText: hintText,
          counterText: '',
          errorText: errorText,
          filled: false,
          fillColor: Colors.transparent,
          enabledBorder: inset ? InputBorder.none : border(1),
          focusedBorder: inset ? InputBorder.none : border(2),
          errorBorder: inset ? InputBorder.none : null,
          focusedErrorBorder: inset ? InputBorder.none : null,
          border: inset ? InputBorder.none : border(1),
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              HoneycombColorButton(
                current: tryParseHexColor(controller.text) ?? currentColor,
                onPicked: pick,
              ),
              CopyIconButton(textBuilder: () => hexCopyText(controller.text)),
              ...extraActions,
            ],
          ),
        ),
        onChanged: (t) {
          if (t.length == 6 || (allowAlpha && t.length == 8)) onApply(t);
        },
        onSubmitted: onApply,
      ),
    );
  }
}
