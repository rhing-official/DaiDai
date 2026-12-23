import 'package:flutter/material.dart';

import '../../models/dark_variant.dart';
import '../../widgets/kinari_surface.dart';
import '../app_theme.dart';

/// 「紙肌」スタイルの固定色（2026-11-26）。紙色の地に、濃紺の線・文字。
class KinariColors {
  KinariColors._();

  /// 紙（背景）。
  static const paper = Color(0xFFEFE9DD);

  /// 紙より少し濃い面（カード・ダイアログ）。
  static const surface = Color(0xFFE6DFD0);

  /// 濃紺（線・文字・アイコン）。
  static const ink = Color(0xFF1F2A5A);
}

/// 現在のテーマが紙肌か（部品の出し分け用、2026-11-27）。
class KinariThemeMarker extends ThemeExtension<KinariThemeMarker> {
  const KinariThemeMarker();

  @override
  KinariThemeMarker copyWith() => this;

  @override
  KinariThemeMarker lerp(ThemeExtension<KinariThemeMarker>? other, double t) =>
      this;
}

bool isKinariTheme(BuildContext context) =>
    Theme.of(context).extension<KinariThemeMarker>() != null;

/// 紙肌スタイルのThemeData。ライト/ダークによらず、紙の色に固定する。
class KinariTheme {
  KinariTheme._();

  /// 背景に応じた線・文字の色。暗い背景では、明るい色にする。
  static Color inkFor(Color background) =>
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark
      ? const Color(0xFFEDE8DC)
      : KinariColors.ink;

