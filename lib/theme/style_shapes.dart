import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/app_ui_style.dart';
import '../widgets/kinari_nav_bar.dart' show paintKinariInsetShadows;

/// スタイルごとの、独特の形（2026-12-12、ユーザー指示）。斜陽の平行四辺形（[SlantBorder]）の仲間。
///
/// 斜陽は、共通の入口（`slant_surface.dart`の`appBoxDecoration`など）が、テーマの印を見て、形を
/// 差し替える。他のスタイルは、近くの[StyleShapeScope]の種類[StyleShapeKind]を見て、同じ入口が
/// 形を差し替える。入口の呼び出し元は、変えずに済む。
///
/// 範囲は、段階的に広げる。第2段階（2026-12-12）は、トグル・ラジオ・チェックボックスだけが、
/// 自分の中に[StyleShapeScope]を置く。他の部品は、まだ元の丸角のまま。
///
/// 形の案（劇画・版画・チョーク・紙肌。フラット・ガラスは、今のまま）:
/// - 劇画: ギザギザの多角形。縁が、決まった乱数で、内外へ交互にずれる。
/// - 版画: 直角に立った角の箱。円は菱形。
/// - チョーク: 版画と同じ骨組みで、辺と角が、手描きのように歪む。円は六角形。
/// - 紙肌: 角を45度で落とした箱。円は八角形。
///
/// 妥協した点: チョークの縁は、チョークで引いた質感（`ChalkShapeBorder`）ではなく、歪んだ多角形の
/// 線で表す。`ChalkShapeBorder`は角丸の矩形だけを持ち、多角形に使えない為。
enum StyleShapeKind { jagged, block, chalk, kinari }

/// このスタイルの形の種類。独特の形を持たないスタイルは`null`。
/// 斜陽は、別の仕組み（テーマの印）で、形を差し替える。
///
/// 版画・チョーク・紙肌は、多角形をやめた（2026-12-12、ユーザー指摘）。菱形・六角形・八角形は、
/// 3つのスタイルの個性に合わなかった。各スタイル既存のデザインを使う。
/// - 版画: 太い黒枠と硬い影、角丸8の箱。円は正円。
/// - チョーク: `ChalkShapeBorder`の、手描きで歪んだ丸み。
/// - 紙肌: 柔らかい角丸の、へこんだ面（`KinariInsetBorder`）。円は正円。
/// 多角形の作り（[StyleShapeKind.block]・[StyleShapeKind.chalk]・[StyleShapeKind.kinari]）は、
/// 呼び出し元が無くなったが、将来の意匠で使えるよう、残してある。
StyleShapeKind? styleShapeKindOf(AppUiStyle style) => switch (style) {
  AppUiStyle.gekiga => StyleShapeKind.jagged,
  AppUiStyle.block ||
  AppUiStyle.chalk ||
  AppUiStyle.kinari ||
  AppUiStyle.flat ||
  AppUiStyle.glass ||
  AppUiStyle.slant => null,
};

/// 子孫の箱を、[kind]の形にする。`null`なら、元の丸角（止め口）。
class StyleShapeScope extends InheritedWidget {
  const StyleShapeScope({required this.kind, required super.child, super.key});

  final StyleShapeKind? kind;

  static StyleShapeKind? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StyleShapeScope>()?.kind;

  @override
  bool updateShouldNotify(StyleShapeScope old) => old.kind != kind;
}

/// 決まった乱数（寸法から決まる。同じ寸法は、いつも同じ形）。
class _Rand {
  _Rand(Rect r)
    : _s = (r.width * 7919 + r.height * 104729).round() & 0x7fffffff;

  int _s;

  /// -1〜1。
  double next() {
    _s = (_s * 1103515245 + 12345) & 0x7fffffff;
    return (_s / 0x7fffffff) * 2 - 1;
  }
}

