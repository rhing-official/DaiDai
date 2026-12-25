import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/animation_preference_provider.dart';
import '../providers/gekiga_background_color_provider.dart';
import '../providers/selection_motion_provider.dart';
import '../models/app_ui_style.dart';
import '../providers/app_ui_style_provider.dart';
import '../theme/flicker_palette.dart';
import 'ring_list_scope.dart';
import 'slide_chip_highlight.dart' show kSlideMotionCurve, kSlideMotionDuration;
import 'slide_select_list.dart' show SlidePositionScope;

/// 選択の動き「揺らぎ」（2026-12-12、`SelectionMotion.flicker`）。参考動画（ゲームのメニュー）を、
/// 30コマ毎秒で測った値から作った。他の選択の動きと違い、選択している間、止まらずに動き続ける。
///
/// 動画の選択中の項目は、水色とピンクの細い斜めの欠片が、縁に重なって明滅していた。ピンクは、
/// 約0.65秒の周期で、面積が±5%ほど息をするように増減し、水色は、帯の後ろ端で、約0.5〜0.8秒の
/// 不規則な周期で、0から最大まで脈打ち、2〜3コマ消えた。周期は、2つの正弦波の和に見えた。
/// 動きは滑らかで、階段状ではなかった。
///
/// 作り直し（2026-12-12、2回目）: 最初の版は縁の内側の帯、2回目は縁から外へ突き出す三角にしたが、
/// どちらも、選択中の箱の塗りと枠が残り、欠片が文字・アイコンより前に出ず、意味が薄かった。
/// 動画を、名前の行の区間で30コマで見直すと、選択中の項目の正体は、次の通りだった。
/// ・ピンクと水色の、斜めの端を持つ細長いラベルが2枚、少しずらして重なる。
/// ・2枚の重なりが、背景の色で、文字・記号は、その全面に載る。黒い塗りも枠も無い。
/// ・重ならない縁が、ピンクは上と左、水色は下と右にのぞく。のぞく太さが、約0.5〜0.7秒の周期で増減し、
///   水色は消える瞬間が有る。
/// この作りにした。ラベルは、部品の矩形を覆う2枚の四角形で、重なりは塗らず、下の背景を見せる（[FlickerPainter]）。
/// 揺らぎの間、選択中の部品は、選択前の見た目（塗り・枠なし、通常の文字色）で描き、ラベルは、その後ろに
/// 敷く。ラベルは、回転しながら移動する（[FlickerPainter.labelMotion]）。項目は静止する（2026-12-13、ユーザー指示）。
///
/// 動きの強化（2026-12-13、ユーザー指示）: 平行四辺形が固定で少し動くだけでは、参考動画より大人しい。
/// ラベルを、4頂点が別々の周期で大きく動く四角形にし、約2秒に1回、三角形になる。全体は、5秒で元に戻る
/// ループ（[FlickerPainter.loopSeconds]）。動画は不規則で、ループしていない。5秒に収める為、周期は、5秒の整数分の1の
/// 正弦波の和に限った（理想は、動画どおりの不規則な動き）。
///
/// 色の変化の廃止（2026-12-13、ユーザー指示「色が変化するアニメーションを削除して、色は固定とする」）:
/// 欠片の色は、基準から導いた固定の色で、時刻によって変えない（以前は、類似色へ色相±14°・明度±0.06で揺らしていた）。
/// 形の動き（頂点・三角形・揺れ）は、そのまま。
///
/// 作り直し（2026-12-13、3回目）: 動画を見直すと、欠片は、箱の外へほとんど出ず（尖りの先が数px）、
/// 箱の縁の内側から、文字の上へ入り込んで被っていた。2枚のラベルを、箱の内側へ引き込んだ形（ピンクは
/// 左上、水色は右下に寄る。[FlickerPainter.insetX]・[FlickerPainter.insetY]）にし、外へ出る量を
/// [FlickerPainter.maxReach]（6px）に抑えた。層は、一度、子の前に重ねたが、文字が欠片の色で隠れて読めなくなる為、
/// 同日に、子の後ろへ戻した（ユーザー指示「文字・記号に重なっても、視認できなくしたくない」）。欠片は、文字の
/// 領域へ入り込んで被って見えるが、文字は常に前に出る。文字が欠片の色の上で読めるよう、欠片の色は、文字の色との
/// 対比が4.5:1以上になるよう、明度を調整する（[FlickerPalette.fitTo]）。動画の、欠片が文字の前に被さる見え方は
/// 再現しない（読みやすさを優先）。
///
/// 回転しながらの移動（2026-12-13、ユーザー指示「ラベルが回転しながら移動するように」）: 2枚をまとめた微かな
/// 揺れ（±1.5px・±0.6°）をやめ、ラベルごとに、重心の周りの回転と平行移動を掛けた（[FlickerPainter.labelMotion]）。
/// 回転角は、はみ出しを6px以内に保つ（ユーザーの決定）為、部品の大きさから決める（[FlickerPainter.maxAngle]。
/// 小さなチップは約14°、幅の広い行は約3°）。周期は、5秒に3〜5周で、速さは変えない。
///
/// 理想と違う点（2026-12-12、`文書/日記.md`にも記載）:
/// ①動画では、選択中の文字そのものが、ピンクと白の斜めの境で塗り分けられ、境が動く。文字色は、
///   各部品の前景が決めている。文字だけを塗り分けるには、全ての文字部品を作り替える必要がある為、
///   やらなかった。
/// ②重なりは、部品の外接矩形で取る。円・平行四辺形の部品でも、形に沿った重なりにはしない。形ごとに
///   2枚のラベルの輪郭を作る必要が有り、部品ごとの差が大きい為。円のチップは、四角い下地の上に載る。
/// ③のぞく縁は、部品の外へ出るので、スクロールする一覧の端や、親が切り抜く箇所では、そこで切れる。
///
/// 色は、アクセント（劇画は背景色）から導く（[FlickerPalette]）。端末の「動きを減らす」には
/// 従わない。他の選択の動きと同じ扱い。アプリの「アニメーション」がオフの時だけ、止める。

