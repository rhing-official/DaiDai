import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 選択の動き「衝撃」（2026-12-12追加、`SelectionMotion.impact`）。参考動画（ゲームのメニュー）を、
/// 30コマ毎秒で測った値から作った。
///
/// - 選択が変わった最初のコマで、項目が一斉に蹴られ、約0.1秒で、指数的に戻る。戻る時の行き過ぎは無い。
/// - 新しく選ばれた項目は、右へ蹴られて、少し右にずれた位置で止まる。外れた項目は、左へ蹴られて、元の位置へ戻る。
///   選択の近くの項目は、反対向きに、距離に反比例した大きさで蹴られる。
/// - 選択色は、選ばれる時、斜めの縁を持つ面が、左から右へ約0.11秒で満ちる。外れる時は、上から下へ約0.07秒で消える。
///
/// 理想と違う点（2026-12-12、ユーザーの承認を得て実装、`文書/日記.md`にも記載）:
/// ①参考動画の「次の行へ渡る細い欠片」は出さない。欠片は、前の行と次の行の間を、行の外側の領域を
/// またいで動く。一覧の行は、それぞれ独立した部品で、行の外へ描けないので、満ちる面だけで表した。
/// ②満ち始めの「右端が約6%突き出して戻る」動きは出さない。満ちる面は、項目の矩形で切り取られ、
/// 矩形の外へ突き出せない。斜めの縁が走ることで、勢いを表した。
/// ③蹴りの大きさは、動画の画素ではなく、論理ピクセルの固定値にした。動画の解像度は2560幅で、
/// アプリの項目の幅は一定ではないため、比率で合わせると、狭い項目でほとんど動かなくなる。

/// 蹴りが、減衰し切る長さ。時定数[kImpactTau]の5倍ほど。
const Duration kImpactKickDuration = Duration(milliseconds: 220);

/// 蹴りの時定数（秒）。動画では、1コマ毎に約0.25〜0.3倍へ減った。
const double kImpactTau = 0.04;

/// 選ばれた項目が、蹴りの後に残る、右へのずれ。
const double kImpactRestShift = 3;

/// 新しく選ばれた項目が、最初のコマで蹴られる量。
const Offset kImpactSelectedKick = Offset(10, -3);

/// 外れた項目が、最初のコマで蹴られる量。
const Offset kImpactDeselectedKick = Offset(-12, 0);

/// 選択の近くの項目が、反対向きに蹴られる量。距離で割る。
const double kImpactNeighbourKick = 7;

/// 蹴りが届く、選択からの距離の上限。
const int kImpactNeighbourReach = 3;

const Duration kImpactFillIn = Duration(milliseconds: 110);
const Duration kImpactFillOut = Duration(milliseconds: 70);

/// 選択が変わった知らせ。並び（`LiquidTileGroup`）が出し、項目が受ける。
class ImpactBus extends ChangeNotifier {
  int? previous;
  int? next;
  int serial = 0;

  void fire(int? prev, int? to) {
    previous = prev;
    next = to;
    serial++;
    notifyListeners();
  }
}

/// 位置[index]の項目が、選択の変化[prev]→[next]で、最初のコマに蹴られる量。
@visibleForTesting
Offset impactKickFor(int index, int? prev, int? next) {
  if (index == next) return kImpactSelectedKick;
  if (index == prev) return kImpactDeselectedKick;
  final anchor = next ?? prev;
  if (anchor == null) return Offset.zero;
  final dist = (index - anchor).abs();
  if (dist == 0 || dist > kImpactNeighbourReach) return Offset.zero;
  final dir = next != null ? -1.0 : 1.0;
  return Offset(dir * kImpactNeighbourKick / dist, 0);
}

/// 蹴りの減衰。[seconds]は、蹴られてからの経過。1から0へ、指数的に落ちる。
@visibleForTesting
double impactDecay(double seconds) => math.exp(-seconds / kImpactTau);

/// 並びの中の1項目。選択が変わると、蹴られて戻り、選択色が面で満ちる。
class ImpactTile extends StatefulWidget {
  const ImpactTile({
    required this.index,
    required this.selected,
    required this.bus,
    required this.builder,
    this.fill = false,
    super.key,
  });

