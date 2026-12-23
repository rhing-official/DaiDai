import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_ui_style.dart';
import '../providers/app_ui_style_provider.dart';
import '../theme/popup_surface_colors.dart';
import '../theme/slant/slant_theme.dart';

/// 入力欄・選択できる文字の、切り取り・コピー・貼り付けのメニュー（2026-12-08）。
/// 新しい[TextField]・[SelectableText]には、`contextMenuBuilder`にこれを渡す。
/// 指定しないと、UIスタイルに関係の無いFlutter標準の見た目になる。
///
/// iOSのOS標準のメニューが使える入力欄は、そのまま使う。見た目は変えられないが、
/// 貼り付けの度の許可の確認が出ない。
Widget appTextContextMenu(
  BuildContext context,
  EditableTextState editableTextState,
) {
  if (SystemContextMenu.isSupportedByField(editableTextState)) {
    return SystemContextMenu.editableText(editableTextState: editableTextState);
  }
  return AppTextSelectionToolbar(
    anchors: editableTextState.contextMenuAnchors,
    buttonItems: editableTextState.contextMenuButtonItems,
  );
}

/// UIスタイルごとの見た目のメニュー。装飾は、ハンバーガーメニューなどと同じ
/// [popupCardDecoration]。指で操作する端末は選択の上に横並び、他は押した位置に縦並び。
class AppTextSelectionToolbar extends ConsumerWidget {
  const AppTextSelectionToolbar({
    required this.anchors,
    required this.buttonItems,
    super.key,
  });

  final TextSelectionToolbarAnchors anchors;
  final List<ContextMenuButtonItem> buttonItems;

  static const _screenPadding = 8.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (buttonItems.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final uiStyle = ref.watch(appUiStyleProvider);
    final foreground = popupCardForeground(context, theme.brightness, uiStyle);

    Widget item(ContextMenuButtonItem data, {required bool horizontal}) {
      return InkWell(
        customBorder: appInkShape(context, BorderRadius.circular(8)),
        onTap: data.onPressed,
        borderRadius: BorderRadius.circular(8),
        // 紙肌は、半透明の重なりを使わないので、テーマに任せる。
        hoverColor: uiStyle == AppUiStyle.kinari
            ? null
            : foreground.withValues(alpha: 0.12),
        child: Container(
          height: horizontal ? 44 : 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: horizontal ? null : Alignment.centerLeft,
          child: Center(
            widthFactor: 1,
            child: Text(
              AdaptiveTextSelectionToolbar.getButtonLabel(context, data),
              maxLines: 1,
              softWrap: false,
              style: theme.textTheme.bodyMedium?.copyWith(color: foreground),
            ),
          ),
        ),
      );
    }

    Widget card(Widget child, {required double radius}) => DecoratedBox(
      decoration: popupCardDecoration(
        context,
        theme.brightness,
        uiStyle,
        radius: radius,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: IconTheme.merge(
          data: IconThemeData(color: foreground),
          child: child,
        ),
      ),
    );

    final touch =
        theme.platform == TargetPlatform.android ||
        theme.platform == TargetPlatform.iOS;
    if (touch) {
      return TextSelectionToolbar(
        anchorAbove: anchors.primaryAnchor,
        anchorBelow: anchors.secondaryAnchor ?? anchors.primaryAnchor,
        toolbarBuilder: (context, child) => card(child, radius: 16),
        children: [for (final b in buttonItems) item(b, horizontal: true)],
      );
    }
    final top = MediaQuery.paddingOf(context).top + _screenPadding;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        _screenPadding,
        top,
        _screenPadding,
        _screenPadding,
      ),
      child: CustomSingleChildLayout(
        delegate: DesktopTextSelectionToolbarLayoutDelegate(
          anchor: anchors.primaryAnchor - Offset(_screenPadding, top),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 180),
          child: IntrinsicWidth(
            child: card(
              Padding(
                padding: const EdgeInsets.all(6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final b in buttonItems) item(b, horizontal: false),
                  ],
                ),
              ),
              radius: 12,
            ),
          ),
        ),
      ),
    );
  }
}