/// 形の頂点。[circle]は、円（ラジオ・点）。[radius]は、角丸の半径で、丸薬形かの判断に使う。
List<Offset> styleShapeVertices(
  StyleShapeKind kind,
  Rect r, {
  required bool circle,
  required double radius,
}) {
  final w = r.width, h = r.height;
  final shortest = math.min(w, h);
  final round = radius > 0;
  final pill = round && radius >= shortest / 2 - 0.5;
  switch (kind) {
    case StyleShapeKind.block:
      if (circle) {
        // 菱形。
        return [r.topCenter, r.centerRight, r.bottomCenter, r.centerLeft];
      }
      return [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];
    case StyleShapeKind.chalk:
      final rnd = _Rand(r);
      double j() => rnd.next() * math.min(1.0, shortest * 0.05);
      if (circle) {
        // 六角形（左右が尖る）。
        final c = r.center;
        return [
          for (var i = 0; i < 6; i++)
            c +
                Offset(
                  math.cos(math.pi / 3 * i) * (w / 2) + j(),
                  math.sin(math.pi / 3 * i) * (h / 2) + j(),
                ),
        ];
      }
      // 各辺の中点も、少しずらす（手描きの歪み）。
      final corners = [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];
      final out = <Offset>[];
      for (var i = 0; i < 4; i++) {
        final a = corners[i], b = corners[(i + 1) % 4];
        out.add(a + Offset(j(), j()));
        out.add(Offset.lerp(a, b, 0.5)! + Offset(j(), j()));
      }
      return out;
    case StyleShapeKind.kinari:
      if (circle) {
        // 八角形。
        final c = r.center;
        return [
          for (var i = 0; i < 8; i++)
            c +
                Offset(
                  math.cos(math.pi / 4 * i + math.pi / 8) *
                      (w / 2) /
                      math.cos(math.pi / 8),
                  math.sin(math.pi / 4 * i + math.pi / 8) *
                      (h / 2) /
                      math.cos(math.pi / 8),
                ),
        ];
      }
      final c = math.min(shortest * (pill ? 0.4 : 0.28), 7.0);
      return [
        r.topLeft + Offset(c, 0),
        r.topRight - Offset(c, 0),
        r.topRight + Offset(0, c),
        r.bottomRight - Offset(0, c),
        r.bottomRight - Offset(c, 0),
        r.bottomLeft + Offset(c, 0),
        r.bottomLeft - Offset(0, c),
        r.topLeft + Offset(0, c),
      ];
    case StyleShapeKind.jagged:
      final rnd = _Rand(r);
      // 縁を、内外へ交互にずらして、ギザギザにする。
      final amp = math.max(0.8, math.min(shortest * 0.07, 1.8));
      var flip = false;
      double z() {
        flip = !flip;
        return (flip ? 1 : -1) * (amp + rnd.next().abs() * amp * 0.5);
      }
      if (circle) {
        final c = r.center;
        const n = 12;
        final out = <Offset>[];
        for (var i = 0; i < n; i++) {
          // 1つの頂点では、x・yに同じずれを使う（別々だと、楕円に潰れる）。
          final d = z();
          out.add(
            c +
                Offset(
                  math.cos(2 * math.pi / n * i) * (w / 2 + d),
                  math.sin(2 * math.pi / n * i) * (h / 2 + d),
                ),
          );
        }
        return out;
      }
      final corners = [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];
      final out = <Offset>[];
      for (var i = 0; i < 4; i++) {
        final a = corners[i], b = corners[(i + 1) % 4];
        final len = (b - a).distance;
        final steps = math.max(2, (len / 7).round());
        final dir = (b - a) / len;
        // 外向きの法線（時計回りの並びで、右手側が外）。
        final normal = Offset(-dir.dy, dir.dx) * -1;
        for (var k = 0; k < steps; k++) {
          final p = Offset.lerp(a, b, k / steps)!;
          out.add(k == 0 ? p : p + normal * z());
        }
      }
      return out;
  }
}

/// [StyleShapeKind]の多角形の`shape`。斜陽の[SlantBorder]と同じ使い方をする。
class PolygonBorder extends OutlinedBorder {
  const PolygonBorder(
    this.kind, {
    this.circle = false,
    this.radius = 0,
    super.side = BorderSide.none,
  });