  final int index;
  final bool selected;
  final ImpactBus bus;
  final Widget Function(BuildContext context, bool selected) builder;

  /// `LiquidTile.fill`と同じ。受けた幅いっぱいに広がる項目の時に真にする。
  final bool fill;

  @override
  State<ImpactTile> createState() => _ImpactTileState();
}

class _ImpactTileState extends State<ImpactTile> with TickerProviderStateMixin {
  // 選択の動きの設定に従う動きなので、`preserve`を指定する（CLAUDE.md、アニメーションの扱いの表）。
  late final AnimationController _kick = AnimationController(
    vsync: this,
    duration: kImpactKickDuration,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );
  late final AnimationController _fill = AnimationController(
    vsync: this,
    value: widget.selected ? 1 : 0,
    animationBehavior: AnimationBehavior.preserve,
  );
  Offset _start = Offset.zero;
  int _seenSerial = 0;
  bool _filling = true;

  @override
  void initState() {
    super.initState();
    _seenSerial = widget.bus.serial;
    widget.bus.addListener(_onBus);
  }

  @override
  void didUpdateWidget(covariant ImpactTile old) {
    super.didUpdateWidget(old);
    if (!identical(old.bus, widget.bus)) {
      old.bus.removeListener(_onBus);
      widget.bus.addListener(_onBus);
      _seenSerial = widget.bus.serial;
    }
    if (old.selected != widget.selected) {
      _filling = widget.selected;
      _fill.animateTo(
        widget.selected ? 1 : 0,
        duration: widget.selected ? kImpactFillIn : kImpactFillOut,
        curve: Curves.easeOut,
      );
    }
  }

  void _onBus() {
    if (widget.bus.serial == _seenSerial) return;
    _seenSerial = widget.bus.serial;
    final kick = impactKickFor(
      widget.index,
      widget.bus.previous,
      widget.bus.next,
    );
    if (kick == Offset.zero) return;
    // 選ばれた項目は、残るずれ（rest）を足した位置から、蹴りの始点へ飛ぶ。
    _start = kick;
    _kick.forward(from: 0);
  }

  @override
  void dispose() {
    widget.bus.removeListener(_onBus);
    _kick.dispose();
    _fill.dispose();
    super.dispose();
  }

  Offset get _offset {
    final rest = Offset(widget.selected ? kImpactRestShift : 0, 0);
    if (_kick.isCompleted) return rest;
    final seconds = _kick.value * kImpactKickDuration.inMilliseconds / 1000;
    final d = impactDecay(seconds);
    return rest + (_start - rest) * d;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_kick, _fill]),
      builder: (context, _) {
        final p = _fill.value;
        final Widget body;
        if (p <= 0) {
          body = widget.builder(context, false);
        } else if (p >= 1) {
          body = widget.builder(context, true);
        } else {
          body = Stack(
            fit: widget.fill ? StackFit.passthrough : StackFit.loose,
            children: [
              widget.builder(context, false),
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipPath(
                    clipper: _FillClipper(p, filling: _filling),
                    child: widget.builder(context, true),
                  ),
                ),
              ),
            ],
          );
        }
        final o = _offset;
        return o == Offset.zero
            ? body
            : Transform.translate(offset: o, child: body);
      },
    );
  }
}

/// 選択色の面の切り取り。満ちる時は、斜めの縁が左から右へ走り、外れる時は、上から下へ消える。
class _FillClipper extends CustomClipper<Path> {
  const _FillClipper(this.p, {required this.filling});

  final double p;
  final bool filling;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    if (!filling) {
      // 残る領域は、下から。上から下へ消えていく。
      return Path()..addRect(Rect.fromLTRB(0, h * (1 - p), w, h));
    }
    final skew = h * 0.5;
    final xTop = p * (w + skew);
    return Path()
      ..moveTo(0, 0)
      ..lineTo(xTop, 0)
      ..lineTo(xTop - skew, h)
      ..lineTo(0, h)
      ..close();
  }

  @override
  bool shouldReclip(covariant _FillClipper old) =>
      old.p != p || old.filling != filling;
}
