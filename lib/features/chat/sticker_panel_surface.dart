import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_ui_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../theme/popup_surface_colors.dart';
import '../../widgets/glass/glass_surface.dart';
import '../../theme/slant/slant_theme.dart';

/// ぺったんのポップアップ・ドック・拡大カード・提案パネルに共通の外枠（2026-12-02）。
/// 以前は4か所が別々に、劇画・チョーク（提案のみガラス）だけを分岐し、版画・紙肌が
/// フラットと同じ見た目だった。面は、他のポップアップと同じ`popupCardDecoration`
/// （6スタイル対応。影は版画の硬い影だけ）に揃え、ガラスだけぼかしの面にする。
class StickerPanelSurface extends ConsumerWidget {
  const StickerPanelSurface({
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.expand = false,
    super.key,
  });

  final Widget child;
  final BorderRadius borderRadius;

  /// trueなら、親の大きさいっぱいに広げる（ガラスは中身へ緩い制約が渡るため）。
  final bool expand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uiStyle = ref.watch(appUiStyleProvider);
    final inner = Material(
      type: MaterialType.transparency,
      child: expand ? SizedBox.expand(child: child) : child,
    );
    if (uiStyle == AppUiStyle.glass) {
      return GlassSurface(
        variant: GlassVariant.floating,
        borderRadius: borderRadius,
        child: inner,
      );
    }
    // 劇画は、角を丸めない（直角の太枠）。
    final corners = uiStyle == AppUiStyle.gekiga
        ? BorderRadius.zero
        : borderRadius;
    return DecoratedBox(
      decoration: popupCardDecoration(
        context,
        Theme.of(context).brightness,
        uiStyle,
        radius: corners.topLeft.x,
        borderRadius: corners,
      ),
      child: appClipRRect(context, borderRadius: corners, child: inner),
    );
  }
}
