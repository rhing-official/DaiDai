import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// 全ての子を、一番大きい子の幅と高さに揃えて、縦に並べる（2026-12-10）。
///
/// 設定・身だしなみの項目一覧用。項目ごとに箱の大きさが違うと不揃いに見える為、幅は
/// 子の最大固有幅の最大値、高さは子の自然な高さの最大値に、全ての子を固定する。
/// 幅は親の制約でクランプする。`ListView`は固有の大きさを答えられないので、これを使う。
class UniformBlockColumn extends MultiChildRenderObjectWidget {
  UniformBlockColumn({
    required List<Widget> children,
    this.extraWidth = 0,
    super.key,
  }) : super(children: [for (final c in children) _UniformScope(child: c)]);

  /// 子の最大固有幅に足す余裕。`ListTile`の固有幅は、文字とアイコンの間の余白を数えず短めに
  /// 出る為、箱を描かない子（囲みの中の項目）が、文字を折り返さないよう足す。
  final double extraWidth;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderUniformBlockColumn(extraWidth: extraWidth);

  /// [context]が、この一覧の中に在るか。在る間は、項目が自分の幅へ縮まず（`blockFitWidth`）、
  /// この一覧が決めた幅いっぱいに広がる。
  static bool isInside(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_UniformScope>() != null;

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderUniformBlockColumn renderObject,
  ) {
    renderObject.extraWidth = extraWidth;
  }
}

class _UniformScope extends InheritedWidget {
  const _UniformScope({required super.child});

  @override
  bool updateShouldNotify(_UniformScope oldWidget) => false;
}

class _ParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderUniformBlockColumn extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ParentData> {
  _RenderUniformBlockColumn({required double extraWidth})
    : _extraWidth = extraWidth;

  double _extraWidth;
  set extraWidth(double value) {
    if (_extraWidth == value) return;
    _extraWidth = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ParentData) child.parentData = _ParentData();
  }

  Iterable<RenderBox> get _kids sync* {
    var child = firstChild;
    while (child != null) {
      yield child;
      child = (child.parentData! as _ParentData).nextSibling;
    }
  }

  double _width(BoxConstraints constraints) {
    var wanted = 0.0;
    for (final c in _kids) {
      wanted = math.max(wanted, c.getMaxIntrinsicWidth(double.infinity));
    }
    return (wanted + _extraWidth).clamp(
      constraints.minWidth,
      constraints.maxWidth,
    );
  }

  /// 決めた幅での、各子の固有の高さの最大値（寸法の問い合わせ用）。
  double _intrinsicHeight(double width) {
    var tallest = 0.0;
    for (final c in _kids) {
      tallest = math.max(tallest, c.getMaxIntrinsicHeight(width));
    }
    return tallest;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final width = _width(constraints);
    return constraints.constrain(
      Size(width, _intrinsicHeight(width) * _kids.length),
    );
  }

  @override
  void performLayout() {
    final width = _width(constraints);
    // 1回目: 幅だけを固定して、各子の自然な高さを測る（子の中に、乾いた配置の問い合わせに
    // 答えられない物が有る為、実際に配置して測る）。
    var height = 0.0;
    for (final c in _kids) {
      c.layout(
        BoxConstraints(minWidth: width, maxWidth: width),
        parentUsesSize: true,
      );
      height = math.max(height, c.size.height);
    }
    // 2回目: 一番高い子の高さに、全ての子を固定する。
    var y = 0.0;
    for (final c in _kids) {
      c.layout(
        BoxConstraints.tightFor(width: width, height: height),
        parentUsesSize: true,
      );
      (c.parentData! as _ParentData).offset = Offset(0, y);
      y += c.size.height;
    }
    size = constraints.constrain(Size(width, y));
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      computeMaxIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) {
    var wanted = 0.0;
    for (final c in _kids) {
      wanted = math.max(wanted, c.getMaxIntrinsicWidth(double.infinity));
    }
    return wanted + _extraWidth;
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _intrinsicHeight(width) * _kids.length;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
