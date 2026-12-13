import 'preserved_motion.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/style_shapes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'nav_chip.dart';

/// 帯の内側の余白。
const double _kPad = 6;

/// メニューチップの帯を、紙にへこんだ帯にする（2026-11-26、紙肌スタイル）。選ばれた項目には、
/// アクセントカラーの丸い印が重なり、選択が移ると滑る。「選択の動き」が
/// 「なし」なら、その場で移る。柔らかい内側の影とわずかな浮きは、このスタイルのこの帯だけの例外。
///
/// [child]は、チップを並べたRow/Column。チップ同士の間は[kNavChipGap]、1つの大きさは
/// [kNavChipSize]として、印の位置を計算する。
class KinariNavBar extends ConsumerWidget {
  const KinariNavBar({
    required this.child,
    required this.count,
    required this.selectedIndex,
    required this.vertical,
    super.key,
  });

  final Widget child;
  final int count;
  final int? selectedIndex;
  final bool vertical;

  // メニューチップは、スタイルごとに形を変えない（2026-12-12、ユーザー指示）。劇画・版画・
  // チョーク・紙肌の多角形の範囲を、ここで止める。斜陽の形は、斜陽自身の判定で描く。
  @override
  Widget build(BuildContext context, WidgetRef ref) => StyleShapeScope(
    kind: null,
    child: Builder(builder: (context) => _buildInner(context, ref)),
  );

  Widget _buildInner(BuildContext context, WidgetRef ref) {
    final target = (selectedIndex ?? -1).toDouble();
    final scheme = Theme.of(context).colorScheme;
    return PreservedTweenAnimationBuilder<double>(
      tween: Tween(end: target),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (context, position, child) => RingBarPosition(
        position: position,
        child: CustomPaint(
          painter: _KinariBarPainter(
            position: position,
            vertical: vertical,
            base: scheme.surface,
            pill: scheme.primary,
          ),
          child: child,
        ),
      ),
      child: Padding(padding: const EdgeInsets.all(_kPad), child: child),
    );
  }
}

class _KinariBarPainter extends CustomPainter {
  _KinariBarPainter({
    required this.position,
    required this.vertical,
    required this.base,
    required this.pill,
  });

  /// 印の位置（項目の番号。小数は、滑っている途中）。負なら印なし。
  final double position;
  final bool vertical;
  final Color base;
  final Color pill;

  static const double _radius = 28;

  @override
  void paint(Canvas canvas, Size size) {
    // 横並びとして描き、縦並びは、同じ描画を、90度回して使う（影の向きも共通）。
    final length = vertical ? size.height : size.width;
    final thickness = vertical ? size.width : size.height;
    canvas.save();
    if (vertical) {
      canvas.translate(size.width, 0);
      canvas.rotate(math.pi / 2);
    }
    final r = math.min(_radius, thickness / 2);
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, length, thickness),
      Radius.circular(r),
    );
    // へこんだ帯: 紙より少し濃い色に、内側の影（上）と明かり（下）。
    // 画面では、どちらの向きでも、左上の縁の内側に影が落ちる（回した分を打ち消した向き）。
    final shadowOffset = vertical ? const Offset(3, -2) : const Offset(2, 3);
    paintKinariInset(canvas, rrect, base, shadowOffset);

    if (position >= 0) {
      final center =
          _kPad + position * (kNavChipSize + kNavChipGap) + kNavChipSize / 2;
      // 正円（チップの丸より少し小さく、帯の厚みに収まる大きさ）。
      final h = math.min(kNavChipSize - 6, thickness - 12);
      final rect = Rect.fromCenter(
        center: Offset(center, thickness / 2),
        width: h,
        height: h,
      );
      // 囲んだ範囲は、帯よりさらにへこませ、アクセントカラーで塗り潰す（2026-11-27。以前は
      // 塗らず、線で囲むだけだった）。アクセントの面が、へこんだ穴に嵌まって見える。
      final circle = RRect.fromRectAndRadius(rect, Radius.circular(h / 2));
      paintKinariInset(canvas, circle, pill, shadowOffset * 1.3, depth: 2.4);
      // 縁は、同じ色の線で囲む。
      canvas.drawRRect(
        circle,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = pill,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _KinariBarPainter old) =>
      old.position != position ||
      old.vertical != vertical ||
      old.base != base ||
      old.pill != pill;
}

