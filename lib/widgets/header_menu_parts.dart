import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_ui_style_provider.dart';
import '../theme/popup_surface_colors.dart';
import 'destructive_label.dart';

/// ハンバーガーメニュー等、ボタン直下に開く独自デザインのポップアップ内の
/// 選択肢1件分。`album_popup_content.dart`の`_AlbumPopupCard`と同じ
/// `showMenu`＋透明パネル方式を使うハンバーガーメニュー（[_DmMenuButton]/
/// [_GroupMenuButton]）向けの共通部品（2026-08-31追加、以前はFlutter標準の
/// `PopupMenuButton`をそのまま使っておりUIスタイル（フラット/劇画/ガラス）に
/// 一切対応していなかった）。タップすると`Navigator.pop(context, value)`で
/// メニューを閉じ、選ばれた値を呼び出し元へ返す（`PopupMenuItem`の既定動作と
/// 同じ）。
class HeaderMenuTile<T> extends StatelessWidget {
  const HeaderMenuTile({
    required this.label,
    required this.foreground,
    this.value,
    this.destructive = false,
    this.centered = false,
    this.enabled = true,
    super.key,
  });

  final String label;
  final Color foreground;
  final T? value;
  final bool destructive;

  /// destructive時のみ有効。trueなら赤ピルを行の中央に置く（既定は左寄せ）。
  final bool centered;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? () => Navigator.of(context).pop(value) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: destructive
                ? DestructiveLabel(label, centered: centered)
                : Text(label, style: TextStyle(color: foreground)),
          ),
        ),
      ),
    );
  }
}

/// ハンバーガーメニューの外枠。`album_popup_content.dart`の
/// `_AlbumPopupContent`と同じ、`popupCardBackground`の`Container`＋枠線で
/// UIスタイル（フラット/ガラス/劇画）毎の固定色を出し分ける
/// （2026-08-31、ガラスは以前`GlassSurface(variant: floating)`を使って
/// いたが、画面背景と同色のパネルを半透明でぼかすだけで色差が実質無く
/// 視認性が低かった為、フラット/劇画と同じ不透明パネルに統一した）。
class HeaderMenuPanel extends ConsumerWidget {
  const HeaderMenuPanel({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brightness = Theme.of(context).brightness;
    final uiStyle = ref.watch(appUiStyleProvider);
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
    return SizedBox(
      width: 260,
      child: Container(
        decoration: popupCardDecoration(context, brightness, uiStyle),
        child: content,
      ),
    );
  }
}

