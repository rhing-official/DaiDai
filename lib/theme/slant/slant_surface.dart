import 'package:flutter/material.dart';

import '../kinari/kinari_theme.dart';
import '../../widgets/kinari_surface.dart' show KinariInsetBoxDecoration;
import '../style_shape_theme.dart';
import '../style_shapes.dart';
import 'slant_theme.dart';

/// 斜陽の、丸い箱の置き換え口（2026-12-12）。
///
/// 画面の箱の大半は、テーマを通さず、`BoxDecoration(borderRadius: …)`・`ClipRRect`・
/// `InkWell(borderRadius: …)`を直接書いている。前回は場所を手で選んで差し替えた為、取り残しが
/// 多く出た。そこで、丸い箱の作りの全てを、この3つの部品（[appBoxDecoration]・[appClipRRect]・
/// [appInkShape]）へ集め、斜陽の時だけ、メニューチップと同じ平行四辺形（[SlantBorder]）にする。
///
/// 円（アバター・点・丸いボタン）も、平行四辺形にする（2026-12-12、ユーザー指示）。以前は、
/// 円であることに意味が有る箱として、円のまま残していた。
///
/// 斜陽以外のスタイルでは、元と同じ`BoxDecoration`・`ClipRRect`を返し、見た目を変えない。

/// 縁（白い線）を描く箱の、短辺の下限。これより小さい・細い箱（バッジ・細い帯）は、縁なし。
const double kSlantEdgeMinSide = 24;

/// 4隅の半径が同じか。同じでない箱（上だけ丸いシートなど）は、斜めにしない。
bool _isUniformRadius(BorderRadiusGeometry radius) {
  final r = radius.resolve(TextDirection.ltr);
  return r.topLeft == r.topRight &&
      r.topLeft == r.bottomLeft &&
      r.topLeft == r.bottomRight;
}

/// この箱を、丸いまま描くか。斜陽では、円も平行四辺形にする（2026-12-12、ユーザー指示）。
/// 丸いまま残すのは、4隅の半径が違う箱（上だけ丸いシートなど）だけ。
bool _keepsRound(BorderRadiusGeometry radius, Size size) =>
    !_isUniformRadius(radius);

/// 丸い箱の`BoxDecoration`の代わり。斜陽以外は、そのまま`BoxDecoration`を返す。
///
/// 斜陽では、描く時の寸法を見て、円は円のまま、それ以外は平行四辺形で、塗り・縁・影を描く。
/// 縁は、4辺が同じ[Border]だけ対応する。辺ごとに違う縁（左だけの印など）は、斜めの縁にできない為、
/// 丸いまま描く。
Decoration appBoxDecoration(
  BuildContext context, {
  Color? color,
  DecorationImage? image,
  BoxBorder? border,
  BorderRadiusGeometry? borderRadius,
  BoxShape shape = BoxShape.rectangle,
  List<BoxShadow>? boxShadow,
  Gradient? gradient,
  BlendMode? backgroundBlendMode,
  bool edge = true,
  bool keepSmallEdge = false,
}) {
  final plain = BoxDecoration(
    color: color,
    image: image,
    border: border,
    borderRadius: shape == BoxShape.circle ? null : borderRadius,
    shape: shape,
    boxShadow: boxShadow,
    gradient: gradient,
    backgroundBlendMode: backgroundBlendMode,
  );
  final kind = isSlantTheme(context) ? null : StyleShapeScope.of(context);
  if (kind != null && backgroundBlendMode == null) {
    final r = shape == BoxShape.circle
        ? 0.0
        : (borderRadius == null ? null : uniformRadiusOf(borderRadius));
    final side = border is Border && border.isUniform
        ? border.top
        : BorderSide.none;
    final plainBorder =
        border == null || (border is Border && border.isUniform);
    if (plainBorder &&
        r != null &&
        (shape == BoxShape.circle || borderRadius != null)) {
      return ShapeDecoration(
        color: color,
        image: image,
        gradient: gradient,
        shadows: boxShadow,
        shape: PolygonBorder(
          kind,
          circle: shape == BoxShape.circle,
          radius: r,
          side: side,
        ),
      );
    }
  }
  if (!isSlantTheme(context)) return plain;
  if (borderRadius == null && shape != BoxShape.circle) return plain;
  if (border != null && !(border is Border && border.isUniform)) return plain;
  return _SlantAwareDecoration(plain, edge: edge, keepSmallEdge: keepSmallEdge);
}

