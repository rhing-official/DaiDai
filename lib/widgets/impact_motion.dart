import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/block/block_theme.dart' show isBlockTheme;
import '../theme/chalk/chalk_paint.dart';
import '../theme/chalk/chalk_theme.dart' show isChalkTheme;
import '../theme/kinari/kinari_theme.dart' show isKinariTheme;

/// 選択の動き「衝撃」（2026-12-12追加、`SelectionMotion.impact`）。参考動画（ゲームのメニュー）を、
/// 30コマ毎秒で測った値から作った。
///
/// - 選択が変わった最初のコマで、新しく選ばれた項目だけが右へ蹴られ、約0.1秒で、指数的に戻る。戻る時の
///   行き過ぎは無い。少し右にずれた位置で止まる。外れた項目と近くの項目は、動かさない。
/// - 選択色は、選ばれる時、面が左から右へ約0.11秒で満ちる。先頭の縁の形は、スタイルごとに変える（[ImpactEdge]）。
///   外れる時は、上から下へ約0.07秒で消える。
///
/// 理想と違う点（2026-12-12、ユーザーの承認を得て実装、`文書/日記.md`にも記載）:
/// 0. 参考動画では、外れた項目と選択の近くの項目も蹴られる。だが、列全体が振動して見える為、
///    ユーザー指示で、選択した項目だけを蹴るようにした。
/// ①参考動画の「次の行へ渡る細い欠片」は出さない。欠片は、前の行と次の行の間を、行の外側の領域を
/// またいで動く。一覧の行は、それぞれ独立した部品で、行の外へ描けないので、満ちる面だけで表した。
/// ②満ち始めの「右端が約6%突き出して戻る」動きは出さない。満ちる面は、項目の矩形で切り取られ、
/// 矩形の外へ突き出せない。斜めの縁が走ることで、勢いを表した。
/// ③蹴りの大きさは、動画の画素ではなく、論理ピクセルの固定値にした。動画の解像度は2560幅で、
/// アプリの項目の幅は一定ではないため、比率で合わせると、狭い項目でほとんど動かなくなる。

/// 蹴りが、減衰し切る長さ。時定数[kImpactTau]の5倍ほど。
const Duration kImpactKickDuration = Duration(milliseconds: 450);

/// 揺れの振幅が減る時定数（秒）。動画では、1コマ毎に約0.25〜0.3倍へ減ったが、往復を数回見せる為、
/// 長くした（2026-12-12、ユーザー指示。揺れが小さいとの指摘）。
const double kImpactTau = 0.09;

/// 揺れの往復の周波数（Hz）。減衰する間に、2〜3回、行き過ぎて戻る。
const double kImpactFrequency = 9;

/// 選ばれた項目が、蹴りの後に残る、右へのずれ。
const double kImpactRestShift = 3;

/// 新しく選ばれた項目が、最初のコマで蹴られる量。
const Offset kImpactSelectedKick = Offset(18, -5);

const Duration kImpactFillIn = Duration(milliseconds: 110);
const Duration kImpactFillOut = Duration(milliseconds: 70);

/// 選択色が満ちる時の、先頭の縁の形（2026-12-12）。スタイルごとの作りに合わせる。
/// 斜めの縁は、斜陽（平行四辺形）の作りで、他のスタイルには合わない。
enum ImpactEdge {
  /// 斜めの縁（斜陽、フラット、ガラス、劇画）。
  diagonal,

  /// 垂直の硬い縁。太い黒枠と硬い影の版画に合わせる。
  straight,

  /// 丸い先頭。へこんだ面へ染み込む紙肌に合わせる。
  soft,

  /// 手描きの、揺れた縁。チョークの線に合わせ、位置から決まる揺れ（`ChalkPaint.noise`）を使う。
  rough,
}

/// 今のスタイルの縁の形。
ImpactEdge impactEdgeOf(BuildContext context) {
  // チョークのテーマは、版画の枠の部品を流用する為、版画のマーカーも持つ。先に判定する。
  if (isChalkTheme(context)) return ImpactEdge.rough;
  if (isBlockTheme(context)) return ImpactEdge.straight;
  if (isKinariTheme(context)) return ImpactEdge.soft;
  return ImpactEdge.diagonal;
}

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
/// 蹴られるのは、新しく選ばれた項目だけ。
@visibleForTesting
Offset impactKickFor(int index, int? prev, int? next) =>
    index == next ? kImpactSelectedKick : Offset.zero;

/// 蹴りの振幅の包絡線。[seconds]は、蹴られてからの経過。1から0へ、指数的に落ちる。
@visibleForTesting
double impactDecay(double seconds) => math.exp(-seconds / kImpactTau);

/// 蹴られてから[seconds]後の位置。始点[start]から、減衰しながら[rest]の周りを往復して、止まる。
/// 参考動画は行き過ぎが無いが、揺れが小さいとのユーザー指示で、数回揺れるようにした（2026-12-12）。
@visibleForTesting
Offset impactOffsetAt(double seconds, Offset start, Offset rest) {
  final wave =
      impactDecay(seconds) * math.cos(2 * math.pi * kImpactFrequency * seconds);
  return rest + (start - rest) * wave;
}

