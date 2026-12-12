import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_ui_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../theme/block/block_theme.dart';
import '../../theme/gekiga/gekiga_colors.dart';
import '../../theme/slant/slant_theme.dart';

/// 2色のコントラスト比（WCAG）。[a]・[b]は不透明な色。
double toggleContrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// [bg]の上で最も読める、白か黒。
Color toggleReadableOn(Color bg) =>
    toggleContrast(Colors.white, bg) >= toggleContrast(Colors.black, bg)
    ? Colors.white
    : Colors.black;

/// [preferred]が[bg]の上で3:1以上で読めればそれを、読めなければ白か黒を返す。
/// アクセントカラーのように、明るさが決まらない色を、線や印に使う時に通す。
Color toggleLegibleOn(Color bg, Color preferred) =>
    toggleContrast(preferred, bg) >= 3 ? preferred : toggleReadableOn(bg);

/// トグル類（スイッチ・チェックボックス・ラジオ）の色。UIスタイル毎に決める
/// （2026-11-05）。文字にアクセントカラーは使わず、アクセントは塗りにだけ使う。
class ToggleColors {
  const ToggleColors({
    required this.onFill,
    required this.offFill,
    required this.onThumb,
    required this.offThumb,
    required this.border,
    required this.borderWidth,
    required this.check,
    this.checkOnFill,
    this.recessed = false,
  });

  /// オンの時の塗り（トラック・チェックボックスの面）。
  final Color onFill;
  final Color offFill;

  /// つまみ・チェック・ラジオの中の丸の色。
  final Color onThumb;
  final Color offThumb;
  final Color border;
  final double borderWidth;

  /// オンのつまみ・面の上に描くチェックの色。
  final Color check;

  /// オンの面（チェックボックスの塗り）の上に描くチェックの色。nullなら`onThumb`。
  final Color? checkOnFill;

  /// 溝とつまみを、へこませて描くか（紙肌）。
  final bool recessed;

  static ToggleColors of(
    BuildContext context,
    WidgetRef ref, {
    bool onDark = false,
  }) {
    final style = ref.watch(appUiStyleProvider);
    final scheme = Theme.of(context).colorScheme;
    final accent = scheme.primary;
    // オンのつまみ（丸）は、設定の「アクセント上」のフォントカラー（`onPrimary`）と同じにする
    // （2026-12-10、ユーザー指示）。劇画は白黒固定でアクセントを使わない。
    final onAccent = scheme.onPrimary;
    switch (style) {
      case AppUiStyle.gekiga:
        // 黒いタイル（選択行など）の上では白黒を反転する。
        if (onDark) {
          return const ToggleColors(
            onFill: GekigaColors.onPanel,
            offFill: GekigaColors.panel,
            onThumb: GekigaColors.panel,
            offThumb: GekigaColors.onPanel,
            border: GekigaColors.onPanel,
            borderWidth: 2.5,
            check: GekigaColors.onPanel,
          );
        }
        return const ToggleColors(
          onFill: GekigaColors.panel,
          offFill: GekigaColors.onPanel,
          onThumb: GekigaColors.onPanel,
          offThumb: GekigaColors.panel,
          border: GekigaColors.panel,
          borderWidth: 2.5,
          check: GekigaColors.panel,
        );
      case AppUiStyle.glass:
        // 半透明の面は、背景の面に重ねた色で、読みやすさを決める。
        final surface = scheme.surface;
        final onFillSolid = Color.alphaBlend(
          accent.withValues(alpha: 0.8),
          surface,
        );
        final thumbOn = scheme.onPrimary;
        return ToggleColors(
          // つまみはアクセント上の色で固定のため、トラックの透け具合を下げ、つまみとの比を保つ。
          onFill: accent.withValues(alpha: 0.8),
          offFill: scheme.onSurface.withValues(alpha: 0.14),
          onThumb: thumbOn,
          // 白だと、明るい背景でオフの溝に溶ける。背景の文字色で、溝と見分ける。
          offThumb: scheme.onSurface.withValues(alpha: 0.6),
          border: scheme.onSurface.withValues(alpha: 0.28),
          borderWidth: 1,
          check: toggleLegibleOn(thumbOn, accent),
          checkOnFill: toggleReadableOn(onFillSolid),
        );
      case AppUiStyle.chalk:
      case AppUiStyle.block:
        final line = BlockTheme.lineColor(scheme.brightness);
        // オン=アクセントの面（つまみは黒＋白いチェック）、オフ=白い面（つまみは黒）で、
        // 背景の淡い色と見分けがつくようにする。チェックはつまみ（黒/明るい線）の上に
        // 描くので反対色にする。チェックボックスのチェックは`onThumb`（面の上）を使う。
        final isDark = scheme.brightness == Brightness.dark;
        final thumbOn = scheme.onPrimary;
        return ToggleColors(
          onFill: accent,
          offFill: isDark ? const Color(0xFF2A2A2A) : Colors.white,
          onThumb: thumbOn,
          offThumb: line,
          border: line,
          borderWidth: BlockTheme.borderWidth,
          check: toggleLegibleOn(thumbOn, accent),
          checkOnFill: toggleReadableOn(accent),
        );
      case AppUiStyle.kinari:
        // へこんだトラックに、へこんだ紙色のつまみ。
        // 暗い背景を選んだ時は、つまみを明るい色（文字色）にし、トラックをより深くへこませて、
        // 背景と見分けがつくようにする。
        final dark = scheme.surface.computeLuminance() < 0.4;
        final paper = dark
            ? Color.lerp(scheme.onSurface, scheme.surface, 0.1)!
            : Color.lerp(scheme.surface, Colors.white, 0.7)!;
        // 妥協（2026-12-10）: 明るい背景では、オフのつまみと溝の比を3:1にできない。理想は
        // 他のスタイルと同じ3:1だが、紙肌は「紙色のへこみ」が見た目の核で、3:1にすると溝が
        // 濃い茶色になり世界観が崩れる。そのため溝を少し濃く、つまみを白寄りにして約1.5:1に
        // 留め、差は内側の影と枠で補う。利用者には、オフの溝が従来よりやや濃く見える。
        final thumbOn = scheme.onPrimary;
        return ToggleColors(
          onFill: accent,
          offFill: dark
              ? Color.lerp(scheme.surface, Colors.black, 0.45)!
              : Color.lerp(scheme.surface, Colors.black, 0.16)!,
          onThumb: thumbOn,
          offThumb: paper,
          border: scheme.onSurface.withValues(alpha: dark ? 0.55 : 0.3),
          borderWidth: 1,
          check: toggleLegibleOn(thumbOn, accent),
          checkOnFill: toggleReadableOn(accent),
          recessed: true,
        );
      case AppUiStyle.flat:
      case AppUiStyle.slant:
        return ToggleColors(
          onFill: accent,
          offFill: scheme.onSurface.withValues(alpha: 0.12),
          onThumb: onAccent,
          offThumb: scheme.onSurface.withValues(alpha: 0.55),
          // 斜陽は、全ての箱と同じ白い縁（2026-12-12）。背景が明るい時は、斜陽の縁の色に従う。
          border: style == AppUiStyle.slant
              ? SlantColors.edge
              : scheme.onSurface.withValues(alpha: 0.35),
          borderWidth: 1.5,
          check: toggleLegibleOn(onAccent, accent),
          checkOnFill: onAccent,
        );
    }
  }
}

/// 動きの長さはUIスタイルによらず全て同じ（2026-11-05、ユーザー指示）。
Duration toggleDurationFor(WidgetRef ref, Duration spring) => spring;
