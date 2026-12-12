import '../appearance_roles.dart';
import 'package:flutter/material.dart';

import '../../models/dark_variant.dart';

import 'glass_colors.dart';
import 'glass_theme_extras.dart';
import '../app_theme.dart';
import '../text_prominence_colors.dart';

/// ガラスUI用のThemeDataを組み立てる。[AppTheme]と同じくアクセントカラーを
/// seedにしてColorSchemeを導出するが、cardTheme/appBarTheme/dialogThemeは
/// 完全に透明にする。実際の「すりガラス」の見た目（ぼかし・半透明の塗り・
/// 縁の光彩）はThemeDataではなく`lib/widgets/glass/`のウィジェット
/// （[GlassSurface]等）が描画する為、ThemeData側は極力何も描かず
/// 邪魔をしないことに徹する。
class GlassTheme {
  GlassTheme._();

  static ThemeData light(
    Color accentColor, {
    Color? textColor,
    Color? onAccentColor,
    String? fontFamily,
    AppearancePalette? palette,
  }) => _build(
    accentColor,
    Brightness.light,
    fontFamily,
    textColor,
    onAccentColor,
    DarkVariant.standard,
    palette: palette,
  );

  static ThemeData dark(
    Color accentColor, {
    Color? textColor,
    Color? onAccentColor,
    String? fontFamily,
    DarkVariant variant = DarkVariant.standard,
    AppearancePalette? palette,
  }) => _build(
    accentColor,
    Brightness.dark,
    fontFamily,
    textColor,
    onAccentColor,
    variant,
    palette: palette,
  );