/// へこみ（紙より少し濃い面に、内側の影と明かり）を描く。[offset]は、影の向き。
void paintKinariInset(
  Canvas canvas,
  RRect rrect,
  Color base,
  Offset offset, {
  double depth = 1,
  double light = 1,
  bool stretchX = false,
}) {
  // 暗い面は、黒へ寄せない。背景と同じ暗さに沈み、へこみの輪郭が見えなくなる（2026-12-13、
  // 暗い背景で紙肌が目立たない不具合）。暗い面は、下と右の縁の明かりで、へこみを見せる。
  final darkFace = base.computeLuminance() < 0.2;
  canvas.drawRRect(
    rrect,
    // 一覧の行・札は、背景と同じ色を渡す。真っ黒の背景では、黒い面が背景に溶けるので、暗い面は
    // 白へ10%寄せて、背景から浮かせてから、へこませる。
    Paint()
      ..color = darkFace
          ? Color.lerp(base, Colors.white, 0.1)!
          : Color.lerp(base, Colors.black, 0.04)!,
  );
  paintKinariInsetShadows(
    canvas,
    rrect,
    offset,
    depth: depth,
    light: light,
    // 暗い面では黒い影が見えにくいので、濃くする。
    dark: base.computeLuminance() < 0.2,
    stretchX: stretchX,
  );
}

/// へこみの内側の影と明かりだけを描く（面は塗らない）。中身の前に重ねて描く用。
///
/// 上と左の影が必ず勝つようにする（2026-12-07）。以前は、白い明かりを影の後に全周へぼかして
/// 重ねていた為、影が打ち消され、下の縁だけが光って、膨らんで見えた。明かりは先に、下と右の
/// 縁の細い三日月形にだけ置き、影は後に描く。小さい部品は、ずれとぼかしを縮める。
///
/// [stretchX]は、幅が動く部品の為の指定（2026-12-09）。影の画像を決まった幅で1枚だけ作り、
/// 左右の端はそのまま、横に一様な中央を引き伸ばして貼る。幅ごとに画像を作り直さない。
void paintKinariInsetShadows(
  Canvas canvas,
  RRect rrect,
  Offset offset, {
  double depth = 1,
  double light = 1,
  bool dark = false,
  bool stretchX = false,
}) {
  final rect = rrect.outerRect;
  if (rect.isEmpty) return;
  final dpr =
      ui.PlatformDispatcher.instance.implicitView?.devicePixelRatio ?? 1.0;
  var shape = rrect.shift(-rect.topLeft);
  // 端の幅。角の丸みに、影のずれとぼかしが届く分を足す。
  final cap = (math.max(rrect.tlRadiusX, rrect.trRadiusX) + 24).ceilToDouble();
  final stretched = stretchX && rect.width > cap * 2 + 8;
  if (stretched) {
    shape = RRect.fromLTRBAndCorners(
      0,
      0,
      cap * 2 + 8,
      shape.height,
      topLeft: shape.tlRadius,
      topRight: shape.trRadius,
      bottomRight: shape.brRadius,
      bottomLeft: shape.blRadius,
    );
  }
  final image = _insetShadowCache.imageFor(
    // 位置は含めない。同じ形の部品は、どこに在っても同じ画像を使う。
    (shape, offset, depth, light, dark, dpr),
    width: (shape.width * dpr).ceil(),
    height: (rect.height * dpr).ceil(),
    paint: (c) {
      c.scale(dpr);
      _drawInsetShadows(
        c,
        shape,
        offset,
        depth: depth,
        light: light,
        dark: dark,
      );
    },
  );
  final paint = Paint()..filterQuality = FilterQuality.low;
  if (!stretched) {
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      rect.topLeft & Size(image.width / dpr, image.height / dpr),
      paint,
    );
    return;
  }
  // 継ぎ目に隙間が出ないよう、画素の境で切り分け、縁のぼかしを切る。
  final capPx = (cap * dpr).roundToDouble();
  final endWidth = capPx / dpr;
  final h = image.height.toDouble();
  final height = h / dpr;
  paint.isAntiAlias = false;
  // 左端。
  canvas.drawImageRect(
    image,
    Rect.fromLTWH(0, 0, capPx, h),
    Rect.fromLTWH(rect.left, rect.top, endWidth, height),
    paint,
  );
  // 中央（引き伸ばす）。
  canvas.drawImageRect(
    image,
    Rect.fromLTWH(capPx, 0, 1, h),
    Rect.fromLTRB(
      rect.left + endWidth,
      rect.top,
      rect.right - endWidth,
      rect.top + height,
    ),
    paint,
  );
  // 右端。
  final rightStart = (shape.width * dpr - capPx).roundToDouble();
  canvas.drawImageRect(
    image,
    Rect.fromLTWH(rightStart, 0, capPx, h),
    Rect.fromLTWH(rect.right - endWidth, rect.top, endWidth, height),
    paint,
  );
}

/// へこみの影を描いた画像を覚える（2026-12-08）。ぼかしを部品ごとに毎コマ描くと、メッセージ画面の
/// 描画が1コマ50msを超えた。ImpellerはAndroidで描画の結果を覚えないので、自分で覚える。
final _insetShadowCache = _ImageCache(maxBytes: 32 << 20);

