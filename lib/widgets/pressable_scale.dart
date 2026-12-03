import 'package:flutter/widgets.dart';

import '../theme/motion.dart';

/// 押している間だけ少し縮み、離すと弾んで戻る（2026-11-05）。押下は`Listener`で拾う
/// ので、子の`InkWell`・`GestureDetector`のタップを邪魔しない。端末の「動きを減らす」
/// 設定では動かさない。
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.scale = pressScale,
    this.pressedOverride,
  });

  final Widget child;
  final bool enabled;
  final double scale;

  /// nullでなければ、押下の検出（`Listener`）ではなく、この値で縮める（2026-12-03）。メニュー
  /// チップを押したまま滑らせる間、縮みを、最初に押したチップではなく、指が乗っているチップへ
  /// 移す為に使う（選択の動きと同じ）。
  final bool? pressedOverride;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _down = false;

  @override
  void didUpdateWidget(PressableScale old) {
    super.didUpdateWidget(old);
    // 上書きが終わったら、押下の検出の状態は捨てる（滑らせている間に、押した瞬間の「押下」が
    // 残って、縮んだままにならないように）。
    if (old.pressedOverride != null && widget.pressedOverride == null) {
      _down = false;
    }
  }

  void _set(bool down) {
    if (_down == down || !mounted) return;
    setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || reduceMotion(context)) return widget.child;
    final pressed = widget.pressedOverride ?? _down;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: pressed ? widget.scale : 1,
        duration: pressDuration,
        curve: pressed ? Curves.easeOut : springCurve,
        child: widget.child,
      ),
    );
  }
}