/// 並びの中の1項目。選択が変わると、蹴られて戻り、選択色が面で満ちる。
class ImpactTile extends StatefulWidget {
  const ImpactTile({
    required this.index,
    required this.selected,
    required this.builder,
    this.bus,
    this.kickScale = 1.0,
    this.restShift = kImpactRestShift,
    this.fill = false,
    super.key,
  });

  final int index;
  final bool selected;

  /// 並びの知らせ。無い時（メニューチップ）は、[selected]が偽から真に変わった時に、自分で蹴られる。
  final ImpactBus? bus;

  /// 蹴りの大きさの倍率。ブロックは1.0。メニューチップは、隣のチップに重ならない大きさにする。
  final double kickScale;

  /// 選ばれている間に残る、右へのずれ。メニューチップは、帯から浮いて見えない為、0にする。
  final double restShift;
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
    _seenSerial = widget.bus?.serial ?? 0;
    widget.bus?.addListener(_onBus);
  }

  @override
  void didUpdateWidget(covariant ImpactTile old) {
    super.didUpdateWidget(old);
    if (!identical(old.bus, widget.bus)) {
      old.bus?.removeListener(_onBus);
      widget.bus?.addListener(_onBus);
      _seenSerial = widget.bus?.serial ?? 0;
    }
    if (widget.bus == null && widget.selected && !old.selected) {
      _start = kImpactSelectedKick * widget.kickScale;
      _kick.forward(from: 0);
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
    final bus = widget.bus!;
    if (bus.serial == _seenSerial) return;
    _seenSerial = bus.serial;
    final kick = impactKickFor(widget.index, bus.previous, bus.next);
    if (kick == Offset.zero) return;
    // 選ばれた項目は、残るずれ（rest）を足した位置から、蹴りの始点へ飛ぶ。
    _start = kick * widget.kickScale;
    _kick.forward(from: 0);
  }

  @override
  void dispose() {
    widget.bus?.removeListener(_onBus);
    _kick.dispose();
    _fill.dispose();
    super.dispose();
  }

  Offset get _offset {
    final rest = Offset(widget.selected ? widget.restShift : 0, 0);
    if (_kick.isCompleted) return rest;
    final seconds = _kick.value * kImpactKickDuration.inMilliseconds / 1000;
    return impactOffsetAt(seconds, _start, rest);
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
                    clipper: _FillClipper(
                      p,
                      filling: _filling,
                      edge: impactEdgeOf(context),
                    ),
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
  const _FillClipper(
    this.p, {
    required this.filling,
    this.edge = ImpactEdge.diagonal,
  });

  final double p;
  final bool filling;
  final ImpactEdge edge;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    if (!filling) {
      // 残る領域は、下から。上から下へ消えていく。
      return Path()..addRect(Rect.fromLTRB(0, h * (1 - p), w, h));
    }
    switch (edge) {
      case ImpactEdge.straight:
        return Path()..addRect(Rect.fromLTRB(0, 0, p * w, h));
      case ImpactEdge.soft:
        // 丸い先頭が、左から染み込む。先頭の丸の半径は、高さの半分。
        final r = h / 2;
        final front = p * (w + r);
        return Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(-r, 0, front, h),
            Radius.circular(r),
          ),
        );
      case ImpactEdge.rough:
        // 手描きの縁。位置から決まる揺れなので、動かしてもちらつかない。
        final front = p * (w + 6);
        final path = Path()..moveTo(0, 0);
        const steps = 12;
        for (var i = 0; i <= steps; i++) {
          final y = h * i / steps;
          path.lineTo(front + 3 * ChalkPaint.noise(y, 1.7), y);
        }
        return path
          ..lineTo(0, h)
          ..close();
      case ImpactEdge.diagonal:
        break;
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
      old.p != p || old.filling != filling || old.edge != edge;
}

/// 選ばれた時に、1回、揺れる部品（メニューチップ用、2026-12-12）。[selected]が偽から真に変わった時だけ
/// 揺れる。外れる時と、選択が変わらない再構築では動かない。戻る位置は元の位置。
class ImpactShake extends StatefulWidget {
  const ImpactShake({required this.selected, required this.child, super.key});

  final bool selected;
  final Widget child;

  @override
  State<ImpactShake> createState() => _ImpactShakeState();
}

class _ImpactShakeState extends State<ImpactShake>
    with SingleTickerProviderStateMixin {
  // 選択の動きの設定に従う動きなので、`preserve`を指定する（CLAUDE.md、アニメーションの扱いの表）。
  late final AnimationController _kick = AnimationController(
    vsync: this,
    duration: kImpactKickDuration,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void didUpdateWidget(covariant ImpactShake old) {
    super.didUpdateWidget(old);
    if (widget.selected && !old.selected) _kick.forward(from: 0);
  }

  @override
  void dispose() {
    _kick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _kick,
      child: widget.child,
      builder: (context, child) {
        if (_kick.isCompleted) return child!;
        final seconds = _kick.value * kImpactKickDuration.inMilliseconds / 1000;
        return Transform.translate(
          offset: impactOffsetAt(seconds, kImpactSelectedKick, Offset.zero),
          child: child,
        );
      },
    );
  }
}
