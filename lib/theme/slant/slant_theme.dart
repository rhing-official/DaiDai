import 'package:flutter/material.dart';

import '../../models/dark_variant.dart';
import '../app_theme.dart';

export 'slant_surface.dart';

/// 「斜陽」スタイルの固定色（2026-12-12）。赤・黒・白に、水色の小さな差し色。参考動画の画素から測った。
class SlantColors {
  SlantColors._();

  /// 地。純黒は避け、ほぼ黒。
  static const background = Color(0xFF0B0B0B);

  /// 面（カード・ダイアログ）。
  static const surface = Color(0xFF181818);

  /// 文字・線の白。
  static const ink = Color(0xFFF4F4F4);

  /// 明るい背景を選んだ時の、文字・線の黒。
  static const inkOnLight = Color(0xFF161616);

  /// 今の縁の色。既定の縁（[ink]）は、背景が明るい時に、この色へ読み替えて描く。
  ///
  /// 理想は、縁の色をテーマから読むこと。だが、[ShapeBorder]は描く時に`BuildContext`を持たず、
  /// 既定値が`const`の`SlantBorder()`は、全ての箱に散らばっている。全てに色を渡す書き換えは
  /// 範囲が大き過ぎる為、設定>背景を変えた時にテーマを組む所（[SlantTheme.build]）が、この
  /// 値を更新する作りにした。背景が暗い⇔明るいで切り替えた直後、縁だけの箱（塗りの無い枠）は、
  /// 次に描き直されるまで、前の色のままに見えることがある。
  static Color edge = ink;

  /// 画面の赤（動画の画面の赤）と、選ばれた帯の赤。
  static const red = Color(0xFFD80000);
  static const redSelected = Color(0xFFFA0000);

  /// 小さな差し色の水色。
  static const cyan = Color(0xFF3FD8F0);
}

/// 現在のテーマが斜陽か（部品の出し分け用）。
class SlantThemeMarker extends ThemeExtension<SlantThemeMarker> {
  const SlantThemeMarker();

  @override
  SlantThemeMarker copyWith() => this;

  @override
  SlantThemeMarker lerp(ThemeExtension<SlantThemeMarker>? other, double t) =>
      this;
}

bool isSlantTheme(BuildContext context) =>
    Theme.of(context).extension<SlantThemeMarker>() != null;

/// 斜陽スタイルのThemeData。ライト/ダークによらず、黒の地に固定する。
///
/// 第1段階（2026-12-12）は、色と、面の形（角を切り落とした白い縁の面）だけ。参考動画の、傾いた
/// 平行四辺形の面と、白黒の二重の縁取りは、各部品の形を変える作業で、段階的に行う。ここでの
/// 切り落とした角（[BeveledRectangleBorder]）は、その傾きの、テーマで出来る近似。
class SlantTheme {
  SlantTheme._();

