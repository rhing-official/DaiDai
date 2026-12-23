import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// 骨組み（[Skeletonized]）で、この部品の形を1つの塊として写す目印（2026-12-23）。
/// 丸いアイコンやボタンは、文字でも画像でもなく、そのままでは拾えない。
/// レイアウトと描画は変えない。
class SkeletonShape extends SingleChildRenderObjectWidget {
  const SkeletonShape({this.radius = 999, required super.child, super.key});

  /// 角の丸み。大きければ円になる。
  final double radius;

  @override
  RenderSkeletonShape createRenderObject(BuildContext context) =>
      RenderSkeletonShape(radius);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderSkeletonShape renderObject,
  ) => renderObject.radius = radius;
}

class RenderSkeletonShape extends RenderProxyBox {
  RenderSkeletonShape(this.radius);

  double radius;
}
