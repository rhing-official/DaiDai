import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// [child]の周りに、[inset]ずつの余白を足して描かせ、自身のレイアウトの大きさは、余白を除いた
/// [child]本来の大きさにする（2026-12-12）。
///
/// 親が自身の矩形で子を切り抜く部品（Web・iOSの`PointerInterceptor`の`Stack`は`hardEdge`）の中に、
/// 矩形の外へ広がる描き（揺らぎの2枚のラベル）を置く時に使う。この部品を、切り抜く親の中へ置き、
/// 子を、余白ごと、親に包ませる。切り抜く親の矩形が、余白の分だけ広がり、本来の配置は変わらない。
///
/// 使い方: 切り抜く親を、この部品の子の側に入れ、その中で、本体に同じ[inset]の`Padding`を付ける。
/// `OverflowInset(inset: 40, child: PointerInterceptor(child: Padding(padding: EdgeInsets.all(40),
/// child: 本体)))`。切り抜く親の矩形は、余白の分だけ広がり、本体の配置は変わらない。
class OverflowInset extends SingleChildRenderObjectWidget {
  const OverflowInset({required this.inset, super.child, super.key});

  /// 四辺に足す余白。[child]は、この分だけ大きく、レイアウトされる。
  final double inset;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderOverflowInset(inset);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderOverflowInset renderObject,
  ) {
    renderObject.inset = inset;
  }
}

class _RenderOverflowInset extends RenderShiftedBox {
  _RenderOverflowInset(this._inset) : super(null);

  double _inset;
  set inset(double value) {
    if (_inset == value) return;
    _inset = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    // 子には、余白の分だけ広い制約を渡す。子が余白を含む大きさになる。
    child.layout(
      BoxConstraints(
        maxWidth: constraints.maxWidth + _inset * 2,
        maxHeight: constraints.maxHeight + _inset * 2,
      ),
      parentUsesSize: true,
    );
    size = constraints.constrain(
      Size(child.size.width - _inset * 2, child.size.height - _inset * 2),
    );
    (child.parentData! as BoxParentData).offset = Offset(-_inset, -_inset);
  }
}