/// 斜陽の、丸い箱の装飾。寸法を見て、円は[BoxDecoration]、それ以外は[ShapeDecoration]で描く。
@immutable
class _SlantAwareDecoration extends Decoration {
  const _SlantAwareDecoration(
    this.plain, {
    this.edge = true,
    this.keepSmallEdge = false,
  });

  /// 小さな部品（ラジオ・チェックボックスの外枠）は、画面が指定した縁を、そのまま描く。
  /// 小さい箱は縁なし、という規則で、外枠が消えて、非選択が見えなくなる為（2026-12-12）。
  final bool keepSmallEdge;

  /// 縁の指定が無い時に、白い縁を描くか。長押しメニューの項目など、外枠の中に重なる箱は、
  /// 縁が入れ子になるので描かない（選択中のアクセントの塗りだけを残す）。
  final bool edge;

  /// 斜陽でない時と同じ、丸い箱の装飾。円の時は、これをそのまま描く。
  final BoxDecoration plain;

  /// 縁。画面が縁を指定した箱は、その縁。指定が無い箱は、メニューチップと同じ白い縁
  /// （[SlantColors.ink]、1.5px）。ただし、細い箱・小さな箱（短辺が[kSlantEdgeMinSide]未満）は、
  /// 縁が太く見えて潰れる為、縁なし。
  BorderSide _side(Size? size) {
    final b = plain.border;
    // 幅2以上の縁は、選択・強調の印として、画面の指定のまま。細い縁（既存のスタイル向けの、
    // アクセントの線や薄い線）は、メニューチップと同じ白い縁に統一する。
    if (b is Border &&
        b.isUniform &&
        b.top.style != BorderStyle.none &&
        b.top.width >= 2) {
      return b.top;
    }
    if (keepSmallEdge &&
        b is Border &&
        b.isUniform &&
        b.top.style != BorderStyle.none) {
      return b.top;
    }
    if (!edge || (size != null && size.shortestSide < kSlantEdgeMinSide)) {
      return BorderSide.none;
    }
    return const BorderSide(color: SlantColors.ink, width: 1.5);
  }

  Decoration _decorationFor(Size? size) {
    final radius = plain.borderRadius ?? BorderRadius.zero;
    if (size != null && _keepsRound(radius, size)) return plain;
    return ShapeDecoration(
      color: plain.color,
      image: plain.image,
      gradient: plain.gradient,
      shadows: plain.boxShadow,
      shape: SlantBorder(side: _side(size)),
    );
  }

  @override
  EdgeInsetsGeometry get padding => plain.padding;

  @override
  bool get isComplex => plain.isComplex;

  @override
  Path getClipPath(Rect rect, TextDirection textDirection) =>
      _decorationFor(rect.size).getClipPath(rect, textDirection);

  @override
  bool hitTest(Size size, Offset position, {TextDirection? textDirection}) =>
      _decorationFor(
        size,
      ).hitTest(size, position, textDirection: textDirection);

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _SlantAwarePainter(this, onChanged);

  @override
  Decoration? lerpFrom(Decoration? a, double t) {
    if (a is _SlantAwareDecoration) {
      final l = BoxDecoration.lerp(a.plain, plain, t);
      return l == null
          ? null
          : _SlantAwareDecoration(l, edge: edge, keepSmallEdge: keepSmallEdge);
    }
    return super.lerpFrom(a, t);
  }

  @override
  Decoration? lerpTo(Decoration? b, double t) {
    if (b is _SlantAwareDecoration) {
      final l = BoxDecoration.lerp(plain, b.plain, t);
      return l == null
          ? null
          : _SlantAwareDecoration(l, edge: edge, keepSmallEdge: keepSmallEdge);
    }
    return super.lerpTo(b, t);
  }

  @override
  bool operator ==(Object other) =>
      other is _SlantAwareDecoration &&
      other.plain == plain &&
      other.edge == edge &&
      other.keepSmallEdge == keepSmallEdge;

  @override
  int get hashCode =>
      Object.hash(_SlantAwareDecoration, plain, edge, keepSmallEdge);
}

