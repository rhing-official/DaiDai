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

/// 親が面を描く箱の一覧（劇画の`GekigaJointedTileList`）へ、項目ごとの蹴りの位置と、満ちる進み具合を
/// 知らせる入れ物（2026-12-13）。親は、同じ値で、面を、項目の文字と同じ位置・同じ切り抜きで描く。
/// `TileDrawProgress`（描き）と同じ作り。項目が無くなった時は、通知せずに消す。
class TileImpactState extends ChangeNotifier {
  final Map<int, ({Offset offset, double fill, bool filling})> _values = {};

  ({Offset offset, double fill, bool filling})? of(int index) => _values[index];

  /// 蹴りの最中か、選択色が満ちている途中の項目が有るか。親は、この間だけ、描く範囲を広げる。
  bool get active => _values.values.any(
    (v) => v.offset.distanceSquared > 0.25 || (v.fill > 0 && v.fill < 1),
  );

  void set(int? index, Offset offset, double fill, bool filling) {
    if (index == null) return;
    final next = (offset: offset, fill: fill, filling: filling);
    if (_values[index] == next) return;
    _values[index] = next;
    notifyListeners();
  }

  void remove(int? index) {
    if (index != null) _values.remove(index);
  }
}

/// 箱の一覧の子（1つの箱）が、蹴りと満ちる進み具合を知らせる先と、並びの中の番号。
class ImpactReportScope extends InheritedWidget {
  const ImpactReportScope({
    required this.state,
    required this.index,
    required super.child,
    super.key,
  });

  /// 中の動きを、外側の箱へ知らせない。箱の中に置いた別の並び（メニューチップ）用。
  const ImpactReportScope.none({required super.child, super.key})
    : state = null,
      index = null;

  final TileImpactState? state;
  final int? index;

  static ImpactReportScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ImpactReportScope>();

  @override
  bool updateShouldNotify(ImpactReportScope old) =>
      !identical(state, old.state) || index != old.index;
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
  )..addListener(_report);
  late final AnimationController _fill = AnimationController(
    vsync: this,
    value: widget.selected ? 1 : 0,
    animationBehavior: AnimationBehavior.preserve,
  )..addListener(_report);
  Offset _start = Offset.zero;
  int _seenSerial = 0;
  bool _filling = true;

  @override
  void initState() {
    super.initState();
    _seenSerial = widget.bus?.serial ?? 0;
    widget.bus?.addListener(_onBus);
  }

  // 親が面を描く箱の一覧の中では、蹴りの位置と満ちる進み具合を、親へ知らせる（箱自体も動かす為）。
  TileImpactState? _reportTo;
  int? _reportIndex;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = ImpactReportScope.maybeOf(context);
    final to = scope?.state;
    final index = scope?.index;
    if (!identical(to, _reportTo) || index != _reportIndex) {
      _reportTo?.remove(_reportIndex);
      _reportTo = to;
      _reportIndex = index;
    }
    _report();
  }

  void _report() =>
      _reportTo?.set(_reportIndex, _offset, _fill.value, _filling);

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
    _report();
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
    _reportTo?.remove(_reportIndex);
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
        // 木の形は、どの段階でも変えない（2026-12-23）。チップは押した時点で選択が替わるので、ここで
        // 形を変えると、押している最中の`GestureDetector`が作り直され、タップの認識器が消えて、帯の
        // 横ドラッグが指を動かさずに勝ち、画面遷移が打ち消される。下地は常に同じ位置に置き、満ちる
        // 途中だけ、上に1枚を足す。
        return Transform.translate(
          offset: _offset,
          child: Stack(
            fit: StackFit.passthrough,
            clipBehavior: Clip.none,
            children: [
              widget.builder(context, p >= 1),
              if (p > 0 && p < 1)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ClipPath(
                      clipper: ImpactFillClipper(
                        p,
                        filling: _filling,
                        edge: impactEdgeOf(context),
                      ),
                      child: widget.builder(context, true),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// 選択色の面の切り取り（トグルのトラックも使う、2026-12-13）。満ちる時は、斜めの縁が左から右へ走り、外れる時は、上から下へ消える。
class ImpactFillClipper extends CustomClipper<Path> {
  const ImpactFillClipper(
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
  bool shouldReclip(covariant ImpactFillClipper old) =>
      old.p != p || old.filling != filling || old.edge != edge;
}

/// 選ばれた時に、1回、揺れる部品（メニューチップ用、2026-12-12）。[selected]が偽から真に変わった時だけ
/// 揺れる。外れる時と、選択が変わらない再構築では動かない。戻る位置は元の位置。
class ImpactShake extends StatefulWidget {
  const ImpactShake({
    required this.selected,
    required this.child,
    this.kickScale = 1.0,
    super.key,
  });

  final bool selected;
  final Widget child;

  /// 蹴りの大きさの倍率（トグルのような小さな部品は、1より小さくする）。
  final double kickScale;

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
          offset: impactOffsetAt(
            seconds,
            kImpactSelectedKick * widget.kickScale,
            Offset.zero,
          ),
          child: child,
        );
      },
    );
  }
}
