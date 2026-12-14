import 'dart:math' as math;

/// ホームのタブを、指に追従して切り替える時の、層の組み立て（2026-12-13、ユーザー指示）。
///
/// タブの位置を、並びの中の小数の番号`scrub`（0〜`count - 1`）で表す。整数ならそのタブが
/// 全面に出ている。小数の間は、下の層が`lo`、その上に現れる層が`hi`で、`progress`（0〜1）だけ
/// 現れている。右スワイプで語らい一覧へ戻る時（`InteractiveSwipeBackController`）が、進み具合を
/// 指の位置から決めるのと同じ結びつき。
class ScrubLayers {
  const ScrubLayers({
    required this.lo,
    required this.hi,
    required this.progress,
  });

  /// 下の層の、並びの中の番号。
  final int lo;

  /// 現れる層の、並びの中の番号。最後の位置では`null`。
  final int? hi;

  /// 現れる層の進み具合。
  final double progress;
}

/// `scrub`から、層の組を決める。範囲外は端へ寄せる。`count`が0以下なら`null`。
ScrubLayers? scrubLayers(double scrub, int count) {
  if (count <= 0) return null;
  final v = scrub.clamp(0.0, (count - 1).toDouble());
  final lo = v.floor();
  if (lo >= count - 1) {
    return ScrubLayers(lo: count - 1, hi: null, progress: 0);
  }
  return ScrubLayers(lo: lo, hi: lo + 1, progress: v - lo);
}

/// 指を離した時の行き先（並びの中の番号）。最も近い整数へ寄せる。
/// `velocity`は、番号が増える向きを正とした、1秒当たりの速さ。しきい値を超えて動いていたら、
/// 離した位置が次の番号に届いていなくても、その向きの隣へ進める。
int scrubTarget(
  double scrub,
  int count, {
  double velocity = 0,
  double flingVelocity = 1.5,
}) {
  final last = math.max(0, count - 1);
  var target = scrub.round();
  if (velocity >= flingVelocity && target < scrub.ceil()) {
    target = scrub.ceil();
  } else if (velocity <= -flingVelocity && target > scrub.floor()) {
    target = scrub.floor();
  }
  return target.clamp(0, last);
}

/// タップ・外部からの切り替えで、今の画面が退く（めくれる）か（2026-12-14、ユーザー指示）。
/// 並びの番号が減る向きでは、今の画面が上に載ったまま退き、下の行き先が見える。増える向きでは、
/// 行き先が上に重なって現れる。指に追従する切り替え（[scrubLayers]が、番号の大きいほうを上の層
/// にする）と、同じ規則。どちらかが並びに無い時（`-1`）は、重ねて現す。
bool tabSwitchPeels({required int fromPos, required int toPos}) =>
    fromPos >= 0 && toPos >= 0 && toPos < fromPos;
