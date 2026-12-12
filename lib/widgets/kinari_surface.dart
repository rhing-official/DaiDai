import 'package:flutter/material.dart';

import '../theme/style_shapes.dart';
import 'ring_list_scope.dart' show FaceHidden;

import '../theme/kinari/kinari_theme.dart';
import '../theme/slant/slant_theme.dart';
import 'kinari_nav_bar.dart' show paintKinariInset, paintKinariInsetShadows;

/// へこんだ面。[child]の背面に、へこみを描く（内側の影と明かり）。
class KinariInset extends StatelessWidget {
  const KinariInset({
    required this.color,
    required this.child,
    this.radius = 16,
    this.padding = EdgeInsets.zero,
    this.depth = 1,
    this.well,
    this.stretchX = false,
    super.key,
  });

  /// 幅が動く部品で、影の画像を使い回す（[paintKinariInsetShadows]参照）。[well]とは併用しない。
  final bool stretchX;

  final Color color;
  final double radius;
  final EdgeInsetsGeometry padding;

  /// 指定すると、[color]の面（紙色）のへこみの中に、この色の面が、3px内側で、さらにへこんで嵌まる
  /// （選択中のアクセント色。面の周りに、へこみの縁が残る）。
  final Color? well;

  /// へこみの深さ（既定1。濃い色の面は、影が目立たない為、大きくする）。
  final double depth;
  final Widget child;

  @override
  Widget build(BuildContext context) => FaceHidden.of(context)
      // 揺らぎの選択中の行は、面（へこみ）を描かない（2026-12-12）。
      ? Padding(padding: padding, child: child)
      : CustomPaint(
          painter: _InsetPainter(
            color,
            radius,
            depth,
            well,
            stretchX,
            // 形の範囲の中（紙肌）では、角を落とした多角形のへこみにする（2026-12-12）。
            polygon: StyleShapeScope.of(context) == StyleShapeKind.kinari,
          ),
          child: Padding(padding: padding, child: child),
        );
}

class _InsetPainter extends CustomPainter {
  _InsetPainter(
    this.base,
    this.radius,
    this.depth,
    this.well,
    this.stretchX, {
    this.polygon = false,
  });

  final bool polygon;

  final bool stretchX;

  final Color base;
  final double radius;
  final double depth;
  final Color? well;

  @override
  void paint(Canvas canvas, Size size) {
    if (polygon) {
      _paintPolygon(canvas, Offset.zero & size, base, radius, depth, 1);
      final w = well;
      if (w != null) {
        _paintPolygon(
          canvas,
          (Offset.zero & size).deflate(3),
          w,
          (radius - 3).clamp(0, 100).toDouble(),
          depth,
          0.3,
        );
      }
      return;
    }
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final w = well;
    if (w == null) {
      paintKinariInset(
        canvas,
        outer,
        base,
        const Offset(1.5, 2),
        depth: depth,
        stretchX: stretchX,
      );
      return;
    }
    paintKinariInset(canvas, outer, base, const Offset(1.5, 2));
    final inner = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(3),
      Radius.circular((radius - 3).clamp(0, 100).toDouble()),
    );
    paintKinariInset(
      canvas,
      inner,
      w,
      const Offset(1.5, 2),
      depth: depth,
      light: 0.3,
    );
  }

  @override
  bool shouldRepaint(covariant _InsetPainter old) =>
      old.base != base ||
      old.radius != radius ||
      old.depth != depth ||
      old.well != well ||
      old.stretchX != stretchX ||
      old.polygon != polygon;
}

/// 角を落とした多角形のへこみ。面を塗り、多角形で切り抜いて、内側の影を重ねる。
void _paintPolygon(
  Canvas canvas,
  Rect rect,
  Color color,
  double radius,
  double depth,
  double light,
) {
  final path = PolygonBorder(
    StyleShapeKind.kinari,
    radius: radius,
  ).getOuterPath(rect);
  canvas.drawPath(path, Paint()..color = color);
  canvas.save();
  canvas.clipPath(path);
  paintKinariInsetShadows(
    canvas,
    RRect.fromRectAndRadius(rect, Radius.zero),
    const Offset(1.5, 2),
    depth: depth,
    light: light,
    dark: color.computeLuminance() < 0.2,
  );
  canvas.restore();
}

/// 一覧の行の箱。選択中は、アクセントカラーの、へこんだ面。選ばれていない行は、へこんだ面。
/// 中の`ListTile`は、選択の塗りを持たせない（文字・アイコン色は[kinariTileForeground]）。
class KinariTileFrame extends StatelessWidget {
  const KinariTileFrame({
    required this.selected,
    required this.child,
    this.radius = 12,
    super.key,
  });