class _SlantAwarePainter extends BoxPainter {
  _SlantAwarePainter(this._decoration, super.onChanged);

  final _SlantAwareDecoration _decoration;
  BoxPainter? _round;
  BoxPainter? _slantEdge;
  BoxPainter? _slantPlain;

  // `Decoration.createBoxPainter`の引数は、この版では非null。
  void _notify() => onChanged?.call();

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null) return;
    final keepRound = _keepsRound(
      _decoration.plain.borderRadius ?? BorderRadius.zero,
      size,
    );
    final BoxPainter painter;
    if (keepRound) {
      painter = _round ??= _decoration.plain.createBoxPainter(_notify);
    } else if (_decoration._side(size) == BorderSide.none) {
      painter = _slantPlain ??= _decoration
          ._decorationFor(size)
          .createBoxPainter(_notify);
    } else {
      painter = _slantEdge ??= _decoration
          ._decorationFor(size)
          .createBoxPainter(_notify);
    }
    painter.paint(canvas, offset, configuration);
  }

  @override
  void dispose() {
    _round?.dispose();
    _slantEdge?.dispose();
    _slantPlain?.dispose();
    super.dispose();
  }
}

/// `ClipRRect`の代わり。斜陽以外は、そのまま`ClipRRect`。斜陽では、寸法を見て、円は円のまま、
/// それ以外は平行四辺形で子を切り抜く。
Widget appClipRRect(
  BuildContext context, {
  BorderRadiusGeometry borderRadius = BorderRadius.zero,
  Clip clipBehavior = Clip.antiAlias,
  Widget? child,
}) {
  if (!isSlantTheme(context)) {
    final kind = StyleShapeScope.of(context);
    final r = kind == null ? null : uniformRadiusOf(borderRadius);
    if (kind != null && r != null) {
      return ClipPath(
        clipper: PolygonClipper(kind, radius: r),
        clipBehavior: clipBehavior,
        child: child,
      );
    }
    return ClipRRect(
      borderRadius: borderRadius,
      clipBehavior: clipBehavior,
      child: child,
    );
  }
  return CustomPaint(
    foregroundPainter: _SlantEdgePainter(borderRadius),
    child: ClipPath(
      clipper: _SlantClipper(borderRadius),
      clipBehavior: clipBehavior,
      child: child,
    ),
  );
}

/// 切り抜いた箱の上に、メニューチップと同じ白い縁を重ねる。円と細い箱は描かない。
class _SlantEdgePainter extends CustomPainter {
  const _SlantEdgePainter(this.radius);

  final BorderRadiusGeometry radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (_keepsRound(radius, size) || size.shortestSide < kSlantEdgeMinSide) {
      return;
    }
    const SlantBorder().paint(canvas, Offset.zero & size);
  }

  @override
  bool shouldRepaint(_SlantEdgePainter old) => old.radius != radius;
}

class _SlantClipper extends CustomClipper<Path> {
  const _SlantClipper(this.radius);

  final BorderRadiusGeometry radius;

  @override
  Path getClip(Size size) {
    if (_keepsRound(radius, size)) {
      return Path()..addRRect(
        radius.resolve(TextDirection.ltr).toRRect(Offset.zero & size),
      );
    }
    return slantParallelogramPath(Offset.zero & size);
  }

  @override
  bool shouldReclip(_SlantClipper oldClipper) => oldClipper.radius != radius;
}

/// 角丸[radius]の`shape`。斜陽では、寸法を見て、円は円のまま、それ以外は平行四辺形にする。
/// 各画面の`RoundedRectangleBorder(borderRadius: …)`の代わり。斜陽以外は、そのまま角丸。
OutlinedBorder appShape(
  BuildContext context,
  double radius, {
  BorderSide side = BorderSide.none,
}) {
  if (isSlantTheme(context)) {
    return SlantAwareBorder(
      BorderRadius.circular(radius),
      side: side,
      edge: true,
    );
  }
  final kind = StyleShapeScope.of(context);
  if (kind != null) {
    return PolygonBorder(kind, radius: radius, side: side);
  }
  return RoundedRectangleBorder(
    side: side,
    borderRadius: BorderRadius.circular(radius),
  );
}

