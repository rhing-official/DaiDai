import 'package:flutter/material.dart';

import '../dialog_keyboard_shortcuts.dart';
import 'glass_surface.dart';

/// [AlertDialog]と同じ形（title/content/actions）を持つガラスUI版ダイアログ。
/// 呼び出し側は`isGlass ? GlassAlertDialog(...) : AlertDialog(...)`という
/// 三項分岐で既存の`AlertDialog`呼び出しをそのまま差し替えられる。
class GlassAlertDialog extends StatelessWidget {
  const GlassAlertDialog({
    this.title,
    this.content,
    this.actions,
    this.scrollable = false,
    this.constraints,
    this.fillWidth = false,
    super.key,
  });

  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;
  final bool scrollable;

  /// 幅の上限などの制約（省略時はテーマの`dialogTheme`の値）。
  final BoxConstraints? constraints;

  /// [KeyboardAlertDialog.fillWidth]と同じ呼び出しにする為の引数。ガラスは元から、内容の固有幅
  /// ではなく、最大幅まで広がるので、何もしない（2026-12-02）。
  final bool fillWidth;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    Widget body = Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            DefaultTextStyle(
              style: textTheme.titleLarge ?? const TextStyle(),
              child: title!,
            ),
          if (title != null && content != null) const SizedBox(height: 16),
          if (content != null)
            DefaultTextStyle(
              style: textTheme.bodyMedium ?? const TextStyle(),
              child: content!,
            ),
        ],
      ),
    );

    if (scrollable) {
      body = SingleChildScrollView(child: body);
    }

    return DialogKeyboardShortcuts(
      actions: actions,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        constraints: constraints,
        child: GlassSurface(
          variant: GlassVariant.floating,
          borderRadius: BorderRadius.circular(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: body),
              if (actions != null && actions!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      for (var i = 0; i < actions!.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        actions![i],
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 素の`Dialog`の代わりに使う、ガラスUI対応のダイアログ枠。ガラステーマは
/// `dialogTheme`の背景を透明にしている（[GlassAlertDialog]が自前の
/// [GlassSurface]で包む前提）ため、素の`Dialog`に直接中身を入れると背景が
/// 透明になる。[isGlass]の時は透明な`Dialog`＋[GlassSurface]（ぼかし・縁）で
/// 包み、それ以外は従来の`Dialog`にする（2026-10-13）。
Widget glassAwareDialog({required bool isGlass, required Widget child}) {
  if (!isGlass) return Dialog(child: child);
  return Dialog(
    backgroundColor: Colors.transparent,
    elevation: 0,
    child: GlassSurface(
      variant: GlassVariant.floating,
      borderRadius: BorderRadius.circular(24),
      child: child,
    ),
  );
}