  final bool selected;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (selected) {
      // アクセントカラーの面も、へこませる（影を深くして、凹みが見えるようにする）。
      return KinariInset(
        color: scheme.surface,
        well: scheme.primary,
        radius: radius,
        depth: 2.2,
        child: child,
      );
    }
    return KinariInset(color: scheme.surface, radius: radius, child: child);
  }
}

/// 紙肌の一覧の行の、選択中の文字・アイコン色。紙肌でなければ`null`（既定のまま）。
Color? kinariTileForeground(BuildContext context, bool selected) =>
    selected && isKinariTheme(context)
    ? Theme.of(context).colorScheme.onPrimary
    : null;

/// 紙肌のバナーの外枠。へこみの中にアクセントカラーの面を嵌める（選択中のタブと同じ作り、
/// 2026-12-07）。左右に余白を取る。中身の文字は`onPrimary`にする。
class KinariBannerFrame extends StatelessWidget {
  const KinariBannerFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    child: KinariInset(
      color: Theme.of(context).colorScheme.surface,
      well: Theme.of(context).colorScheme.primary,
      depth: 2.2,
      radius: 12,
      child: Material(type: MaterialType.transparency, child: child),
    ),
  );
}

/// 紙肌の、メッセージ画面の上のボタンの丸い札（メニューチップ）。へこんだ丸に、アイコン。
class KinariIconBadge extends StatelessWidget {
  const KinariIconBadge({required this.icon, this.size = 32, super.key});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return KinariInset(
      color: scheme.surface,
      radius: size / 2,
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(icon, size: size * 0.6, color: scheme.onSurface),
      ),
    );
  }
}

/// ポップアップ（ダイアログ・メニュー・シート）の形。細い縁に、内側の影と明かり（へこみ）を重ねる。
/// 面の色は、呼び出し側が少し濃い紙色で塗る。
class KinariInsetBorder extends RoundedRectangleBorder {
  const KinariInsetBorder({
    super.borderRadius,
    super.side,
    this.depth = 1,
    this.light = 1,
  });

  /// へこみの深さと、白い明かりの強さ。アクセントカラーの面（ボタン）は、深く、明かりは弱くする。
  final double depth;
  final double light;

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final rrect = borderRadius.resolve(textDirection).toRRect(rect);
    paintKinariInsetShadows(
      canvas,
      rrect,
      const Offset(1.5, 2),
      depth: depth,
      light: light,
    );
    super.paint(canvas, rect, textDirection: textDirection);
  }

  @override
  KinariInsetBorder copyWith({
    BorderSide? side,
    BorderRadiusGeometry? borderRadius,
  }) => KinariInsetBorder(
    borderRadius: borderRadius ?? this.borderRadius,
    side: side ?? this.side,
    depth: depth,
    light: light,
  );

  @override
  KinariInsetBorder scale(double t) => KinariInsetBorder(
    borderRadius: borderRadius * t,
    side: side.scale(t),
    depth: depth,
    light: light,
  );
}

/// へこんだ丸いボタン（紙肌）。内側の影と明かりのある丸に、細い線を巡らせる。[color]は面の色（紙色、またはアクセント）、[lineColor]は線の色。
class KinariInsetCircle extends StatelessWidget {
  const KinariInsetCircle({
    required this.color,
    required this.lineColor,
    required this.size,
    required this.child,
    this.onTap,
    super.key,
  });

  final Color color;
  final Color lineColor;
  final double size;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: _InsetCirclePainter(color, lineColor),
      child: Material(
        color: Colors.transparent,
        shape: appCircle(context),
        clipBehavior: Clip.antiAlias,
        child: InkResponse(
          onTap: onTap,
          containedInkWell: true,
          customBorder: appCircle(context),
          child: Center(child: child),
        ),
      ),
    ),
  );
}

class _InsetCirclePainter extends CustomPainter {
  _InsetCirclePainter(this.color, this.line);

  final Color color;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(3);
    // へこんだ丸（内側の影と明かり）。浮かせない。
    paintKinariInset(
      canvas,
      RRect.fromRectAndRadius(rect, Radius.circular(rect.shortestSide / 2)),
      color,
      const Offset(2, 3),
      depth: 2,
    );
    canvas.drawCircle(
      rect.center,
      rect.shortestSide / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = line.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(covariant _InsetCirclePainter old) =>
      old.color != color || old.line != line;
}

/// へこんだ面の[Decoration]（2026-11-27）。`Container(decoration: ...)`の背景に使える、[KinariInset]
/// と同じへこみ（紙より少し濃い面に、内側の影と明かり）。ポップアップの背景が、枠線付きの平らな面
/// ではなく、へこんで見えるようにする。
class KinariInsetDecoration extends Decoration {
  const KinariInsetDecoration({required this.color, this.radius = 16});

