import '../theme/slant/slant_theme.dart';
import 'package:flutter/material.dart';

import '../theme/block/block_theme.dart';
import '../theme/chalk/chalk_theme.dart';
import '../theme/gekiga/gekiga_theme.dart';
import '../theme/glass/glass_theme_extras.dart';
import '../theme/kinari/kinari_theme.dart';
import 'chalk_banner.dart';
import 'glass/glass_surface.dart';
import 'kinari_surface.dart';

/// アクセントカラーの面の上で、文字・アイコン・ボタンを読める色にする（2026-12-07）。
/// テーマは、ボタンの文字を面の反対色に固定しているので、バナーの中だけ置き換える。
/// 塗りのボタンは、アクセントカラーの面に埋もれないよう、面の色の地にする。
Widget accentBannerContent(BuildContext context, Widget child) {
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final fg = scheme.onPrimary;
  final faded = fg.withValues(alpha: 0.5);
  return Theme(
    data: theme.copyWith(
      textTheme: theme.textTheme.apply(bodyColor: fg, displayColor: fg),
      iconTheme: theme.iconTheme.copyWith(color: fg),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: fg,
          disabledForegroundColor: faded,
        ).merge(theme.textButtonTheme.style),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: fg,
          disabledForegroundColor: faded,
          side: BorderSide(color: fg),
        ).merge(theme.outlinedButtonTheme.style),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
        ).merge(theme.filledButtonTheme.style),
      ),
    ),
    child: DefaultTextStyle.merge(
      style: TextStyle(color: fg),
      child: IconTheme.merge(
        data: IconThemeData(color: fg),
        child: child,
      ),
    ),
  );
}

/// メッセージ画面や一覧の上の、横いっぱいのバナーの外側（2026-12-07）。タスクバナーと同じ
/// 作りで、アクセントカラーを付ける。チョークは塗らず、アクセントカラーの線で囲む。劇画は
/// アクセントカラーを持たないので、[gekiga]の面にする。
class AccentBannerSurface extends StatelessWidget {
  const AccentBannerSurface({required this.child, this.gekiga, super.key});

  final Widget child;

  /// 劇画の時の外側。指定しなければ、少し濃い面。
  final Widget Function(Widget child)? gekiga;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (isGekigaTheme(context)) {
      return gekiga?.call(child) ??
          Material(color: scheme.surfaceContainerHighest, child: child);
    }
    if (isChalkTheme(context)) return ChalkBannerFrame(child: child);
    // 中身は透明なMaterialの上に置き、面の色がボタンの波紋を覆わないようにする。
    final content = Material(
      type: MaterialType.transparency,
      child: Builder(builder: (inner) => accentBannerContent(inner, child)),
    );
    if (isKinariTheme(context)) return KinariBannerFrame(child: content);
    if (theme.extension<GlassThemeExtras>() != null) {
      return GlassSurface(
        variant: GlassVariant.chrome,
        borderRadius: BorderRadius.zero,
        enableEdgeStroke: false,
        child: Material(
          color: scheme.primary.withValues(alpha: 0.55),
          child: content,
        ),
      );
    }
    if (isSlantTheme(context)) {
      return SlantBannerFrame(color: scheme.primary, child: content);
    }
    final block = isBlockTheme(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: block
              ? (theme.brightness == Brightness.dark
                    ? BlockTheme.darkLine
                    : BlockTheme.lightLine)
              : scheme.outlineVariant,
          width: block ? BlockTheme.borderWidth : 1,
        ),
      ),
      child: Material(color: scheme.primary, child: content),
    );
  }
}
