import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../features/yokocho/yokocho_skeleton.dart' show TypedSkeletonBlock;
import 'skeleton_shape.dart';

/// 子の画面を、そのままの寸法で描き、文字と画像の位置に、type revealの棒を重ねる
/// 骨組みへ変える（2026-12-10）。子は見えず、触れない。画面の形は、子が決めるので、
/// 画面を変えれば、骨組みも付いてくる。
///
/// 描画の木から拾える文字（`RenderParagraph`、実際の字の範囲）と画像（`RenderImage`）を棒にする。
/// アバターやボタンのように独自に描く部品は、[SkeletonShape]で囲んだ形を1つの塊にする。
/// 行の箱や枠線は描かず、中身の形だけを出す。
class Skeletonized extends StatefulWidget {
  const Skeletonized({
    required this.child,
    required this.color,
    this.fallback,
    this.squareShapes = false,
    super.key,
  });

  /// 角の立つスタイル（劇画）では、形の角を丸めない。
  final bool squareShapes;

  final Widget child;

  /// 棒の色。
  final Color color;

  /// 棒を1つも拾えていない間に出す、代わりの骨組み。
  final Widget? fallback;

  @override
  State<Skeletonized> createState() => _SkeletonizedState();
}

class _SkeletonizedState extends State<Skeletonized>
    with SingleTickerProviderStateMixin {
  final _childKey = GlobalKey();
  late final AnimationController _controller;
  List<_Shape> _shapes = const [];
  bool _scheduled = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _collect() {
    _scheduled = false;
    if (!mounted) return;
    final root = _childKey.currentContext?.findRenderObject();
    if (root is! RenderBox || !root.hasSize) return;
    final found = <_Shape>[];
    final bounds = Offset.zero & root.size;
    void add(RenderBox box, Rect local, double? radius) {
      final rect = MatrixUtils.transformRect(box.getTransformTo(root), local);
      // 高さがほぼ無い物は写さない。幅を揃える為の見えない行（語らいの切り替えの箱）が、
      // 細い線になる。
      if (rect.height >= 4 && rect.overlaps(bounds)) {
        found.add((rect: rect, radius: radius));
      }
    }

    void visit(RenderObject node) {
      if (node is RenderOffstage && node.offstage) return;
      if (node is RenderOpacity && node.opacity == 0) return;
      if (node is RenderSkeletonShape) {
        if (node.hasSize) {
          final radius = widget.squareShapes ? 2.0 : node.radius;
          add(node, Offset.zero & node.size, radius);
        }
        return;
      }
      if (node is RenderParagraph) {
        if (!node.hasSize) return;
        final length = node.text.toPlainText(includePlaceholders: false).length;
        for (final box in node.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: length),
        )) {
          // 省略された文字の範囲は、部品の外へはみ出すので、部品の中に収める。
          // 字の範囲の端は、書体によって1px未満ずれる。整数に揃える。
          final glyphs = Rect.fromLTRB(
            box.left.floorToDouble(),
            box.top,
            box.right.ceilToDouble(),
            box.bottom,
          );
          add(node, glyphs.intersect(Offset.zero & node.size), null);
        }
        return;
      }
      if (node is RenderImage) {
        if (node.hasSize) add(node, Offset.zero & node.size, 12);
        return;
      }
      if (node is RenderIndexedStack) {
        final index = node.index;
        if (index == null) return;
        var child = node.firstChild;
        for (var i = 0; child != null; i++) {
          if (i == index) visit(child);
          child = node.childAfter(child);
        }
        return;
      }
      node.visitChildren(visit);
    }

    root.visitChildren(visit);
    found.sort((a, b) {
      final dy = a.rect.top.compareTo(b.rect.top);
      return dy != 0 ? dy : a.rect.left.compareTo(b.rect.left);
    });
    if (!listEquals(found, _shapes)) setState(() => _shapes = found);
  }

  @override
  Widget build(BuildContext context) {
    // 子の中身は、データが届くたびに変わるので、毎フレーム、拾い直して、変わった時だけ描き直す。
    if (!_scheduled) {
      _scheduled = true;
      SchedulerBinding.instance.addPostFrameCallback((_) => _collect());
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Opacity(
          opacity: 0,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: KeyedSubtree(key: _childKey, child: widget.child),
            ),
          ),
        ),
        if (_shapes.isEmpty && widget.fallback != null) widget.fallback!,
        if (_shapes.isNotEmpty)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Stack(
                children: [
                  for (var i = 0; i < _shapes.length; i++)
                    Positioned.fromRect(
                      rect: _shapes[i].rect,
                      child: _bar(i, _shapes[i]),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }

  Widget _bar(int index, _Shape shape) {
    // 打たれる順番ごとに、始まりを少しずつ遅らせる。
    final start = (index * 0.03) % 0.6;
    final p = ((_controller.value - start) / 0.3).clamp(0.0, 1.0);
    final radius = shape.radius;
    // 文字は、行の高さの中で、少し細い棒にする。印を付けた形は、大きさのまま。
    final isText = radius == null;
    final rect = shape.rect;
    return Align(
      alignment: Alignment.centerLeft,
      child: TypedSkeletonBlock(
        width: rect.width,
        height: isText ? rect.height * 0.7 : rect.height,
        radius: radius ?? 6,
        progress: p,
        color: widget.color,
      ),
    );
  }
}

/// 写す形1つ。[radius]がnullなら文字の棒。
typedef _Shape = ({Rect rect, double? radius});
