import '../theme/slant/slant_theme.dart';
import 'package:flutter/material.dart';

import '../models/app_ui_style.dart';
import 'gekiga/gekiga_theme.dart';
import 'block/block_theme.dart';
import 'chalk/chalk_paint.dart';
import 'chalk/chalk_theme.dart';
import 'gekiga/gekiga_colors.dart';
import '../widgets/kinari_surface.dart';
import 'glass/glass_colors.dart';

/// ボタン直下に`showMenu`で出す独自デザインのポップアップ（ピン留め
/// メッセージ・アルバム・ハンバーガーメニュー等）共通の背景・文字色・枠線。
/// `colorScheme.inverseSurface`/`onInverseSurface`はアクセントカラーを
/// seedにした`ColorScheme.fromSeed`から導出される為、アクセントカラー
/// 次第で視認性が落ちる為、アクセントカラーに一切依存しない固定色にする。
/// フラット/ガラスは同じ固定トーン（2026-08-31、両スタイルとも画面背景と
/// ほぼ同色になり視認性が低かった為、画面背景よりはっきり区別出来る
/// 中立グレー＋枠線に変更。ガラスもこの不透明な固定色に統一し、
/// `GlassSurface`の半透明パネルは使わない）。劇画は独自の固定パレット
/// （`GekigaColors.panel`/`onPanel`、黒背景＋白文字）を使う（2026-08-31、
/// 劇画もフラット用の中立グレーがそのまま使われ世界観から浮いていたため
/// 個別対応）。
/// （2026-08-30、`chat_screen.dart`の`_popupCardBackground`/
/// `_popupCardForeground`・`album_popup_content.dart`の同名関数として
/// 個別に重複実装されていたのを共通化、2026-08-31）。
Color popupCardBackground(Brightness brightness, AppUiStyle uiStyle) {
  if (uiStyle == AppUiStyle.gekiga) return GekigaColors.panel;
  // チョーク: 黒板より少し明るい面。
  if (uiStyle == AppUiStyle.chalk && brightness == Brightness.dark) {
    return ChalkColors.surface;
  }
  return brightness == Brightness.dark
      ? const Color(0xFF2C2C34)
      : const Color(0xFFE7E7EC);
}

Color popupCardForeground(
  BuildContext context,
  Brightness brightness,
  AppUiStyle uiStyle,
) {
  if (uiStyle == AppUiStyle.gekiga) return gekigaTextColor(context);
  return brightness == Brightness.dark
      ? GlassColors.darkForeground
      : GlassColors.lightForeground;
}

Color popupCardBorder(Brightness brightness, AppUiStyle uiStyle) {
  if (uiStyle == AppUiStyle.gekiga) return GekigaColors.onPanel;
  if (uiStyle == AppUiStyle.block) return BlockTheme.lineColor(brightness);
  // チョーク: 縁は、[ChalkBoxDecoration]が、チョークの線で描く。
  if (uiStyle == AppUiStyle.chalk) return Colors.transparent;
  return brightness == Brightness.dark
      ? Colors.white.withValues(alpha: 0.14)
      : Colors.black.withValues(alpha: 0.14);
}

/// ポップアップ内のカードの装飾（背景・枠・角丸16）。ブロックだけ、太枠に加えて
/// ぼかしの無い硬い影（このスタイルだけの例外）を付ける。紙肌は、枠線を付けず、へこんだ面
/// （既読のポップアップと同じ、2026-11-27、ユーザー指示）。
Decoration popupCardDecoration(
  BuildContext context,
  Brightness brightness,
  AppUiStyle uiStyle, {
  double radius = 16,
  BorderRadius? borderRadius,
}) {
  final corners = borderRadius ?? BorderRadius.circular(radius);
  if (uiStyle == AppUiStyle.kinari) {
    return KinariInsetDecoration(
      color: Theme.of(context).colorScheme.surface,
      radius: radius,
    );
  }
  // 斜陽: 辺が斜めの平行四辺形。
  if (uiStyle == AppUiStyle.slant) {
    // 地はテーマの面（背景を選ぶと、その色に合う面になる）、縁は、他の斜陽の箱と同じ白1.5px。
    // 以前は、他のスタイル向けの灰色の地と、薄い1pxの縁を渡していた。
    return slantDecoration(color: Theme.of(context).colorScheme.surface);
  }
  final isBlock = uiStyle == AppUiStyle.block;
  if (uiStyle == AppUiStyle.chalk) {
    return ChalkBoxDecoration(
      color: popupCardBackground(brightness, uiStyle),
      borderRadius: corners,
      lineColor: Theme.of(context).colorScheme.onSurface,
    );
  }
  return appBoxDecoration(
    context,
    color: popupCardBackground(brightness, uiStyle),
    border: Border.all(
      // フラットは、他の箱と同じアクセントカラーの線（2026-11-27）。
      color: uiStyle == AppUiStyle.flat
          ? Theme.of(context).colorScheme.primary
          : popupCardBorder(brightness, uiStyle),
      width: isBlock ? BlockTheme.borderWidth : 1,
    ),
    borderRadius: corners,
    boxShadow: isBlock
        ? BlockTheme.shadow(Theme.of(context).colorScheme.primary, brightness)
        : null,
  );
}