/// 全ての欠片が共有する時計。購読者が0の間は止まり、33ms間隔（30fps）に抑える。
class FlickerClock extends ChangeNotifier {
  FlickerClock._();

  static final FlickerClock instance = FlickerClock._();

  /// 時計を進めず、`seconds`を固定する。永続の時計は、`pumpAndSettle`を待ち切れなくする為、
  /// ウィジェットテストの下では、既定で固定する。動きを測るテストは、falseにして`pump(Duration)`で進める。
  static bool debugFrozen = _underWidgetTest();

  static bool _underWidgetTest() {
    var test = false;
    assert(() {
      test = WidgetsBinding.instance.runtimeType.toString().contains('Test');
      return true;
    }());
    return test;
  }

  static const Duration _frame = Duration(milliseconds: 33);

  double seconds = 0;
  int _users = 0;
  Ticker? _ticker;
  Duration _last = Duration.zero;
  double _base = 0;

  void acquire() {
    _users++;
    if (_users == 1 && !debugFrozen) _start();
  }

  void release() {
    _users = math.max(0, _users - 1);
    if (_users == 0) _stop();
  }

  void _start() {
    _last = Duration.zero;
    _ticker = Ticker((elapsed) {
      if (elapsed - _last < _frame) return;
      _last = elapsed;
      seconds = _base + elapsed.inMicroseconds / 1e6;
      notifyListeners();
    })..start();
  }

  void _stop() {
    _ticker?.dispose();
    _ticker = null;
    // 次に動く時、位相が飛ばないよう、今の値から続ける。
    _base = seconds;
  }

  @visibleForTesting
  void debugSetSeconds(double value) {
    seconds = value;
    _base = value;
    notifyListeners();
  }
}

/// 揺らぎの基準色。劇画は背景色、他はアクセント。
Color flickerBaseColor(BuildContext context, WidgetRef ref) =>
    ref.watch(appUiStyleProvider) == AppUiStyle.gekiga
    ? ref.watch(gekigaBackgroundColorProvider)
    : Theme.of(context).colorScheme.primary;