  static ThemeData _build(
    Color accentColor,
    Brightness brightness,
    String? fontFamily,
    Color? textColor,
    Color? onAccentColor,
    DarkVariant variant, {
    AppearancePalette? palette,
  }) {
    final pal = palette ?? variant.palette;
    final isDark = brightness == Brightness.dark;
    // ユーザーが設定タブで指定した文字色（未設定なら既存の固定色のまま、
    // 2026-09-14追加、フラットと同じ方針）。
    final resolvedTextColor =
        textColor ??
        (isDark ? TextProminence.darkPrimary : TextProminence.lightPrimary);
    final textSecondary = textColor == null
        ? (isDark
              ? TextProminence.darkSecondary
              : TextProminence.lightSecondary)
        : textColor.withValues(alpha: 0.82);
    final textTertiary = textColor == null
        ? (isDark ? TextProminence.darkTertiary : TextProminence.lightTertiary)
        : textColor.withValues(alpha: 0.6);
    // アクセントカラーが白に近い明るい色だと、決め打ちの白文字では
    // ボタン等が読めなくなる。アクセントカラー自体の明度から動的に
    // 計算するのではなく、ライトモードは黒・ダークモードは白という
    // 固定ルールに統一する（2026-08-29追加）。
    final onAccent = onAccentColor ?? (isDark ? Colors.white : Colors.black);

    var colorScheme = ColorScheme.fromSeed(
      seedColor: accentColor,
      brightness: brightness,
    ).copyWith(primary: accentColor, onPrimary: onAccent);
    // onSurface/onSurfaceVariant（文字・アイコン色）は、fromSeed任せだと
    // アクセントカラーの色相が乗って視認性が落ちる為、ライト/ダーク各1色の
    // 固定色に上書きする（2026-08-29追記、GlassColors.lightForeground/
    // darkForeground参照）。
    // surfaceContainer系ロール（PopupMenuButtonのメニュー背景は
    // surfaceContainer、Dialogの背景はsurfaceContainerHighを使う）も
    // 同様にfromSeedの既定（アクセントカラー由来）のまま上書きし忘れて
    // いた（2026-08-30修正）。背景寄りのLowest/LowはGlassColors.light/
    // darkBackgroundに、カード寄りのContainer/High/Highestは
    // GlassColors.light/darkSurfaceBaseに揃える。
    // onSurface/onSurfaceVariant（テキスト・アイコンの重要度Tier1/Tier2、
    // `text_prominence_colors.dart`参照）は以前onSurfaceと同一値にして
    // いたが、Discordのような「小さい要素ほど薄くなる」階調を導入する
    // ため、Tier1（Primary）/Tier2（Secondary）を分離する（2026-08-30）。
    // 値自体はTextProminenceの定数に統一し、`GlassColors.lightForeground`/
    // `darkForeground`と同じ値のTier1を維持することで見た目を変えない。
    if (isDark) {
      colorScheme = colorScheme.copyWith(
        surface: pal.glassBackground,
        surfaceContainerLowest: pal.glassBackground,
        surfaceContainerLow: pal.glassBackground,
        surfaceContainer: pal.glassSurface,
        surfaceContainerHigh: pal.glassSurface,
        surfaceContainerHighest: pal.glassSurface,
        onSurface: resolvedTextColor,
        onSurfaceVariant: textSecondary,
      );
    } else {
      colorScheme = colorScheme.copyWith(
        surface: palette?.background ?? GlassColors.lightBackground,
        surfaceContainerLowest:
            palette?.background ?? GlassColors.lightBackground,
        surfaceContainerLow: palette?.background ?? GlassColors.lightBackground,
        surfaceContainer: palette?.surface ?? GlassColors.lightSurfaceBase,
        surfaceContainerHigh: palette?.surface ?? GlassColors.lightSurfaceBase,
        surfaceContainerHighest:
            palette?.surface ?? GlassColors.lightSurfaceBase,
        onSurface: resolvedTextColor,
        onSurfaceVariant: textSecondary,
      );
    }
    final backgroundColor = isDark
        ? pal.glassBackground
        : (palette?.background ?? GlassColors.lightBackground);

    final extras = GlassThemeExtras(
      chromeBlurSigma: 20,
      floatingBlurSigma: 24,
      chromeTintAlpha: isDark ? 0.45 : 0.55,
      floatingTintAlpha: isDark ? 0.5 : 0.6,
      cardTintAlpha: isDark ? 0.6 : 0.72,
      edgeBorderBaseAlpha: 1.0,
      edgeBorderHighlightAlpha: 1.0,
      textTertiary: textTertiary,
    );

    // 押した時・ホバーの時だけ出す、薄い面（塗りの無いボタン用）。
    final glassOverlay = WidgetStateProperty.resolveWith<Color?>((states) {
      if (states.contains(WidgetState.pressed)) {
        return colorScheme.onSurface.withValues(alpha: 0.12);
      }
      if (states.contains(WidgetState.hovered) ||
          states.contains(WidgetState.focused)) {
        return colorScheme.onSurface.withValues(alpha: 0.08);
      }
      return null;
    });
    // アクセントで塗るボタンの共通の作り（FilledButton・ElevatedButton）。
    final glassFilledStyle = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith<Color?>(
        (states) => states.contains(WidgetState.disabled)
            ? colorScheme.onSurface.withValues(alpha: 0.12)
            : accentColor.withValues(alpha: 0.45),
      ),
      foregroundColor: WidgetStateProperty.resolveWith<Color?>(
        (states) => states.contains(WidgetState.disabled)
            ? colorScheme.onSurface.withValues(alpha: 0.38)
            : onAccent,
      ),
      overlayColor: glassOverlay,
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      side: WidgetStateProperty.resolveWith<BorderSide?>(
        (states) => states.contains(WidgetState.disabled)
            ? null
            : BorderSide(color: accentColor),
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: backgroundColor,
      colorScheme: colorScheme,
      visualDensity: VisualDensity.comfortable,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PopSlidePageTransitionsBuilder(),
          TargetPlatform.iOS: PopSlidePageTransitionsBuilder(),
          TargetPlatform.macOS: PopSlidePageTransitionsBuilder(),
          TargetPlatform.windows: PopSlidePageTransitionsBuilder(),
          TargetPlatform.linux: PopSlidePageTransitionsBuilder(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: null,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: const CardThemeData(
        color: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
      // 確認ダイアログのような短い文言のみのAlertDialogが、アクション行の
      // 幅に引っ張られて横長・縦潰れになる問題（2026-09-01発覚）を避ける為、
      // ダイアログ全体の最大幅を統一する（フラットと同じ値）。
      // 背景は、半透明の面にする（2026-12-05）。以前は透明で、`GlassAlertDialog`・
      // `glassAwareDialog`が自前の`GlassSurface`で包む前提だったが、素の`AlertDialog`・`Dialog`が
      // 残る所（「この端末にアカウントを保存しますか？」など）では、面が無く、文字が背景に直に
      // 乗っていた。包む側は、`backgroundColor: Colors.transparent`を自分で指定しているので、
      // 二重にはならない。ぼかしは素の`Dialog`では出せない為、読める濃さの半透明にする。
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh.withValues(
          alpha: 0.94,
        ),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        constraints: const BoxConstraints(maxWidth: 400),
      ),
      // ボタンは、面（`GlassSurface`）と同じく、半透明にする（2026-12-12、ユーザー指示）。
      // 塗りは、一覧の選択中の塗り（[glassSelectedChipFill]）と同じ、アクセントの45%。縁は
      // アクセントそのままの細い線で、輪郭を保つ。文字は、設定の「アクセント上の文字色」
      // （`onPrimary`）。影は使わない（CLAUDE.mdの方針）。
      // 妥協: 理想は、面と同じく、背景のぼかしも掛けること。だが`ButtonStyle`はぼかしを持てず、
      // 約180箇所のボタンを`BackdropFilter`で包むのは、性能と構造の変更が大きい。そのため、
      // ぼかしは無く、半透明の塗りと縁だけで表す。見える違いは、ボタンの裏の背景がぼけずに透ける
      // こと。
      filledButtonTheme: FilledButtonThemeData(style: glassFilledStyle),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: glassFilledStyle.copyWith(
          minimumSize: const WidgetStatePropertyAll(Size.fromHeight(52)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: accentColor),
            ),
          ),
        ),
      ),
      // TextButtonの文字色はMaterial3既定だとcolorScheme.primary（アクセント
      // カラー）になる。確認ダイアログの「キャンセル」等の文字がアクセント
      // カラーになり視認性を欠く問題を避けるため中立色（onSurface）に固定する
      // （フラットと同じ方針、CLAUDE.md参照）。塗りは持たず、押した時とホバーの時だけ薄い面を出す。
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
        ).copyWith(overlayColor: glassOverlay),
      ),
      // OutlinedButtonも同じ理由（CLAUDE.md参照）で中立色に固定する。
      // これが未指定だったため「QRコードを読み取る」ボタン等の文字色が
      // Material3既定のcolorScheme.primary（アクセントカラー）のままになり
      // 視認性を欠いていた（2026-09-14発覚、フラットと同じ修正）。
      // 2026-12-12: 縁をアクセントにし、背景を薄い半透明にした。
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              foregroundColor: colorScheme.onSurface,
              backgroundColor: colorScheme.surface.withValues(alpha: 0.35),
              side: BorderSide(color: accentColor),
            ).copyWith(
              overlayColor: glassOverlay,
              // 無効の時も、縁と背景は残し、文字だけ薄くなる。
              side: WidgetStatePropertyAll(BorderSide(color: accentColor)),
            ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(overlayColor: glassOverlay),
      ),
      // チップ（`ChoiceChip`など）も、ボタンと同じく半透明にする（2026-12-12、ユーザー指示）。
      // 選択中は、アクセントの45%の塗りと、アクセントの縁。文字は`onPrimary`。
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surface.withValues(alpha: 0.35),
        selectedColor: accentColor.withValues(alpha: 0.45),
        disabledColor: colorScheme.onSurface.withValues(alpha: 0.08),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        pressElevation: 0,
        shadowColor: Colors.transparent,
        checkmarkColor: onAccent,
        labelStyle: TextStyle(color: colorScheme.onSurface),
        secondaryLabelStyle: TextStyle(color: onAccent),
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected)
                ? accentColor
                : colorScheme.onSurface.withValues(alpha: 0.28),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accentColor.withValues(alpha: 0.45),
        foregroundColor: onAccent,
        elevation: 0,
        highlightElevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        shape: CircleBorder(side: BorderSide(color: accentColor)),
      ),
      // ホバーで文言を出さない方針（CLAUDE.md）をFlutter標準ウィジェット
      // （DatePicker/TimePickerの入力方法切替ボタン等）にも適用する為の
      // 回避策。Tooltipを恒久的に無効化するAPIは無い為、実用上出現しない
      // 長さまでwaitDurationを伸ばす（2026-09-07追加）。
      tooltipTheme: const TooltipThemeData(waitDuration: Duration(days: 365)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor:
            (isDark
                    ? pal.glassSurface
                    : (palette?.surface ?? GlassColors.lightSurfaceBase))
                .withValues(alpha: extras.cardTintAlpha),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: accentColor.withValues(alpha: extras.edgeBorderBaseAlpha),
          ),
        ),
      ),
      // テキスト入力欄の選択ハイライト色。未指定だとMaterial既定の
      // colorScheme.primary基準になり、意図せず白になる場合があったため
      // アクセントカラーを明示する（フラットと同じ方針、2026-09-14追加）。
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: accentColor,
        selectionColor: accentColor.withValues(alpha: 0.35),
        selectionHandleColor: accentColor,
      ),
      textTheme: (isDark ? ThemeData.dark() : ThemeData.light()).textTheme
          .apply(
            bodyColor: colorScheme.onSurface,
            displayColor: colorScheme.onSurface,
            fontFamily: fontFamily,
          ),
      extensions: [
        extras,
        // 色の役割。ガラスの背景は、専用のパレットの値。
        AppearanceRoles(
          isDark || palette != null
              ? AppearancePalette(
                  background: pal.glassBackground,
                  surface: pal.glassSurface,
                  glassBackground: pal.glassBackground,
                  glassSurface: pal.glassSurface,
                )
              : AppearancePalette.fromBackground(GlassColors.lightBackground),
        ),
      ],
    );
  }
}
