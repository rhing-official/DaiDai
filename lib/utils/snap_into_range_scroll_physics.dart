import 'package:flutter/widgets.dart';

/// 範囲の外に出た位置を、動きを見せずに、同じフレーム内で端へ合わせる（2026-12-07）。
///
/// メッセージ一覧は、返信先などへ飛ぶ時、飛び先の下端を画面の中央に置く。飛び先から一覧の
/// 端まで画面の半分に満たないと、その位置はスクロール範囲の外になる。標準の動きは、一度
/// そのまま描いてから、ばねで端へ戻すので、画面が跳ねて見えた。落ち着く位置は標準と同じ。
class SnapIntoRangeScrollPhysics extends ClampingScrollPhysics {
  const SnapIntoRangeScrollPhysics({super.parent});

  @override
  SnapIntoRangeScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      SnapIntoRangeScrollPhysics(parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    final adjusted = super.adjustPositionForNewDimensions(
      oldPosition: oldPosition,
      newPosition: newPosition,
      isScrolling: isScrolling,
      velocity: velocity,
    );
    // 指で動かしている間や、慣性で動いている間は、触らない。
    if (isScrolling || velocity != 0) return adjusted;
    return adjusted.clamp(
      newPosition.minScrollExtent,
      newPosition.maxScrollExtent,
    );
  }
}