/// 選択中の[child]の後ろに、ピンクと水色の2枚のラベルを敷き、ラベルだけを微かに揺らす。揺らぎでない時、
/// 選択中でない時は、何も足さない。ラベルの重なりは、何も描かず、背景が見える。[child]は、その上に載る。
/// 呼び出し側は、揺らぎの間、[child]を選択前の見た目で描く（[selectionFlickerProvider]）。
///
/// 木の形は、状態によらず同じ。選択が変わっても、[child]の状態を失わない。
class FlickerOverlay extends ConsumerStatefulWidget {
  const FlickerOverlay({
    super.key,
    required this.selected,
    required this.child,
    this.enabled = true,
    this.groupAware = false,
  });

  final bool selected;

  /// true なら、並びが1組のラベルを持っている時（[FlickerSlideScope]の下）は、自分では足さない。
  /// ラベルは、並びが、項目の間を滑らせて描く（2026-12-13、ユーザー指示）。
  final bool groupAware;

  /// false なら、揺らぎの時でも足さない（呼び出し側の事情で、描き分けたい時）。
  final bool enabled;

  final Widget child;

  /// 欠片の層を、部品の外へ広げる幅。欠片の最大の突き出しより大きくする。
  static const double overflow = 10;

  @override
  ConsumerState<FlickerOverlay> createState() => _FlickerOverlayState();
}

class _FlickerOverlayState extends ConsumerState<FlickerOverlay> {
  bool _holding = false;

  @override
  void dispose() {
    if (_holding) FlickerClock.instance.release();
    super.dispose();
  }

  void _sync(bool want) {
    if (want == _holding) return;
    _holding = want;
    if (want) {
      FlickerClock.instance.acquire();
    } else {
      FlickerClock.instance.release();
    }
  }

  @override
  Widget build(BuildContext context) {
    final motion = ref.watch(selectionMotionProvider);
    final frozen =
        ref.watch(animationPreferenceProvider) == AnimationPreference.off;
    final inGroup = widget.groupAware && FlickerSlideScope.maybeOf(context);
    final active =
        widget.enabled &&
        !inGroup &&
        widget.selected &&
        motion == SelectionMotion.flicker;
    // 画面の外・別タブ（`TickerMode`が無効）では、時計を止める。
    _sync(active && !frozen && TickerMode.valuesOf(context).enabled);
    // 基準色は、使う時だけ読む（揺らぎでない時は、劇画の背景色の設定が無い環境でも動かす）。
    final base = active ? flickerBaseColor(context, ref) : null;
    // 劇画は、2枚のラベルの重なりを黒で塗る。他は、塗らず、背景を見せる。
    final gekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    const o = FlickerOverlay.overflow;
    // 欠片は、子の後ろに敷く。文字・記号は、常に欠片の前に出て、読める（2026-12-13、ユーザー指示「文字・
    // 記号に重なっても、視認できなくしたくない」）。欠片は、箱の縁の内側から、文字の領域へ入り込むので、
    // 動画のように文字に被って見える。色は、文字の色との対比が基準以上になるよう、明度を調整する
    // （[FlickerPalette.fitTo]）。重なりは、劇画だけ黒で塗る（文字の後ろなので、文字は隠れない）。
    final foreground = Theme.of(context).colorScheme.onSurface;
    final stack = Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        if (active)
          Positioned(
            left: -o,
            right: -o,
            top: -o,
            bottom: -o,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: FlickerPainter(
                    clock: FlickerClock.instance,
                    palette: FlickerPalette.fromAccent(base!).fitTo(foreground),
                    inset: o,
                    frozen: frozen,
                    overlapColor: gekiga ? const Color(0xFF000000) : null,
                  ),
                ),
              ),
            ),
          ),
        widget.child,
      ],
    );
    // 揺れるのはラベルだけ（[FlickerPainter.paint]）。項目は静止する（2026-12-13、ユーザー指示）。
    return stack;
  }
}

