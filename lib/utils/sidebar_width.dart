import 'package:flutter/material.dart';

import '../models/app_ui_style.dart';
import '../providers/text_size_provider.dart';

/// 設定・身だしなみ・語らい（コンピューター）のサイドバーの幅。3画面は区切り線のx座標を
/// そろえる為、全て[sidebarWidthFor]で幅を決める（2026-08-14に260pxで統一）。
///
/// 2026-11-06: フォントサイズ別に変える。以前の標準（260px）を「大」の幅とし、「小」「中」は
/// それより狭く定義した（小200・中230・大260）。
///
/// 2026-11-12: 語らいの「一対／広場」タブ行（`talks_tab.dart`）が小でも23px溢れた為（余白・
/// ボタン分を除くと90pxしか残らず、タブは約113px要る）、小230・中270・大310へ広げた。
///
/// 2026-11-26: 項目のブロックを約20%長くするため小276・中324・大372へ広げたが、全スタイルで
/// ブロックを文字の幅に合わせる方針にしたため、同日、元の小230・中270・大310へ戻した。
///
/// 2026-12-10: 特小・特大を足した。特小は小より狭く210、特大は大より広く350。
const double kSidebarWidthExtraSmall = 210.0;
const double kSidebarWidthSmall = 230.0;
const double kSidebarWidthMedium = 270.0;
const double kSidebarWidthLarge = 310.0;
const double kSidebarWidthExtraLarge = 350.0;

/// フォントサイズ[size]に対応するサイドバーの標準幅。
double sidebarWidthFor(AppTextSize size) => switch (size) {
  AppTextSize.xsmall => kSidebarWidthExtraSmall,
  AppTextSize.xlarge => kSidebarWidthExtraLarge,
  AppTextSize.small => kSidebarWidthSmall,
  AppTextSize.medium => kSidebarWidthMedium,
  AppTextSize.large => kSidebarWidthLarge,
};

/// 倍率[scale]に対応する幅。5段階の値の間は線形に補間する。フォントサイズを変えている間、
/// 文字の拡縮と同じ倍率で、幅も動かす為に使う（2026-12-10）。
double sidebarWidthForScale(double scale) {
  final steps = AppTextSize.values;
  if (scale <= steps.first.scale) return sidebarWidthFor(steps.first);
  if (scale >= steps.last.scale) return sidebarWidthFor(steps.last);
  for (var i = 0; i < steps.length - 1; i++) {
    final a = steps[i];
    final b = steps[i + 1];
    if (scale <= b.scale) {
      final t = (scale - a.scale) / (b.scale - a.scale);
      return sidebarWidthFor(a) + (sidebarWidthFor(b) - sidebarWidthFor(a)) * t;
    }
  }
  return sidebarWidthFor(steps.last);
}

/// 設定・身だしなみで、項目の箱の見える右端から、区切り線までの距離（2026-12-05、ユーザー指示）。
/// 全てのデザインで同じにする。影や太枠も、見える右端に数える。
const double kSidebarBoxToDividerGap = 12.0;

/// 設定・身だしなみのサイドバーの左端から、項目の箱の左端までの距離と、箱の右端からはみ出す
/// 影・太枠の幅。一覧の余白は8。版画・チョークは、項目の外側の余白が左2付く。右は、硬い影が4。
/// 劇画は、白い枠が約3。紙肌のへこみの影は約2。
({double left, double overhang}) _boxEdges(AppUiStyle style) => switch (style) {
  AppUiStyle.block || AppUiStyle.chalk => (left: 10, overhang: 4),
  AppUiStyle.gekiga => (left: 8, overhang: 3),
  AppUiStyle.kinari => (left: 8, overhang: 2),
  AppUiStyle.flat ||
  AppUiStyle.glass ||
  AppUiStyle.slant => (left: 8, overhang: 1),
};

/// 項目の中で、文字以外が占める固有の幅（実測）。`ListTile`は、左右16の余白とアイコン24と間16で
/// 72。劇画は独自の項目で、左右12の余白、アイコン24、間10で58。
double _tileChrome(AppUiStyle style) =>
    style == AppUiStyle.gekiga ? 12 * 2 + 24 + 10 : 16 * 2 + 24 + 16;

/// 文字の幅に合わせて縮めた項目の箱（`blockFitWidth`）が足す余裕。劇画は縮めず、囲みも縮めない。
const double _kFitSlack = 32;

/// 設定・身だしなみのサイドバーが、これより狭くならない幅。
const double kCategorySidebarMinWidth = 140.0;

/// 設定・身だしなみのサイドバーの幅（2026-12-05、ユーザー指示）。項目の箱の見える右端から区切り線
/// までを、全てのデザインで[kSidebarBoxToDividerGap]にそろえる。箱の幅は、最長の項目名の実寸に、
/// 項目の作りの幅を足して出す。言語・文字サイズが変わっても、文字に合う。標準の幅
/// （[sidebarWidthFor]）を超えない。語らいのサイドバーは、この関数を使わない。
double categorySidebarWidth(
  BuildContext context, {
  required AppUiStyle style,
  required AppTextSize size,
  required bool ring,
  required Iterable<String> titles,
  double? scale,
}) {
  final theme = Theme.of(context).textTheme;
  final base = style == AppUiStyle.gekiga ? theme.titleMedium : theme.bodyLarge;
  final scaler = MediaQuery.textScalerOf(context);
  var widest = 0.0;
  for (final title in titles) {
    final painter = TextPainter(
      text: TextSpan(text: title, style: base),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    if (painter.width > widest) widest = painter.width;
    painter.dispose();
  }
  final content = widest.ceilToDouble() + _tileChrome(style);
  final double wanted;
  if (ring) {
    // 囲みの大きなブロックは、内側に12ずつの余白を持ち、項目は縮めない。線の箱（14）の中央に
    // 線があるので、線の左に7が既に有る。
    wanted = content + 24 + (kSidebarBoxToDividerGap - 7);
  } else {
    final edges = _boxEdges(style);
    final fit = style == AppUiStyle.gekiga ? 0.0 : _kFitSlack;
    wanted =
        edges.left + content + fit + edges.overhang + kSidebarBoxToDividerGap;
  }
  return wanted.clamp(
    kCategorySidebarMinWidth,
    scale == null ? sidebarWidthFor(size) : sidebarWidthForScale(scale),
  );
}