  static ThemeData build(
    Color accentColor,
    String? fontFamily, {
    Color? background,
    Color? textColor,
    Color? onAccentColor,
  }) {
    // 背景は、設定>背景で選んだ色。無ければ、斜陽の黒。明るさで、文字・線を白か黒にする。
    final palette = background == null
        ? const AppearancePalette(
            background: SlantColors.background,
            surface: SlantColors.surface,
            glassBackground: SlantColors.background,
            glassSurface: SlantColors.surface,
          )
        : AppearancePalette.fromBackground(background);
    final isDark =
        ThemeData.estimateBrightnessForColor(palette.background) ==
        Brightness.dark;
    final ink = isDark ? SlantColors.ink : SlantColors.inkOnLight;
    SlantColors.edge = ink;
    // 設定のフォントカラー（適用済みのものだけ）。線と縁は[ink]のまま、文字だけを変える。
    final textInk = textColor ?? ink;
    final base = isDark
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
    final edge = BorderSide(color: ink, width: 1.5);
    // 全ての面は、辺が斜めの平行四辺形（ずれは固定のピクセル）。
    SlantBorder cut(double _) => SlantBorder(side: edge);
    final onAccent =
        onAccentColor ??
        (ThemeData.estimateBrightnessForColor(accentColor) == Brightness.dark
            ? Colors.white
            : Colors.black);
    return base.copyWith(
      extensions: [...base.extensions.values, const SlantThemeMarker()],
      // 入力欄も、辺が斜めの枠。入力中は、アクセントカラーで太くする。
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        border: WidgetStateInputBorder.resolveWith(
          (states) => SlantInputBorder(
            borderSide: BorderSide(
              color: states.contains(WidgetState.focused)
                  ? accentColor
                  : SlantColors.ink,
              width: states.contains(WidgetState.focused) ? 2 : 1.5,
            ),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: cut(14),
      ),
      dialogTheme: DialogThemeData(
        constraints: const BoxConstraints(maxWidth: 400),
        backgroundColor: palette.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: cut(18),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: onAccent,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          minimumSize: const Size.fromHeight(52),
          shape: cut(12),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: onAccent,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          shape: cut(12),
        ),
      ),
      // 文字ボタン・縁取りボタン・チップ・セグメントボタン・メニュー・スナックバーも、
      // 他の箱と同じ、白い縁の平行四辺形（2026-12-12）。テーマに無く、既定の角丸のままだった。
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: textInk,
          shape: SlantBorder(side: edge),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textInk,
          side: edge,
          shape: SlantBorder(side: edge),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: SlantBorder(side: edge),
        side: edge,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(SlantBorder(side: edge)),
          side: WidgetStatePropertyAll(edge),
        ),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          shape: WidgetStatePropertyAll(SlantBorder(side: edge)),
        ),
      ),
      snackBarTheme: base.snackBarTheme.copyWith(
        shape: SlantBorder(side: edge),
      ),
      // スライダーのつまみの影を消す（紙肌の`sliderTheme`と同じ。影を使わない方針）。
      sliderTheme: base.sliderTheme.copyWith(
        thumbShape: const RoundSliderThumbShape(
          elevation: 0,
          pressedElevation: 0,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: palette.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: cut(10),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: SlantBorder(side: edge),
      ),
    );
  }
}

/// 斜陽の面の、辺の斜めのずれ（論理ピクセル）。箱の大きさによらず固定する（2026-12-12）。
///
/// 割合（幅の22%）にすると、幅400pxの箱で辺が88pxずれ、上の左端と下の右端の文字が欠ける。
/// 固定にして、文字の逃げ（横の余白）の下限を[kSlantMinInset]で一定にした。
const double kSlantPx = 10;

/// 斜めのずれの分より余裕を見た、箱の中の横の余白の下限。文字が斜めの辺に掛からない為の目安。
const double kSlantMinInset = 16;

/// メニューチップの縁の太さ。塗りの層は、この分だけ内側を塗り、縁を残す。
const double kSlantChipBorderWidth = 1.5;

/// 斜陽の平行四辺形の形。枠（[SlantBorder]）と、メニューチップの塗りの層（液体・描き・滑り・囲み）が
/// 同じ形を使う為の共有の関数。塗りが枠からはみ出さない。上の辺が右へ、下の辺が左へ、[slant]だけずれる
/// 向き。箱が狭い時は、幅の半分を上限にする。
Path slantParallelogramPath(Rect r, {double slant = kSlantPx}) {
  // 幅の半分に加え、高さの1/4も上限にする。メニューチップ（高さ48、ずれ10）と同じ傾きを、
  // 低い箱（バッジ・細い帯）でも保ち、低い箱が、斜めの線に潰れないようにする。
  var d = slant < r.width / 2 ? slant : r.width / 2;
  if (d > r.height / 4) d = r.height / 4;
  return Path()
    ..moveTo(r.left + d, r.top)
    ..lineTo(r.right, r.top)
    ..lineTo(r.right - d, r.bottom)
    ..lineTo(r.left, r.bottom)
    ..close();
}