/// 2枚のラベルを描く。式は、[pinkQuad]・[cyanQuad]・[labelMotion]などに出して、テストで測る。
///
/// 描く層は、部品の外へ[inset]だけ広い。部品の矩形は、層の中の、四辺から[inset]ずつ内側。
/// ラベルは、4つの頂点が、それぞれ別の周期で動く四角形（2026-12-13、ユーザー指示「平行四辺形が
/// 固定で少し動くだけで、お粗末。参考動画は、三角形になったり、大きく動いていた」）。ピンクは上と左へ、
/// 水色は下と右へ、大きく突き出し、約1.7〜2.5秒に1回、片側の頂点が反対側へ寄って三角形になる。
/// 重なりは塗らず（劇画は黒）、のぞく部分だけ塗る。
///
/// 全ての動きは、5秒（[loopSeconds]）の整数分の1の周期の正弦波だけで作り、5秒でぴったり元に戻る。
class FlickerPainter extends CustomPainter {
  FlickerPainter({
    required this.clock,
    required this.palette,
    this.inset = 0,
    this.frozen = false,
    this.overlapColor,
  }) : super(repaint: clock);

  final FlickerClock clock;
  final FlickerPalette palette;

  final double inset;
  final bool frozen;

  /// 2枚のラベルの重なりを塗る色。null なら塗らず、下の背景が見える。劇画は黒（2026-12-13）。
  final Color? overlapColor;

  /// 動きが元に戻るまでの秒数。
  static const double loopSeconds = 5;

  /// 止めている時の時刻。2色が両方のぞく位相にする。
  static const double frozenSeconds = 0.2;

  /// 欠片が箱の外へ出る量の上限（論理ピクセル、2026-12-13）。動画は、箱の外へほとんど出ず、尖りの先が
  /// 数px出るだけ。層の余白（[FlickerOverlay.overflow]）に収まる。
  static const double maxReach = 6;

  /// [loopSeconds]に[n]周する正弦波。`n`は整数で、5秒で元に戻る。
  static double _h(double t, int n, [double phase = 0]) =>
      math.sin(2 * math.pi * (n * t / loopSeconds + phase));

  /// 0〜1の脈。[n]周のうち、正の半分だけ山になり、2乗で尖らせる。
  static double _pulse(double t, int n, [double phase = 0]) {
    final v = math.max(0.0, _h(t, n, phase));
    return v * v;
  }

  /// 0〜1に収めた正弦波。[n]周。
  static double _s(double t, int n, [double phase = 0]) =>
      0.5 + 0.5 * _h(t, n, phase);

  /// 箱の外へ出る量の基準。低い部品では抑える。
  static double reach(double height) => math.min(height * 0.3, maxReach);

  /// 箱の内側へ入り込む、横の最大の幅。動画の水色の尖りは、ラベルの幅の約17%。動きを大きくする為（2026-12-13、ユーザー指示「大袈裟に」）、幅の28%・高さの100%まで入り込む。外へ出る量は変えない。
  static double insetX(Rect rect) =>
      math.max(10.0, math.min(rect.width * 0.28, rect.height * 1.0));

  /// 箱の内側へ入り込む、縦の最大の幅。
  static double insetY(Rect rect) => math.max(8.0, rect.height * 0.3);

  /// ピンクのラベルの4頂点（左上・右上・右下・左下）。箱の左上に寄り、右と下の辺を内側へ引き込む。
  /// 外へ出るのは、左と上の辺の、最大[reach]だけ。右下の頂点が、左下へ寄って、三角形になる瞬間が有る
  /// （2026-12-13、ユーザー指示「動画は、周囲にはみ出ず、文字に被っている」）。
  @visibleForTesting
  static List<Offset> pinkQuad(Rect rect, double t) {
    final o = reach(rect.height);
    final ix = insetX(rect);
    final iy = insetY(rect);
    final k = _pulse(t, 3) * 0.85;
    final brX = rect.right - ix * _s(t, 9, 0.3);
    final blX = rect.left - o * _s(t, 10, 0.9);
    return [
      Offset(rect.left - o * _s(t, 6), rect.top - o * _s(t, 7, 0.1)),
      Offset(rect.right - ix * _s(t, 13, 0.2), rect.top - o * _s(t, 11, 0.5)),
      Offset(brX + (blX - brX) * k, rect.bottom - iy * _s(t, 8, 0.7)),
      Offset(blX, rect.bottom - iy * _s(t, 12, 0.4)),
    ];
  }