/// 角丸が変数や式で渡される`RoundedRectangleBorder(borderRadius: …)`の代わり。[appShape]と同じ。
/// 4隅の半径が違う角丸（上だけ丸いシートなど）は、斜陽でも、角丸のまま。
OutlinedBorder appRoundShape(
  BuildContext context,
  BorderRadiusGeometry radius, {
  BorderSide side = BorderSide.none,
}) {
  if (isSlantTheme(context)) {
    return SlantAwareBorder(radius, side: side, edge: true);
  }
  final kind = StyleShapeScope.of(context);
  final r = kind == null ? null : uniformRadiusOf(radius);
  if (kind != null && r != null) {
    return PolygonBorder(kind, radius: r, side: side);
  }
  return RoundedRectangleBorder(side: side, borderRadius: radius);
}

/// 影（`elevation`）。紙肌と斜陽は、影を使わない（斜陽は2026-08-29からの「影を使わない」方針、
/// 紙肌は、へこみだけを使う）為、0にする。他のスタイルは[normal]のまま。
/// `isKinariTheme(context) ? 0 : n`と書くと、斜陽だけ影が出る取り残しになる。
double appElevation(BuildContext context, double normal) =>
    isKinariTheme(context) || isSlantTheme(context) ? 0 : normal;

/// [appElevation]の整数版。`DropdownButton`の`elevation`は整数。
int appElevationInt(BuildContext context, int normal) =>
    isKinariTheme(context) || isSlantTheme(context) ? 0 : normal;

/// `InkWell`・`InkResponse`の`customBorder`に渡す。斜陽なら、波紋の端も、寸法を見て、円は円のまま、
/// それ以外は平行四辺形。斜陽以外は`null`で、元の`borderRadius`がそのまま効く。
ShapeBorder? appInkShape(
  BuildContext context, [
  BorderRadiusGeometry borderRadius = BorderRadius.zero,
]) {
  if (isSlantTheme(context)) return SlantAwareBorder(borderRadius);
  final kind = StyleShapeScope.of(context);
  final r = kind == null ? null : uniformRadiusOf(borderRadius);
  return kind != null && r != null ? PolygonBorder(kind, radius: r) : null;
}

/// 円の`shape`（`CircleBorder`）の代わり。斜陽では、平行四辺形。
OutlinedBorder appCircle(
  BuildContext context, {
  BorderSide side = BorderSide.none,
}) {
  if (isSlantTheme(context)) {
    return SlantAwareBorder(BorderRadius.zero, side: side, edge: true);
  }
  final kind = StyleShapeScope.of(context);
  if (kind != null) return PolygonBorder(kind, circle: true, side: side);
  return CircleBorder(side: side);
}

/// `ClipOval`の代わり。斜陽では、平行四辺形で切り抜く。
Widget appClipOval(
  BuildContext context, {
  Clip clipBehavior = Clip.antiAlias,
  Widget? child,
}) {
  if (isSlantTheme(context)) {
    return appClipRRect(
      context,
      borderRadius: BorderRadius.zero,
      clipBehavior: clipBehavior,
      child: child,
    );
  }
  final kind = StyleShapeScope.of(context);
  if (kind != null) {
    return ClipPath(
      clipper: PolygonClipper(kind, circle: true),
      clipBehavior: clipBehavior,
      child: child,
    );
  }
  return ClipOval(clipBehavior: clipBehavior, child: child);
}