/// 辺が斜めの平行四辺形の[ShapeBorder]。斜陽の吹き出し・カード・ダイアログ・ボタン・メニュー・
/// メニューチップが、全てこの形を使う。
///
/// 理想は、白黒の二重の縁取り。[ShapeBorder]1つで二重の縁取りを描けない為、白い縁1本で近似した。
class SlantBorder extends OutlinedBorder {
  const SlantBorder({
    this.slant = kSlantPx,
    super.side = const BorderSide(color: SlantColors.ink, width: 1.5),
  });

  final double slant;

  @override
  OutlinedBorder copyWith({BorderSide? side}) =>
      SlantBorder(slant: slant, side: side ?? this.side);

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  Path _path(Rect r) => slantParallelogramPath(r, slant: slant);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.width));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(
      _path(rect.deflate(side.width / 2)),
      _edgeSide(side).toPaint()..strokeJoin = StrokeJoin.miter,
    );
  }

  @override
  OutlinedBorder scale(double t) =>
      SlantBorder(slant: slant * t, side: side.scale(t));
}

/// 斜陽の吹き出しの形。辺が斜めの平行四辺形（[SlantBorder]）で、他の面と同じ。
ShapeBorder slantBubbleShape({Color line = SlantColors.ink}) =>
    SlantBorder(side: BorderSide(color: line, width: 1.5));

/// 斜陽の面の装飾。塗り[color]と、縁[line]（既定は白い縁）。丸い箱の`BoxDecoration`の代わり。
ShapeDecoration slantDecoration({
  Color? color,
  Color? line,
  double width = 1.5,
}) => ShapeDecoration(
  color: color,
  // 縁の指定が無い箱も、メニューチップと同じ白い縁を付ける（2026-12-12）。
  shape: SlantBorder(
    side: BorderSide(color: line ?? SlantColors.ink, width: width),
  ),
);

/// 斜陽の入力欄の枠。平行四辺形の線で囲む（2026-12-12）。
///
/// 浮かぶラベルの切れ目（[gapStart]・[gapExtent]）は、上の辺の線を切り抜いて空ける。
class SlantInputBorder extends InputBorder {
  const SlantInputBorder({
    super.borderSide = const BorderSide(color: SlantColors.ink, width: 1.5),
    this.slant = kSlantPx,
  });

  final double slant;

  @override
  bool get isOutline => true;

  @override
  InputBorder copyWith({BorderSide? borderSide, double? slant}) =>
      SlantInputBorder(
        borderSide: borderSide ?? this.borderSide,
        slant: slant ?? this.slant,
      );

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(borderSide.width);

  @override
  ShapeBorder scale(double t) =>
      SlantInputBorder(borderSide: borderSide.scale(t), slant: slant * t);

  Path _path(Rect r) => slantParallelogramPath(r, slant: slant);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(borderSide.width));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) {
    if (borderSide.style == BorderStyle.none) return;
    final path = _path(rect.deflate(borderSide.width / 2));
    canvas.save();
    if (gapStart != null && gapExtent > 0 && gapPercentage > 0) {
      final w = gapExtent * gapPercentage;
      final cut = Path()
        ..addRect(
          Rect.fromLTWH(
            rect.left + gapStart - 4,
            rect.top - borderSide.width,
            w + 8,
            borderSide.width * 3,
          ),
        );
      canvas.clipPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(rect.inflate(8)),
          cut,
        ),
      );
    }
    canvas.drawPath(
      path,
      _edgeSide(borderSide).toPaint()..strokeJoin = StrokeJoin.miter,
    );
    canvas.restore();
  }
}

/// 既定の縁（白）を、今の縁の色（[SlantColors.edge]）へ読み替える。明るい背景で、白い縁が消えない為。
BorderSide _edgeSide(BorderSide side) => side.color == SlantColors.ink
    ? side.copyWith(color: SlantColors.edge)
    : side;
