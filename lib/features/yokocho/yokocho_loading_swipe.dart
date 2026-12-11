import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../providers/home_shell_providers.dart';

/// 横丁を読み込んでいる間、横に引いた指の動きを、`HomeScreen`のタブの追従
/// （[HomeTabDragController]）へ渡す層（2026-12-11、ユーザー指示）。
///
/// 読み込みが終わるまでは、ページの中の差し込みJSが無く、横に引いても、隣のタブへ移れない。
/// そこで、骨組みを出している間だけ、WebViewの上に、この層を置く。読み込み中は、ページの中に
/// 触れる物が無い（骨組みが覆っている）ので、WebViewへ指を通さなくて良い。
/// 読み込みが終わると、この層は外れ、差し込みJSと[YokochoTabDragRelay]の経路に替わる。
///
/// 縦の動きと、タップは、拾わない。
class YokochoLoadingSwipeLayer extends StatefulWidget {
  const YokochoLoadingSwipeLayer({super.key, required this.controller});

  final HomeTabDragController controller;

  @override
  State<YokochoLoadingSwipeLayer> createState() =>
      _YokochoLoadingSwipeLayerState();
}

class _YokochoLoadingSwipeLayerState extends State<YokochoLoadingSwipeLayer> {
  bool _dragging = false;

  @override
  void dispose() {
    // 引いている途中で、読み込みが終わって層が外れても、タブの追従を宙に浮かせない。
    if (_dragging) {
      final onEnd = widget.controller.onEnd;
      Future.microtask(() => onEnd?.call(0));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // 認識が1つだけの時は、指を置いた直後から、動きが届く（縦の動きも、横の量0で届く）。
      // 横に動いた量が有る時だけ渡し、縦だけの動きでは、タブの追従を始めない。
      onHorizontalDragUpdate: (details) {
        final dx = details.delta.dx;
        if (dx == 0) return;
        _dragging = true;
        widget.controller.onDelta?.call(dx);
      },
      onHorizontalDragEnd: (details) {
        if (!_dragging) return;
        _dragging = false;
        widget.controller.onEnd?.call(details.velocity.pixelsPerSecond.dx);
      },
      onHorizontalDragCancel: () {
        if (!_dragging) return;
        _dragging = false;
        widget.controller.onEnd?.call(0);
      },
    );
  }
}