/// `CircleAvatar`の代わり。斜陽では、平行四辺形のアバター。
Widget appCircleAvatar(
  BuildContext context, {
  Color? backgroundColor,
  Color? foregroundColor,
  ImageProvider? backgroundImage,
  ImageProvider? foregroundImage,
  ImageErrorListener? onBackgroundImageError,
  ImageErrorListener? onForegroundImageError,
  double? radius,
  Widget? child,
}) {
  if (!isSlantTheme(context)) {
    return CircleAvatar(
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      backgroundImage: backgroundImage,
      foregroundImage: foregroundImage,
      onBackgroundImageError: onBackgroundImageError,
      onForegroundImageError: onForegroundImageError,
      radius: radius,
      child: child,
    );
  }
  final scheme = Theme.of(context).colorScheme;
  final r = radius ?? 20.0;
  final bg = backgroundColor ?? scheme.primaryContainer;
  final fg = foregroundColor ?? scheme.onPrimaryContainer;
  final side = r * 2 >= kSlantEdgeMinSide
      ? const BorderSide(color: SlantColors.ink, width: 1.5)
      : BorderSide.none;
  DecorationImage? img(ImageProvider? p, ImageErrorListener? e) => p == null
      ? null
      : DecorationImage(image: p, fit: BoxFit.cover, onError: e);
  return Container(
    width: r * 2,
    height: r * 2,
    alignment: Alignment.center,
    clipBehavior: Clip.antiAlias,
    decoration: ShapeDecoration(
      color: bg,
      image: img(backgroundImage, onBackgroundImageError),
      shape: SlantBorder(side: side),
    ),
    foregroundDecoration: foregroundImage == null
        ? null
        : ShapeDecoration(
            image: img(foregroundImage, onForegroundImageError),
            shape: SlantBorder(side: side),
          ),
    child: child == null
        ? null
        : IconTheme(
            data: IconThemeData(color: fg),
            child: DefaultTextStyle(
              style: TextStyle(color: fg),
              child: child,
            ),
          ),
  );
}

/// `OutlineInputBorder`の代わり。斜陽では、平行四辺形の入力欄の枠（[SlantInputBorder]）。
/// 画面ごとに`border:`を直接渡している入力欄が、テーマの斜めの枠を上書きして丸く戻さない為。
InputBorder appOutlineInputBorder(
  BuildContext context, {
  BorderSide borderSide = const BorderSide(),
  BorderRadius borderRadius = const BorderRadius.all(Radius.circular(4)),
  double gapPadding = 4,
}) =>
    _styleInputBorder(context, borderSide, borderRadius) ??
    (isSlantTheme(context)
        // 斜陽は、入力欄の枠も、他の箱と同じ白い縁にする。画面が渡したアクセントカラーなどの色は、
        // 使わない。太さだけ引き継ぐ（フォーカス時の2px）。2026-12-12、ユーザー指示。設定の色欄・
        // プロフィール・カレンダー等が、各自でアクセントの枠を渡していた。
        ? SlantInputBorder(
            borderSide: borderSide.style == BorderStyle.none
                ? borderSide
                : borderSide.copyWith(
                    color: SlantColors.edge,
                    width: borderSide.width < 1.5 ? 1.5 : borderSide.width,
                  ),
          )
        : OutlineInputBorder(
            borderSide: borderSide,
            borderRadius: borderRadius,
            gapPadding: gapPadding,
          ));

/// 劇画・版画・チョーク・紙肌の入力欄の枠（多角形）。形の範囲の外なら`null`。
InputBorder? _styleInputBorder(
  BuildContext context,
  BorderSide borderSide,
  BorderRadius borderRadius,
) {
  if (isSlantTheme(context)) return null;
  final kind = StyleShapeScope.of(context);
  if (kind == null) return null;
  return PolygonInputBorder(
    kind,
    borderSide: borderSide,
    radius: borderRadius.topLeft.x,
  );
}

/// 丸薬形（`StadiumBorder`）の`shape`。斜陽なら、平行四辺形。
OutlinedBorder appStadium(
  BuildContext context, {
  BorderSide side = BorderSide.none,
}) {
  if (isSlantTheme(context)) {
    return SlantAwareBorder(
      BorderRadius.circular(9999),
      side: side,
      edge: true,
    );
  }
  final kind = StyleShapeScope.of(context);
  if (kind != null) return PolygonBorder(kind, radius: 9999, side: side);
  return StadiumBorder(side: side);
}

/// 寸法を見て、円は円（角丸）のまま、それ以外は平行四辺形（[SlantBorder]）になる[ShapeBorder]。
/// 斜陽の`shape`・波紋の端に使う。[radius]は、円かどうかの判断にだけ使う。
class SlantAwareBorder extends OutlinedBorder {
  const SlantAwareBorder(
    this.radius, {
    super.side = BorderSide.none,
    this.edge = false,
  });

  final BorderRadiusGeometry radius;

  /// 縁の指定が無い時に、メニューチップと同じ白い縁を描くか。細い箱は描かない。
  final bool edge;

