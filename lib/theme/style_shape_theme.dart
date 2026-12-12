import 'package:flutter/material.dart';

import 'style_shapes.dart';

/// 入力欄の枠の多角形版。斜陽の`SlantInputBorder`と同じ作りで、形だけ[kind]のもの。
class PolygonInputBorder extends InputBorder {
  const PolygonInputBorder(
    this.kind, {
    super.borderSide = const BorderSide(),
    this.radius = 4,
  });

  final StyleShapeKind kind;
  final double radius;

  @override
  bool get isOutline => true;

  @override
  InputBorder copyWith({BorderSide? borderSide, double? radius}) =>
      PolygonInputBorder(
        kind,
        borderSide: borderSide ?? this.borderSide,
        radius: radius ?? this.radius,
      );

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(borderSide.width);

  @override
  ShapeBorder scale(double t) => PolygonInputBorder(
    kind,
    borderSide: borderSide.scale(t),
    radius: radius * t,
  );

  Path _path(Rect r) => PolygonBorder(kind, radius: radius).getOuterPath(r);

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
    PolygonBorder(kind, radius: radius, side: borderSide).paint(canvas, rect);
    canvas.restore();
  }
}

/// 既存の形から、枠線と半径を読み取って、[kind]の多角形にする。読み取れない形は`null`。
ShapeBorder? _polygonOf(
  StyleShapeKind kind,
  ShapeBorder? s, {
  double? fallbackRadius,
}) {
  // テーマに形が無い部品は、Materialの既定の角丸が使われる。多角形にしたい時は、既定の半径を渡す。
  if (s == null) {
    return fallbackRadius == null
        ? null
        : PolygonBorder(kind, radius: fallbackRadius);
  }
  var radius = 12.0;
  var side = BorderSide.none;
  var pill = false;
  if (s is RoundedRectangleBorder) {
    radius = s.borderRadius.resolve(TextDirection.ltr).topLeft.x;
    side = s.side;
  } else if (s is StadiumBorder) {
    pill = true;
    side = s.side;
    radius = 999;
  } else if (s is OutlinedBorder) {
    side = s.side;
  }
  if (s is CircleBorder) return s;
  return PolygonBorder(kind, radius: pill ? 999 : radius, side: side);
}

WidgetStateProperty<OutlinedBorder?>? _stateShape(
  StyleShapeKind kind,
  WidgetStateProperty<OutlinedBorder?>? p,
) {
  if (p == null) return null;
  return WidgetStateProperty.resolveWith((states) {
    final s = _polygonOf(kind, p.resolve(states));
    return s is OutlinedBorder ? s : null;
  });
}

/// テーマにボタンの形が無い時、Material 3の既定は丸薬形（`StadiumBorder`）。
ButtonStyle _buttonStyle(StyleShapeKind kind, ButtonStyle? s) {
  final base = s ?? const ButtonStyle();
  return base.copyWith(
    shape:
        _stateShape(kind, base.shape) ??
        WidgetStatePropertyAll(PolygonBorder(kind, radius: 999)),
  );
}

/// テーマの形（カード・ダイアログ・ボタン・チップ・メニュー・入力欄の枠など）を、[kind]の多角形へ
/// 置き換える（2026-12-12、ユーザー指示。斜陽がテーマで形を上書きしているのと同じ）。
///
/// 枠線の色・太さと、角丸の半径は、元のテーマから引き継ぐ。スタイルごとの形の案は、
/// [styleShapeVertices]。`kind`が`null`（フラット・ガラス・斜陽）なら、何もしない。
ThemeData applyStyleShapes(ThemeData t, StyleShapeKind? kind) {
  if (kind == null) return t;
  ShapeBorder? poly(ShapeBorder? s, [double? r]) =>
      _polygonOf(kind, s, fallbackRadius: r);
  InputBorder? input(InputBorder? b) {
    if (b is OutlineInputBorder) {
      return PolygonInputBorder(
        kind,
        borderSide: b.borderSide,
        radius: b.borderRadius.topLeft.x,
      );
    }
    return b;
  }

  final deco = t.inputDecorationTheme;
  return t.copyWith(
    cardTheme: t.cardTheme.copyWith(shape: poly(t.cardTheme.shape, 12)),
    dialogTheme: t.dialogTheme.copyWith(shape: poly(t.dialogTheme.shape, 16)),
    bottomSheetTheme: t.bottomSheetTheme.copyWith(
      shape: poly(t.bottomSheetTheme.shape),
    ),
    popupMenuTheme: t.popupMenuTheme.copyWith(
      shape: poly(t.popupMenuTheme.shape, 4),
    ),
    snackBarTheme: t.snackBarTheme.copyWith(shape: poly(t.snackBarTheme.shape)),
    chipTheme: t.chipTheme.copyWith(
      shape: poly(t.chipTheme.shape, 999) as OutlinedBorder?,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: _buttonStyle(kind, t.elevatedButtonTheme.style),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: _buttonStyle(kind, t.filledButtonTheme.style),
    ),
    textButtonTheme: TextButtonThemeData(
      style: _buttonStyle(kind, t.textButtonTheme.style),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: _buttonStyle(kind, t.outlinedButtonTheme.style),
    ),
    menuTheme: MenuThemeData(
      style: t.menuTheme.style?.copyWith(
        shape: _stateShape(kind, t.menuTheme.style?.shape),
      ),
    ),
    sliderTheme: t.sliderTheme.copyWith(
      thumbShape: PolygonSliderThumbShape(kind),
    ),
    inputDecorationTheme: deco.copyWith(
      border: input(deco.border),
      enabledBorder: input(deco.enabledBorder),
      focusedBorder: input(deco.focusedBorder),
      errorBorder: input(deco.errorBorder),
      focusedErrorBorder: input(deco.focusedErrorBorder),
      disabledBorder: input(deco.disabledBorder),
    ),
  );
}

/// スライダーのつまみの多角形版。円のつまみ（`RoundSliderThumbShape`）の代わり。影は描かない。
class PolygonSliderThumbShape extends SliderComponentShape {
  const PolygonSliderThumbShape(this.kind, {this.radius = 10});

  final StyleShapeKind kind;
  final double radius;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      Size.fromRadius(radius);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final path = Path()
      ..addPolygon(
        styleShapeVertices(kind, rect, circle: true, radius: radius),
        true,
      );
    context.canvas.drawPath(
      path,
      Paint()
        ..color = ColorTween(
          begin: sliderTheme.disabledThumbColor,
          end: sliderTheme.thumbColor,
        ).evaluate(enableAnimation)!,
    );
  }
}
