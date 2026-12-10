import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../features/yokocho/yokocho_skeleton.dart' show TypedSkeletonBlock;

/// 子の画面を、そのままの寸法で描き、文字と画像の位置に、type revealの棒を重ねる
/// 骨組みへ変える（2026-12-10）。子は見えず、触れない。画面の形は、子が決めるので、
/// 画面を変えれば、骨組みも付いてくる。
///
/// 理想は、アバターや囲みの形まで写すこと。ここでは、描画の木から拾える文字
/// （`RenderParagraph`）と画像（`RenderImage`）だけを棒にする。独自に描く丸い
/// アバターなどは、拾えず、棒にならない。代わりに、メニューチップや一覧の行の
/// 位置・大きさは、本物のまま出る。
class Skeletonized extends StatefulWidget {
  const Skeletonized({
    required this.child,
    required this.color,
    this.fallback,
    super.key,
  });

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
  List<Rect> _rects = const [];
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
    final found = <Rect>[];
    void visit(RenderObject node) {
      if (node is RenderOffstage && node.offstage) return;
      if (node is RenderParagraph || node is RenderImage) {
        final box = node as RenderBox;
        if (box.hasSize && box.attached && !box.size.isEmpty) {
          final topLeft = box.localToGlobal(Offset.zero, ancestor: root);
          final rect = topLeft & box.size;
          if (rect.overlaps(Offset.zero & root.size)) found.add(rect);
        }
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

    visit(root);
    found.sort((a, b) {
      final dy = a.top.compareTo(b.top);
      return dy != 0 ? dy : a.left.compareTo(b.left);
    });
    if (!_sameRects(found, _rects)) setState(() => _rects = found);
  }

  static bool _sameRects(List<Rect> a, List<Rect> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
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
        if (_rects.isEmpty && widget.fallback != null) widget.fallback!,
        if (_rects.isNotEmpty)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Stack(
                children: [
                  for (var i = 0; i < _rects.length; i++)
                    Positioned.fromRect(
                      rect: _rects[i],
                      child: _bar(i, _rects[i]),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }

  Widget _bar(int index, Rect rect) {
    // 打たれる順番ごとに、始まりを少しずつ遅らせる。
    final start = (index * 0.03) % 0.6;
    final p = ((_controller.value - start) / 0.3).clamp(0.0, 1.0);
    // 文字は、行の高さの中で、少し細い棒にする。
    final isText = rect.height < 80;
    final height = isText ? rect.height * 0.7 : rect.height;
    return Align(
      alignment: Alignment.centerLeft,
      child: TypedSkeletonBlock(
        width: rect.width,
        height: height,
        radius: isText ? 6 : 12,
        progress: p,
        color: widget.color,
      ),
    );
  }
}