  BorderSide _sideFor(Rect rect) {
    if (!edge) return side;
    // 幅2以上の縁は、選択・強調の印として、画面の指定のまま。それ以外は、白い縁に統一する。
    if (side.style != BorderStyle.none && side.width >= 2) return side;
    return rect.size.shortestSide >= kSlantEdgeMinSide
        ? const BorderSide(color: SlantColors.ink, width: 1.5)
        : BorderSide.none;
  }

  OutlinedBorder _for(Rect rect) => _keepsRound(radius, rect.size)
      ? RoundedRectangleBorder(side: side, borderRadius: radius)
      : SlantBorder(side: _sideFor(rect));

  @override
  OutlinedBorder copyWith({BorderSide? side}) =>
      SlantAwareBorder(radius, side: side ?? this.side, edge: edge);

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _for(rect).getInnerPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _for(rect).getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) =>
      _for(rect).paint(canvas, rect, textDirection: textDirection);

  @override
  ShapeBorder scale(double t) =>
      SlantAwareBorder(radius * t, side: side.scale(t), edge: edge);

  @override
  bool operator ==(Object other) =>
      other is SlantAwareBorder &&
      other.radius == radius &&
      other.side == side &&
      other.edge == edge;

  @override
  int get hashCode => Object.hash(SlantAwareBorder, radius, side, edge);
}

/// 全幅の帯（通話中・参加リクエスト・再生中など）の、斜陽の外枠（2026-12-12）。
///
/// 他の面と同じ、白い縁の平行四辺形にする。両端は斜めに切れるので、中身の左右に
/// [kSlantPx]の余白を足し、端の文字・ボタンが欠けないようにする。
/// 理想は、帯の端を画面の端まで届かせて斜めに切ることだが、画面の端の外へは描けないため、
/// 画面の内側に収まる平行四辺形にした。
class SlantBannerFrame extends StatelessWidget {
  const SlantBannerFrame({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      shape: const SlantBorder(),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: kSlantPx),
        child: child,
      ),
    );
  }
}

/// 子孫の箱を、斜陽の形にしない（2026-12-12、ユーザー指示）。プロフィールカードとドラッグボタンは、
/// 独特の形の対象外。子の`Theme`から[SlantThemeMarker]を外すので、`isSlantTheme`が偽になり、
/// 共有の入口（[appBoxDecoration]・[appClipRRect]・[appShape]・[appCircle]など）が、元の丸角を返す。
///
/// 色・文字・縁の規則は、斜陽のテーマのまま。変えるのは、形の判定だけ。ただし、この子孫で、
/// `Theme`から作る部品（`Card`・`Dialog`・ボタンなど）の形は、斜陽のテーマの上書きのまま。
/// 対象の部品は、形を入口を通して作っているので、影響しない。
class ShapeOptOut extends StatelessWidget {
  const ShapeOptOut({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // 他のスタイルの形（[StyleShapeScope]）も止める。
    final scoped = StyleShapeScope(kind: null, child: child);
    if (theme.extension<SlantThemeMarker>() == null) return scoped;
    return Theme(
      data: theme.copyWith(
        extensions: theme.extensions.values.where(
          (e) => e is! SlantThemeMarker,
        ),
      ),
      child: scoped,
    );
  }
}

/// 紙肌の、へこんだ`Decoration`。多角形の形（[StyleShapeScope]が紙肌）の時は、多角形のへこみ。
/// それ以外は、`KinariInsetBoxDecoration`（角丸・円）。
Decoration appKinariInset(
  BuildContext context, {
  Color? color,
  BoxBorder? border,
  BorderRadiusGeometry? borderRadius,
  BoxShape shape = BoxShape.rectangle,
}) {
  final kind = StyleShapeScope.of(context);
  final r = shape == BoxShape.circle
      ? 0.0
      : (borderRadius == null ? 0.0 : uniformRadiusOf(borderRadius));
  if (kind == StyleShapeKind.kinari && r != null) {
    return KinariPolygonInsetDecoration(
      color: color,
      shape: PolygonBorder(
        kind!,
        circle: shape == BoxShape.circle,
        radius: r,
        side: border is Border && border.isUniform
            ? border.top
            : BorderSide.none,
      ),
    );
  }
  return KinariInsetBoxDecoration(
    color: color,
    border: border,
    borderRadius: borderRadius,
    shape: shape,
  );
}