  /// 水色のラベルの4頂点。箱の右下に寄り、左と上の辺を内側へ引き込む。外へ出るのは、右と下の辺の、
  /// 最大[reach]だけ。左上の頂点が、右上へ寄って、三角形になる瞬間が有る。
  @visibleForTesting
  static List<Offset> cyanQuad(Rect rect, double t) {
    final o = reach(rect.height);
    final ix = insetX(rect);
    final iy = insetY(rect);
    final k = _pulse(t, 4, 0.25) * 0.85;
    final tlX = rect.left + ix * _s(t, 11, 0.1);
    final trX = rect.right + o * _s(t, 12, 0.3);
    return [
      Offset(tlX + (trX - tlX) * k, rect.top + iy * _s(t, 8, 0.1)),
      Offset(trX, rect.top + iy * _s(t, 10, 0.5)),
      Offset(rect.right + o * _s(t, 7, 0.6), rect.bottom + o * _s(t, 6, 0.2)),
      Offset(rect.left + ix * _s(t, 9, 0.8), rect.bottom + o * _s(t, 13, 0.5)),
    ];
  }

  @visibleForTesting
  static Path quadPath(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  /// ラベルの回転の上限（ラジアン、2026-12-13）。回転で、ラベルの端が箱の外へ出る量を、[maxReach]（6px）に
  /// 収める為、部品の大きさから決める。小さなチップは最大約14°、幅260pxの行は約2.6°。
  @visibleForTesting
  static double maxAngle(Rect rect) {
    final half = math.max(rect.width, rect.height) / 2;
    if (half <= 0) return 0;
    return math.min(
      14 * math.pi / 180,
      math.asin(math.min(1.0, maxReach / half)),
    );
  }

  /// ラベル1枚の、回転しながらの移動（2026-12-13、ユーザー指示「ラベルが回転しながら移動するように」）。
  /// 移動量と回転角は、同じ波に比例する（右へ動く時は時計回りに傾く）。ピンクと水色は、逆向きに動く。
  /// 周期は、5秒に3〜5周（0.6〜1Hz）。速さは、既存の三角形の脈（3周・4周）と同じに抑えた
  /// （ユーザー指示「速くすると眼に悪い」）。移動量は[maxReach]、角度は[maxAngle]まで。
  @visibleForTesting
  static ({Offset offset, double angle}) labelMotion(
    Rect rect,
    double t, {
    required bool pink,
  }) {
    final sign = pink ? 1.0 : -1.0;
    final w = pink
        ? 0.65 * _h(t, 3, 0.1) + 0.35 * _h(t, 5, 0.6)
        : 0.65 * _h(t, 4, 0.45) + 0.35 * _h(t, 3, 0.8);
    final wy = pink
        ? 0.65 * _h(t, 3, 0.35) + 0.35 * _h(t, 5, 0.85)
        : 0.65 * _h(t, 4, 0.7) + 0.35 * _h(t, 3, 0.05);
    return (
      offset: Offset(sign * maxReach * w, sign * maxReach * 0.5 * wy),
      angle: sign * maxAngle(rect) * w,
    );
  }

  /// 4頂点の重心の周りに、[motion]の回転をし、[motion]の分だけ動かした`Path`。
  @visibleForTesting
  static Path movedQuad(
    List<Offset> points,
    ({Offset offset, double angle}) motion,
  ) {
    var cx = 0.0;
    var cy = 0.0;
    for (final p in points) {
      cx += p.dx;
      cy += p.dy;
    }
    cx /= points.length;
    cy /= points.length;
    final m = Matrix4.identity()
      ..translateByDouble(motion.offset.dx, motion.offset.dy, 0, 1)
      ..translateByDouble(cx, cy, 0, 1)
      ..rotateZ(motion.angle)
      ..translateByDouble(-cx, -cy, 0, 1);
    return quadPath(points).transform(m.storage);
  }

  /// 2枚のラベルの重なり。描かない範囲（背景が見える）。
  @visibleForTesting
  static Path overlap(Path pink, Path cyan) =>
      Path.combine(PathOperation.intersect, pink, cyan);

  /// ピンクだけの範囲。重なりを除く。
  @visibleForTesting
  static Path pinkOnly(Path pink, Path cyan) =>
      Path.combine(PathOperation.difference, pink, cyan);

  /// 水色だけの範囲。重なりを除く。
  @visibleForTesting
  static Path cyanOnly(Path pink, Path cyan) =>
      Path.combine(PathOperation.difference, cyan, pink);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = frozen ? frozenSeconds : clock.seconds;
    final rect = Rect.fromLTRB(
      inset,
      inset,
      size.width - inset,
      size.height - inset,
    );
    if (rect.isEmpty) return;

    // 2枚のラベルを、それぞれ、回転しながら動かす。項目は動かさない。止めている時は、動かさない。
    // 回転・移動を掛けた後も、箱から[maxReach]を超えて出ないよう、切り抜く。
    canvas.save();
    canvas.clipRect(rect.inflate(maxReach));
    const still = (offset: Offset.zero, angle: 0.0);
    final pink = movedQuad(
      pinkQuad(rect, t),
      frozen ? still : labelMotion(rect, t, pink: true),
    );
    final cyan = movedQuad(
      cyanQuad(rect, t),
      frozen ? still : labelMotion(rect, t, pink: false),
    );

    // 重なりは、何も描かない。下の背景（単色・粒子・画像）が、そのまま見える。重なりを背景色で
    // 塗ると、粒子・意匠・チョークで、スキャフォールドが透明な時に、重なりが塗られない（2026-12-12）。
    final fill = overlapColor;
    if (fill != null) {
      canvas.drawPath(overlap(pink, cyan), Paint()..color = fill);
    }
    canvas.drawPath(
      pinkOnly(pink, cyan),
      Paint()..color = palette.pink.toColor(),
    );
    canvas.drawPath(
      cyanOnly(pink, cyan),
      Paint()..color = palette.cyan.toColor(),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(FlickerPainter old) =>
      old.palette.pink != palette.pink ||
      old.palette.cyan != palette.cyan ||
      old.inset != inset ||
      old.frozen != frozen ||
      old.overlapColor != overlapColor;
}

/// 一覧の行・矩形の箱用。揺らぎの間は、[builder]へ、選択前の見た目（`false`）を渡す。塗りと枠は、
/// 後ろに敷く2色のラベルの重なりが、代わりに担う。
class FlickerRowOverlay extends ConsumerWidget {
  const FlickerRowOverlay({
    super.key,
    required this.selected,
    required this.builder,
  });

  final bool selected;
  final Widget Function(BuildContext context, bool visuallySelected) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flicker = ref.watch(selectionFlickerProvider);
    return FlickerOverlay(
      selected: selected,
      groupAware: true,
      // 行は、自分の面（塗り・枠・角丸）を持たない。選択中の面は、2枚のラベルの重なりを覆い、
      // 選択中でない行の面は、ラベルを背面に隠す為（2026-12-13、ユーザー指示）。劇画も同じ
      // （同日、ユーザー指示「他のスタイルと同様に部品を削除して」。以前は、劇画だけ、選択中でない
      // 行の面を残していた）。
      // 中身は、[FaceBlock]の内側の`context`で作る。外側の`context`で作ると、`appShape`などが
      // 元の面の形を返し、斜陽の枠が残る（2026-12-25、ユーザー指摘）。
      child: flicker
          ? FaceBlock(child: Builder(builder: (inner) => builder(inner, false)))
          : Builder(builder: (inner) => builder(inner, selected)),
    );
  }
}

/// 並びが、揺らぎのラベルを1組だけ持っている印。この下の[FlickerOverlay]（`groupAware`）は、自分では
/// ラベルを足さない。
class FlickerSlideScope extends InheritedWidget {
  const FlickerSlideScope({required super.child, super.key});