  final StyleShapeKind kind;
  final bool circle;

  /// 角丸だった時の半径。丸薬形（短辺の半分以上）かの判断に使う。
  final double radius;

  bool _circleLike(Rect r) =>
      circle ||
      (radius >= r.shortestSide / 2 - 0.5 && (r.width - r.height).abs() < 1);

  Path _pathOf(Rect r) => Path()
    ..addPolygon(
      styleShapeVertices(kind, r, circle: _circleLike(r), radius: radius),
      true,
    );

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _pathOf(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _pathOf(rect.deflate(side.width));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width <= 0) return;
    canvas.drawPath(
      _pathOf(rect.deflate(side.width / 2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = side.color
        ..strokeWidth = side.width
        ..strokeJoin = kind == StyleShapeKind.chalk
            ? StrokeJoin.round
            : StrokeJoin.miter,
    );
  }

  @override
  ShapeBorder scale(double t) => PolygonBorder(
    kind,
    circle: circle,
    radius: radius * t,
    side: side.scale(t),
  );

  @override
  OutlinedBorder copyWith({BorderSide? side}) => PolygonBorder(
    kind,
    circle: circle,
    radius: radius,
    side: side ?? this.side,
  );

  @override
  bool operator ==(Object other) =>
      other is PolygonBorder &&
      other.kind == kind &&
      other.circle == circle &&
      other.radius == radius &&
      other.side == side;

  @override
  int get hashCode => Object.hash(kind, circle, radius, side);
}

/// 子を、[kind]の多角形で切り抜く。
class PolygonClipper extends CustomClipper<Path> {
  const PolygonClipper(this.kind, {this.circle = false, this.radius = 0});

  final StyleShapeKind kind;
  final bool circle;
  final double radius;

  @override
  Path getClip(Size size) => PolygonBorder(
    kind,
    circle: circle,
    radius: radius,
  ).getOuterPath(Offset.zero & size);

  @override
  bool shouldReclip(PolygonClipper old) =>
      old.kind != kind || old.circle != circle || old.radius != radius;
}

/// 4隅の半径が同じなら、その半径。違えば`null`（斜めにも多角形にもしない箱）。
double? uniformRadiusOf(BorderRadiusGeometry radius) {
  final r = radius.resolve(TextDirection.ltr);
  if (r.topLeft == r.topRight &&
      r.topLeft == r.bottomLeft &&
      r.topLeft == r.bottomRight) {
    return r.topLeft.x;
  }
  return null;
}

/// 紙肌のへこみの装飾。多角形の面に、内側の影と明かりを重ねる。
/// [KinariInsetBoxDecoration]は、角丸の矩形だけを持つ為、多角形の時は、こちらを使う。
class KinariPolygonInsetDecoration extends Decoration {
  const KinariPolygonInsetDecoration({
    required this.shape,
    this.color,
    this.depth = 1,
  });

  final PolygonBorder shape;
  final Color? color;
  final double depth;

  @override
  Path getClipPath(Rect rect, TextDirection textDirection) =>
      shape.getOuterPath(rect);

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _KinariPolygonPainter(this);

  @override
  bool operator ==(Object other) =>
      other is KinariPolygonInsetDecoration &&
      other.shape == shape &&
      other.color == color &&
      other.depth == depth;

  @override
  int get hashCode => Object.hash(shape, color, depth);
}

class _KinariPolygonPainter extends BoxPainter {
  _KinariPolygonPainter(this.d);

  final KinariPolygonInsetDecoration d;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null) return;
    final rect = offset & size;
    final path = d.shape.getOuterPath(rect);
    final color = d.color;
    if (color != null) canvas.drawPath(path, Paint()..color = color);
    canvas.save();
    canvas.clipPath(path);
    paintKinariInsetShadows(
      canvas,
      RRect.fromRectAndRadius(rect, Radius.zero),
      const Offset(1.5, 2),
      depth: d.depth,
      dark: color != null && color.a > 0.5 && color.computeLuminance() < 0.2,
    );
    canvas.restore();
    d.shape.paint(canvas, rect);
  }
}