  /// 面の色（紙色。実際は、これより少し濃く塗る）。
  final Color color;
  final double radius;

  @override
  Path getClipPath(Rect rect, TextDirection textDirection) =>
      Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _KinariInsetDecorationPainter(this);

  @override
  bool operator ==(Object other) =>
      other is KinariInsetDecoration &&
      other.color == color &&
      other.radius == radius;

  @override
  int get hashCode => Object.hash(color, radius);
}

class _KinariInsetDecorationPainter extends BoxPainter {
  _KinariInsetDecorationPainter(this.decoration);

  final KinariInsetDecoration decoration;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null) return;
    final rrect = RRect.fromRectAndRadius(
      offset & size,
      Radius.circular(decoration.radius),
    );
    paintKinariInset(canvas, rrect, decoration.color, const Offset(1.5, 2));
  }
}

/// 紙肌の、へこんだ[BoxDecoration]（2026-12-07）。塗り・縁は[BoxDecoration]のまま、その上に
/// 内側の影と明かりを重ねる。`BoxDecoration`を受け取る所へ、そのまま渡せる。
/// 中身が不透明な時（画像など）は、前面の装飾として重ねる。
class KinariInsetBoxDecoration extends BoxDecoration {
  const KinariInsetBoxDecoration({
    super.color,
    super.border,
    super.borderRadius,
    super.shape,
    this.depth = 1,
  });

  final double depth;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _KinariInsetBoxPainter(this, super.createBoxPainter(onChanged));

  @override
  bool operator ==(Object other) =>
      other is KinariInsetBoxDecoration &&
      other.depth == depth &&
      super == other;

  @override
  int get hashCode => Object.hash(super.hashCode, depth);
}

class _KinariInsetBoxPainter extends BoxPainter {
  _KinariInsetBoxPainter(this.decoration, this.box);

  final KinariInsetBoxDecoration decoration;
  final BoxPainter box;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    box.paint(canvas, offset, configuration);
    final size = configuration.size;
    if (size == null) return;
    final rect = offset & size;
    final radius = decoration.shape == BoxShape.circle
        ? BorderRadius.circular(rect.shortestSide / 2)
        : (decoration.borderRadius?.resolve(configuration.textDirection) ??
              BorderRadius.zero);
    final color = decoration.color;
    paintKinariInsetShadows(
      canvas,
      radius.toRRect(rect),
      const Offset(1.5, 2),
      depth: decoration.depth,
      dark: color != null && color.a > 0.5 && color.computeLuminance() < 0.2,
    );
  }

  @override
  void dispose() {
    box.dispose();
    super.dispose();
  }
}

/// 紙肌の入力欄の枠。縁の内側に、へこみの影と明かりを重ねる（2026-12-07）。
class KinariInsetInputBorder extends OutlineInputBorder {
  const KinariInsetInputBorder({
    super.borderSide,
    super.borderRadius = const BorderRadius.all(Radius.circular(12)),
    super.gapPadding,
  });

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) {
    paintKinariInsetShadows(
      canvas,
      borderRadius.resolve(textDirection).toRRect(rect),
      const Offset(1.5, 2),
    );
    super.paint(
      canvas,
      rect,
      gapStart: gapStart,
      gapExtent: gapExtent,
      gapPercentage: gapPercentage,
      textDirection: textDirection,
    );
  }

  @override
  KinariInsetInputBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) => KinariInsetInputBorder(
    borderSide: borderSide ?? this.borderSide,
    borderRadius: borderRadius ?? this.borderRadius,
    gapPadding: gapPadding ?? this.gapPadding,
  );

  @override
  KinariInsetInputBorder scale(double t) => KinariInsetInputBorder(
    borderSide: borderSide.scale(t),
    borderRadius: borderRadius * t,
    gapPadding: gapPadding * t,
  );
}

/// 紙肌の並べ替えで、掴んで動かしている行に影を付けない。他のスタイルは`null`（標準のまま）。
ReorderItemProxyDecorator? kinariReorderProxy(BuildContext context) =>
    isKinariTheme(context)
    ? (child, index, animation) =>
          Material(type: MaterialType.transparency, child: child)
    : null;