  static bool maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<FlickerSlideScope>() != null;

  @override
  bool updateShouldNotify(FlickerSlideScope old) => false;
}

/// 揺らぎの時、並び全体で、ピンクと水色のラベルを1組だけ持ち、選択が変わると、前の項目から新しい項目へ
/// 滑らせる（2026-12-13、ユーザー指示「ラベルがチップやブロックの間をスライドして動くように。今は、
/// 部品の上を瞬時に移動しているようにしか見えない」）。以前は、項目ごとにラベルを持ち、選択が変わると、
/// 前の項目のラベルが消えて、新しい項目に現れるだけだった。
///
/// 滑りの動き（[kSlideMotionDuration]・[kSlideMotionCurve]、スワイプへの追従）と同じ作り。ラベルは、
/// [child]の後ろに敷く。揺らぎでない時は、[child]だけを返す。
class FlickerSlideHost extends ConsumerWidget {
  const FlickerSlideHost({
    required this.itemCount,
    required this.keyOf,
    required this.selectedIndex,
    required this.child,
    this.enabled = true,
    this.animate = true,
    this.externalPosition,
    super.key,
  });

  final int itemCount;

  /// 項目`i`の位置を測る鍵。
  final GlobalKey Function(int i) keyOf;
  final int? selectedIndex;
  final bool enabled;