  /// [background]を渡すと、紙の代わりに、その色の背景で描く（設定>背景）。
  static ThemeData build(
    Color accentColor,
    String? fontFamily, {
    Color? background,
    Color? textColor,
    Color? onAccentColor,
  }) {
    // 標準の「アクセント上の色」（#EFEFF1、少し灰色がかった白）は、紙肌の地の上で、くすんだ
    // クリーム色に見える。標準のままなら、純白にする（自分で選んだ色は、そのまま）。
    if (onAccentColor == const Color(0xFFEFEFF1)) {
      onAccentColor = Colors.white;
    }
    var palette = background == null
        ? const AppearancePalette(
            background: KinariColors.paper,
            surface: KinariColors.surface,
            glassBackground: KinariColors.paper,
            glassSurface: KinariColors.surface,
          )
        : AppearancePalette.fromBackground(background);
    // 暗い背景では、面を、背景から白へ12%寄せる。標準の7%では、へこみが背景に沈む（2026-12-13）。
    final darkBg = inkFor(palette.background) != KinariColors.ink;
    if (background != null && darkBg) {
      palette = AppearancePalette.fromBackground(
        background,
        surface: Color.lerp(palette.background, Colors.white, 0.12),
      );
    }
    // アクセントカラーが半透明（8桁の色）だと、塗りが下のへこみ・下のアイコンと混ざり、白い
    // アイコンが灰色（下の濃紺のアイコンが2割透ける）に見える。見た目の色は変えず、紙の面の上に
    // 重ねた不透明な色にする（2026-11-27、原因は、アクセントの透明度が0.8だったこと）。
    if (accentColor.a < 1) {
      accentColor = Color.alphaBlend(accentColor, palette.surface);
    }
    final ink = inkFor(palette.background);
    final dark = ink != KinariColors.ink;
    // 設定のフォントカラー（適用済みのものだけ）。線と縁は[ink]のまま、文字だけを変える。
    final textInk = textColor ?? ink;
    final base = dark
        ? AppTheme.dark(
            accentColor,
            textColor: textInk,
            onAccentColor: onAccentColor,
            fontFamily: fontFamily,
            palette: palette,
          )
        : AppTheme.light(
            accentColor,
            textColor: textInk,
            onAccentColor: onAccentColor,
            fontFamily: fontFamily,
            palette: palette,
          );
    // 面の縁は、濃紺の細い線（1px、少し透かす）。影は使わない。
    RoundedRectangleBorder shape(double radius) => RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: ink.withValues(alpha: darkBg ? 0.55 : 0.4)),
    );
    OutlineInputBorder field(Color color, double width) =>
        KinariInsetInputBorder(
          borderSide: BorderSide(color: color, width: width),
        );
    // ポップアップは、へこんだ面（少し濃い紙色に、内側の影）。
    final popupColor = Color.lerp(
      palette.surface,
      Colors.black,
      darkBg ? 0.0 : 0.04,
    );
    // 線は付けない（既読のポップアップと同じ、へこみだけ、2026-11-27、ユーザー指示）。
    KinariInsetBorder insetShape(double radius) =>
        KinariInsetBorder(borderRadius: BorderRadius.circular(radius));
    final onAccent =
        onAccentColor ??
        (ThemeData.estimateBrightnessForColor(accentColor) == Brightness.dark
            ? Colors.white
            : Colors.black);
    return base.copyWith(
      extensions: [...base.extensions.values, const KinariThemeMarker()],
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: KinariInsetBorder(
          borderRadius: BorderRadius.circular(16),
          side: shape(16).side,
        ),
      ),
      dialogTheme: DialogThemeData(
        constraints: const BoxConstraints(maxWidth: 400),
        backgroundColor: popupColor,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: insetShape(24),
      ),
      // アクセントカラーのボタンは、浮かせず、へこませる（影ではなく、内側の影と明かり）。
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: onAccent,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          minimumSize: const Size.fromHeight(52),
          shape: KinariInsetBorder(
            borderRadius: BorderRadius.circular(16),
            depth: 2.2,
            light: 0.3,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: onAccent,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          shape: KinariInsetBorder(
            borderRadius: BorderRadius.circular(20),
            depth: 2.2,
            light: 0.3,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accentColor,
        foregroundColor: onAccent,
        elevation: 0,
        highlightElevation: 0,
        shape: KinariInsetBorder(
          borderRadius: BorderRadius.circular(28),
          depth: 2.2,
          light: 0.3,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: popupColor,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: insetShape(12),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: popupColor,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: const KinariInsetBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(popupColor),
          elevation: const WidgetStatePropertyAll(0),
          shape: WidgetStatePropertyAll(insetShape(12)),
        ),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(popupColor),
          elevation: const WidgetStatePropertyAll(0),
          shape: WidgetStatePropertyAll(insetShape(12)),
        ),
      ),
      // 面や縁を持つ部品は、全てへこませる（2026-12-07）。
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: (base.outlinedButtonTheme.style ?? const ButtonStyle()).copyWith(
          shape: WidgetStatePropertyAll(insetShape(20)),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        elevation: 0,
        pressElevation: 0,
        shadowColor: Colors.transparent,
        selectedShadowColor: Colors.transparent,
        shape: KinariInsetBorder(
          borderRadius: BorderRadius.circular(12),
          side: shape(12).side,
        ),
      ),
      snackBarTheme: base.snackBarTheme.copyWith(
        elevation: 0,
        shape: insetShape(8),
      ),
      checkboxTheme: base.checkboxTheme.copyWith(
        shape: KinariInsetBorder(borderRadius: BorderRadius.circular(3)),
      ),
      sliderTheme: base.sliderTheme.copyWith(
        thumbShape: const RoundSliderThumbShape(
          elevation: 0,
          pressedElevation: 0,
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        // へこんだ面（紙より濃い色）に、細い縁。
        filled: true,
        fillColor: Color.lerp(
          palette.surface,
          Colors.black,
          darkBg ? 0.0 : 0.06,
        ),
        border: field(ink.withValues(alpha: 0.25), 1),
        enabledBorder: field(ink.withValues(alpha: 0.25), 1),
        focusedBorder: field(ink.withValues(alpha: 0.8), 1.4),
      ),
      dividerTheme: DividerThemeData(
        color: ink.withValues(alpha: 0.18),
        thickness: 1,
        space: 1,
      ),
    );
  }
}
