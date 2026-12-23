import '../../theme/slant/slant_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_ui_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../theme/block/block_theme.dart';
import '../../widgets/gekiga/gekiga_panel_box.dart';
import '../../widgets/gekiga/gekiga_text_field.dart';
import '../../widgets/glass/glass_surface.dart';
import '../../widgets/kinari_surface.dart';
import '../../widgets/app_text_context_menu.dart';
import '../../theme/gekiga/gekiga_theme.dart';

/// 語らいの検索欄。語らい一覧と、アイコン＋寄合一覧の検索画面で、同じ作りを使う
/// （2026-12-07）。見た目はUIスタイルごと。
class TalksSearchField extends ConsumerWidget {
  const TalksSearchField({
    required this.controller,
    required this.hintText,
    required this.onChanged,
    required this.onClear,
    this.autofocus = false,
    this.focusNode,
    this.onTapOpen,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final String hintText;
  final VoidCallback onChanged;

  /// 右端の消すボタン。入力がある間だけ出す。
  final VoidCallback onClear;
  final bool autofocus;
  final FocusNode? focusNode;

  /// 指定すると入力はせず、押した時にこれを呼ぶ。
  final VoidCallback? onTapOpen;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uiStyle = ref.watch(appUiStyleProvider);
    Widget? clearButton(Color? color) {
      if (controller.text.isEmpty) return null;
      return IconButton(
        icon: Icon(Icons.clear, color: color),
        onPressed: onClear,
      );
    }

    switch (uiStyle) {
      case AppUiStyle.gekiga:
        return GekigaTextField(
          controller: controller,
          thicknessBase: kGekigaBoxThicknessBase,
          autofocus: autofocus,
          focusNode: focusNode,
          readOnly: onTapOpen != null,
          onTap: onTapOpen,
          hintText: hintText,
          prefixIcon: Icon(Icons.search, color: gekigaTextColor(context)),
          suffixIcon: clearButton(gekigaTextColor(context)),
          onChanged: (_) => onChanged(),
          onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
        );
      case AppUiStyle.glass:
        // ガラスUIのすりガラス外枠（GlassSurface）の中に、枠・塗り無しの
        // 素のTextFieldを重ねる（`chat_screen.dart`の入力欄と同じ構成）。
        return GlassSurface(
          variant: GlassVariant.card,
          borderRadius: BorderRadius.circular(24),
          child: TextField(
            contextMenuBuilder: appTextContextMenu,
            controller: controller,
            autofocus: autofocus,
            focusNode: focusNode,
            readOnly: onTapOpen != null,
            onTap: onTapOpen,
            decoration: InputDecoration(
              filled: false,
              border: InputBorder.none,
              hintText: hintText,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: clearButton(null),
            ),
            onChanged: (_) => onChanged(),
            onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
          ),
        );
      case AppUiStyle.chalk:
      case AppUiStyle.block:
        // 版画: 太枠と硬い影の箱の中に、枠・塗り無しの素のTextFieldを置く。
        return Padding(
          padding: const EdgeInsets.only(right: 4, bottom: 4),
          child: blockMaterialBox(
            context,
            color: Theme.of(context).brightness == Brightness.light
                ? Colors.white
                : Theme.of(context).colorScheme.surface,
            child: TextField(
              contextMenuBuilder: appTextContextMenu,
              controller: controller,
              autofocus: autofocus,
              focusNode: focusNode,
              readOnly: onTapOpen != null,
              onTap: onTapOpen,
              decoration: InputDecoration(
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: hintText,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: clearButton(null),
              ),
              onChanged: (_) => onChanged(),
              onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
            ),
          ),
        );
      case AppUiStyle.kinari:
        // へこんだ面（2026-11-27）。
        return KinariInset(
          color: Theme.of(context).colorScheme.surface,
          radius: 24,
          // 寄合一覧の出入りで幅が動くので、影の画像を使い回す（2026-12-09）。
          stretchX: true,
          child: TextField(
            contextMenuBuilder: appTextContextMenu,
            controller: controller,
            autofocus: autofocus,
            focusNode: focusNode,
            readOnly: onTapOpen != null,
            onTap: onTapOpen,
            decoration: InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              hintText: hintText,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: clearButton(null),
            ),
            onChanged: (_) => onChanged(),
            onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
          ),
        );
      case AppUiStyle.slant:
        // 斜陽: 辺が斜めの平行四辺形。塗りは背景と同じ色で、他の箱と同じ白い縁（2026-12-12）。
        return DecoratedBox(
          decoration: slantDecoration(
            color: Theme.of(context).colorScheme.surface,
          ),
          child: TextField(
            contextMenuBuilder: appTextContextMenu,
            controller: controller,
            autofocus: autofocus,
            focusNode: focusNode,
            readOnly: onTapOpen != null,
            onTap: onTapOpen,
            decoration: InputDecoration(
              filled: false,
              border: InputBorder.none,
              hintText: hintText,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: clearButton(null),
            ),
            onChanged: (_) => onChanged(),
            onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
          ),
        );
      case AppUiStyle.flat:
        // ガラスと同じ形（角丸24）で、半透明にはせず不透明の面で塗り、アクセントカラーの線で
        // 囲む（2026-11-27）。塗りは背景と同じ色。
        return DecoratedBox(
          decoration: appBoxDecoration(
            context,
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Theme.of(context).colorScheme.primary),
          ),
          child: TextField(
            contextMenuBuilder: appTextContextMenu,
            controller: controller,
            autofocus: autofocus,
            focusNode: focusNode,
            readOnly: onTapOpen != null,
            onTap: onTapOpen,
            decoration: InputDecoration(
              filled: false,
              border: InputBorder.none,
              hintText: hintText,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: clearButton(null),
            ),
            onChanged: (_) => onChanged(),
            onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
          ),
        );
    }
  }
}