/// 覚えている影の画像の数。テスト用。
@visibleForTesting
int get kinariShadowCacheLength => _insetShadowCache._images.length;

/// 使っていない順に捨てる、画像の置き場。
class _ImageCache {
  _ImageCache({required this.maxBytes});

  final int maxBytes;
  final _images = <Object, ui.Image>{};
  int _bytes = 0;

  ui.Image imageFor(
    Object key, {
    required int width,
    required int height,
    required void Function(Canvas) paint,
  }) {
    final cached = _images.remove(key);
    if (cached != null) return _images[key] = cached;
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    picture.dispose();
    _images[key] = image;
    _bytes += width * height * 4;
    while (_bytes > maxBytes && _images.length > 1) {
      final oldest = _images.remove(_images.keys.first)!;
      _bytes -= oldest.width * oldest.height * 4;
      oldest.dispose();
    }
    return image;
  }
}

void _drawInsetShadows(
  Canvas canvas,
  RRect rrect,
  Offset offset, {
  required double depth,
  required double light,
  required bool dark,
}) {
  final scale = (rrect.outerRect.shortestSide / 32).clamp(0.45, 1.0);
  final o = offset * scale;
  canvas.save();
  canvas.clipRRect(rrect);
  // 暗い面では、黒い影が黒の上で見えない。明かりを、半減せず、強く・広くして、へこみの輪郭を
  // 出す（2026-12-13）。上と左の影が勝つ作りは変えない。
  canvas.drawPath(
    Path.combine(
      PathOperation.difference,
      Path()..addRRect(rrect),
      Path()..addRRect(rrect.shift(-o * (dark ? 1.0 : 0.8))),
    ),
    Paint()
      ..color = Colors.white.withValues(
        alpha: dark
            ? (0.3 * depth * light).clamp(0.0, 0.5)
            : (0.35 * depth * light).clamp(0.0, 0.45),
      )
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, scale),
  );
  canvas.drawPath(
    Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rrect.outerRect.inflate(60))
      ..addRRect(rrect.shift(o * 1.4)),
    Paint()
      ..color = Colors.black.withValues(
        alpha: ((dark ? 0.5 : 0.28) * depth).clamp(0.0, dark ? 0.75 : 0.55),
      )
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.8 * scale),
  );
  canvas.restore();
}

/// 選択色の塗りを、へこんで見せる（紙肌）。塗りのある所にだけ、チップの丸に沿った内側の影と
/// 明かりを重ねる（`srcATop`なので、塗りの外には出ない）。塗りを描いた層の中で、アイコンを
/// 描き直す前に呼ぶ。
void paintKinariRecess(Canvas canvas, Rect bounds, Iterable<Rect> chips) {
  canvas.saveLayer(bounds, Paint()..blendMode = BlendMode.srcATop);
  for (final r in chips) {
    paintKinariInsetShadows(
      canvas,
      RRect.fromRectAndRadius(r, Radius.circular(r.shortestSide / 2)),
      const Offset(2, 3),
      depth: 2.2,
      // 色の付いた面の上では、白い明かりを弱くする（強いと、塗りが白くかすんで見える）。
      light: 0.3,
    );
  }
  canvas.restore();
}

/// 分けた（液体・なし）紙肌スタイルのメニューチップ1つ分の、へこんだ丸。[fill]があれば（なしで選択中）、
/// 印を重ねる。
class KinariInsetChipPainter extends CustomPainter {
  KinariInsetChipPainter({required this.base, this.fill});

  final Color base;
  final Color? fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.shortestSide / 2),
    );
    paintKinariInset(canvas, rrect, base, const Offset(2, 3));
    // 選択中は、アクセントの塗りをへこませる（浮かせない）。
    final f = fill;
    if (f != null) {
      final inner = RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(3),
        Radius.circular(size.shortestSide / 2),
      );
      canvas.drawRRect(inner, Paint()..color = f);
      paintKinariInsetShadows(canvas, inner, const Offset(2, 3), depth: 2.2);
    }
  }

  @override
  bool shouldRepaint(covariant KinariInsetChipPainter old) =>
      old.base != base || old.fill != fill;
}

/// 大きなブロック（一覧の背景）の、へこんだ面。メニューチップの帯と同じ描き方。
class KinariInsetBlockPainter extends CustomPainter {
  KinariInsetBlockPainter(this.base, this.radius);

  final Color base;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    paintKinariInset(
      canvas,
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      base,
      const Offset(2, 3),
    );
  }

  @override
  bool shouldRepaint(covariant KinariInsetBlockPainter old) =>
      old.base != base || old.radius != radius;
}