  /// false の間は、滑らせず、すぐ移す（並べ替えで選択中の項目の位置が変わっただけの時）。
  final bool animate;
  final ValueListenable<double?>? externalPosition;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!enabled || !ref.watch(selectionFlickerProvider)) return child;
    return FlickerSlideScope(
      child: Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: _FlickerSlideLayer(
                itemCount: itemCount,
                keyOf: keyOf,
                selectedIndex: selectedIndex,
                animate: animate,
                externalPosition: externalPosition,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _FlickerSlideLayer extends ConsumerStatefulWidget {
  const _FlickerSlideLayer({
    required this.itemCount,
    required this.keyOf,
    required this.selectedIndex,
    required this.animate,
    this.externalPosition,
  });

  final int itemCount;
  final GlobalKey Function(int i) keyOf;
  final int? selectedIndex;
  final bool animate;
  final ValueListenable<double?>? externalPosition;

  @override
  ConsumerState<_FlickerSlideLayer> createState() => _FlickerSlideLayerState();
}

class _FlickerSlideLayerState extends ConsumerState<_FlickerSlideLayer>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<List<Rect?>> _rects = ValueNotifier(const []);

  /// 今のラベルの位置（並びの中の小数の番号。2.5なら、2番目と3番目の中間）。
  final ValueNotifier<double?> _pos = ValueNotifier(null);
  late final AnimationController _controller = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );
  ValueListenable<double?>? _external;
  double _from = 0;
  double _to = 0;
  int? _selected;
  bool _holding = false;

  @override
  void initState() {
    super.initState();
    _selected = widget.selectedIndex;
    if (_selected != null) _pos.value = _selected!.toDouble();
    _controller.addListener(_onTick);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = widget.externalPosition ?? SlidePositionScope.maybeOf(context);
    if (next != _external) {
      _external?.removeListener(_onExternal);
      _external = next;
      _external?.addListener(_onExternal);
    }
  }

  @override
  void didUpdateWidget(covariant _FlickerSlideLayer old) {
    super.didUpdateWidget(old);
    if (widget.selectedIndex != _selected) {
      _selected = widget.selectedIndex;
      if (widget.animate) {
        _slideToSelected();
      } else {
        _controller.stop();
        _pos.value = _selected?.toDouble();
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void dispose() {
    _external?.removeListener(_onExternal);
    if (_holding) FlickerClock.instance.release();
    _controller.dispose();
    _rects.dispose();
    _pos.dispose();
    super.dispose();
  }

  void _onTick() {
    _pos.value =
        _from + (_to - _from) * kSlideMotionCurve.transform(_controller.value);
  }

  /// 指でなぞっている間は、自前の動きを止めて、渡された位置に従う。離したら、選択中の項目へ滑らせる。
  void _onExternal() {
    final v = _external?.value;
    if (v == null) {
      _slideToSelected();
      return;
    }
    _controller.stop();
    _pos.value = v;
  }

  void _slideToSelected() {
    final target = _selected?.toDouble();
    final current = _pos.value;
    if (target == null || current == null || current == target) {
      _controller.stop();
      _pos.value = target;
      return;
    }
    _from = current;
    _to = target;
    _controller.duration = kSlideMotionDuration;
    _controller.forward(from: 0);
  }

  void _measure() {
    if (!mounted) return;
    final self = context.findRenderObject();
    if (self is! RenderBox || !self.attached) return;
    final rects = <Rect?>[
      for (var i = 0; i < widget.itemCount; i++)
        switch (widget.keyOf(i).currentContext?.findRenderObject()) {
          final RenderBox box when box.attached && box.hasSize =>
            self.globalToLocal(box.localToGlobal(Offset.zero)) & box.size,
          _ => null,
        },
    ];
    final old = _rects.value;
    var changed = rects.length != old.length;
    for (var i = 0; !changed && i < rects.length; i++) {
      if (rects[i] != old[i]) changed = true;
    }
    if (changed) _rects.value = rects;
  }

  void _sync(bool want) {
    if (want == _holding) return;
    _holding = want;
    if (want) {
      FlickerClock.instance.acquire();
    } else {
      FlickerClock.instance.release();
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final frozen =
        ref.watch(animationPreferenceProvider) == AnimationPreference.off;
    _sync(_selected != null && !frozen && TickerMode.valuesOf(context).enabled);
    final foreground = Theme.of(context).colorScheme.onSurface;
    final base = flickerBaseColor(context, ref);
    final gekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    return CustomPaint(
      painter: _FlickerSlidePainter(
        rects: _rects,
        position: _pos,
        clock: FlickerClock.instance,
        palette: FlickerPalette.fromAccent(base).fitTo(foreground),
        frozen: frozen,
        overlapColor: gekiga ? const Color(0xFF000000) : null,
      ),
    );
  }
}

class _FlickerSlidePainter extends CustomPainter {
  _FlickerSlidePainter({
    required this.rects,
    required this.position,
    required this.clock,
    required this.palette,
    required this.frozen,
    required this.overlapColor,
  }) : super(repaint: Listenable.merge([rects, position, clock]));

  final ValueNotifier<List<Rect?>> rects;
  final ValueNotifier<double?> position;
  final FlickerClock clock;
  final FlickerPalette palette;
  final bool frozen;
  final Color? overlapColor;

  /// 位置（小数の番号）に対応する矩形。隣り合う2つの項目の矩形の間を補間する。
  static Rect? rectAt(List<Rect?> list, double p) {
    if (list.isEmpty) return null;
    final lo = p.floor().clamp(0, list.length - 1);
    final hi = p.ceil().clamp(0, list.length - 1);
    final a = list[lo];
    final b = list[hi];
    if (a == null || b == null) return a ?? b;
    return Rect.lerp(a, b, p - p.floor());
  }

  @override
  void paint(Canvas canvas, Size size) {
    final p = position.value;
    if (p == null) return;
    final r = rectAt(rects.value, p);
    if (r == null || r.isEmpty) return;
    const o = FlickerOverlay.overflow;
    canvas.save();
    canvas.translate(r.left - o, r.top - o);
    FlickerPainter(
      clock: clock,
      palette: palette,
      inset: o,
      frozen: frozen,
      overlapColor: overlapColor,
    ).paint(canvas, Size(r.width + 2 * o, r.height + 2 * o));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FlickerSlidePainter old) =>
      old.palette != palette ||
      old.frozen != frozen ||
      old.overlapColor != overlapColor ||
      old.rects != rects ||
      old.position != position;
}

/// 揺らぎの間だけ、[child]の面（塗り・枠・角丸・影）を取り除く（2026-12-13、ユーザー指示「揺らぎが
/// 実装されている範囲は、全てボックスを削除して」）。選択の動きを受けない、並びの中の独立した箱
/// （寄合タブバーの「＋」セルなど）を、行・チップと同じく、面の無い見た目にする。[FaceBlock]と同じ作り。
/// 揺らぎでない時は、[child]だけを返す。
class FlickerFaceBlock extends ConsumerWidget {
  const FlickerFaceBlock({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(selectionFlickerProvider) ? FaceBlock(child: child) : child;
}
