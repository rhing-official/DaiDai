import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/animation_preference_provider.dart';
import '../providers/gekiga_background_color_provider.dart';
import '../providers/selection_motion_provider.dart';
import '../models/app_ui_style.dart';
import '../providers/app_ui_style_provider.dart';
import '../theme/flicker_palette.dart';
import 'ring_list_scope.dart';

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
/// 敷く。選択中の箱は、中身ごと、不規則に微かに揺れる（[FlickerPainter.shake]）。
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

/// 選択中の[child]の後ろに、ピンクと水色の2枚のラベルを敷き、箱ごと微かに揺らす。揺らぎでない時、
/// 選択中でない時は、何も足さない（揺れは恒等の変形）。ラベルの重なりは、何も描かず、背景が見える。[child]は、その上に載る。
/// 呼び出し側は、揺らぎの間、[child]を選択前の見た目で描く（[selectionFlickerProvider]）。
///
/// 木の形は、状態によらず同じ。選択が変わっても、[child]の状態を失わない。
class FlickerOverlay extends ConsumerStatefulWidget {
  const FlickerOverlay({
    super.key,
    required this.selected,
    required this.child,
    this.enabled = true,
  });

  final bool selected;

  /// false なら、揺らぎの時でも足さない（呼び出し側の事情で、描き分けたい時）。
  final bool enabled;

  final Widget child;

  /// 欠片の層を、部品の外へ広げる幅。欠片の最大の突き出しより大きくする。
  static const double overflow = 40;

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
    final active =
        widget.enabled && widget.selected && motion == SelectionMotion.flicker;
    // 画面の外・別タブ（`TickerMode`が無効）では、時計を止める。
    _sync(active && !frozen && TickerMode.valuesOf(context).enabled);
    // 基準色は、使う時だけ読む（揺らぎでない時は、劇画の背景色の設定が無い環境でも動かす）。
    final base = active ? flickerBaseColor(context, ref) : null;
    const o = FlickerOverlay.overflow;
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
                    palette: FlickerPalette.fromAccent(base!),
                    inset: o,
                    frozen: frozen,
                  ),
                ),
              ),
            ),
          ),
        widget.child,
      ],
    );
    // 木の形を変えない為、揺れの層は常に置く。動かない時は、時計を購読せず、恒等の変形になる。
    return _Shake(
      listenable: active && !frozen ? FlickerClock.instance : null,
      child: stack,
    );
  }
}

/// 時計に合わせて、子を微かに揺らす。[listenable]が無い間は、揺らさない。
class _Shake extends StatelessWidget {
  const _Shake({required this.listenable, required this.child});

  final Listenable? listenable;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = listenable;
    return ListenableBuilder(
      listenable: l ?? const _NeverChanges(),
      child: child,
      builder: (context, child) {
        final t = FlickerClock.instance.seconds;
        final offset = l == null ? Offset.zero : FlickerPainter.shake(t);
        final angle = l == null ? 0.0 : FlickerPainter.shakeAngle(t);
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..translateByDouble(offset.dx, offset.dy, 0, 1)
            ..rotateZ(angle),
          child: child,
        );
      },
    );
  }
}

class _NeverChanges implements Listenable {
  const _NeverChanges();
  @override
  void addListener(VoidCallback listener) {}
  @override
  void removeListener(VoidCallback listener) {}
}

/// 2枚のラベルを描く。式は、[pinkWidth]・[cyanWidth]・[shake]などに出して、テストで測る。
///
/// 描く層は、部品の外へ[inset]だけ広い。部品の矩形は、層の中の、四辺から[inset]ずつ内側。
/// ピンクは矩形を上と左へ、水色は下と右へ広げた四角形で、どちらも矩形を覆う。重なりは、矩形を含み、
/// 塗らない（下の背景が見える）。のぞくのは、ピンクが上と左、水色が下と右。
class FlickerPainter extends CustomPainter {
  FlickerPainter({
    required this.clock,
    required this.palette,
    this.inset = 0,
    this.frozen = false,
  }) : super(repaint: clock);

  final FlickerClock clock;
  final FlickerPalette palette;

  final double inset;
  final bool frozen;

  /// 止めている時の時刻。2色が両方のぞく位相にする。
  static const double frozenSeconds = 0.2;

  /// のぞく太さの上限の基準（論理ピクセル）。
  static const double pinkBase = 14;
  static const double cyanBase = 12;

  /// 水色は、ピンクより、この秒数だけ遅れて脈打つ。
  static const double cyanShift = 0.31;

  static double _sin(double t, double period, [double shift = 0]) =>
      math.sin(2 * math.pi * t / period + shift);

  /// ピンクののぞく太さ。約0.65秒の周期で±30%、約0.55秒の周期で±10%、息をするように増減する。常に見える。
  /// [extent]は、部品の高さ。低い部品では、太さを抑える。
  static double pinkWidth(double t, double extent) {
    final base = math.min(extent * 0.35, pinkBase);
    return base * (1 + 0.3 * _sin(t, 0.65) + 0.1 * _sin(t, 0.55, 1.0));
  }

  /// 水色ののぞく太さ。2つの周期（0.5秒・0.8秒）の和が正の間だけ、脈打つ。負の間は消える。
  static double cyanWidth(double t, double extent) {
    final base = math.min(extent * 0.35, cyanBase);
    final pulse = (_sin(t, 0.5) + _sin(t, 0.8, 2.0)) / 2;
    return base * math.max(0.0, 0.5 + 0.65 * pulse) * 1.3;
  }

  static double pinkPhase(double t) => _sin(t, 0.65);
  static double cyanPhase(double t) => _sin(t, 0.7, 0.5);

  /// 選択中の箱の揺れの平行移動（論理ピクセル）。±1.5px。周期の違う2つの正弦波の和で、不規則に見せる。
  static Offset shake(double t) => Offset(
    1.5 * (0.6 * _sin(t, 0.37) + 0.4 * _sin(t, 0.23, 1.0)),
    1.0 * (0.6 * _sin(t, 0.29, 2.0) + 0.4 * _sin(t, 0.19)),
  );

  /// 選択中の箱の揺れの回転（ラジアン）。±0.6°。
  static double shakeAngle(double t) =>
      0.6 * math.pi / 180 * (0.6 * _sin(t, 0.41, 0.5) + 0.4 * _sin(t, 0.27));

  /// ピンクのラベル。[rect]を、上へ[up]、左へ[left]広げた四角形。左端は、斜め。
  @visibleForTesting
  static Path pinkLabel(Rect rect, double up, double left, double lean) =>
      Path()
        ..moveTo(rect.left - left, rect.top - up)
        ..lineTo(rect.right + lean, rect.top - up)
        ..lineTo(rect.right, rect.bottom)
        ..lineTo(rect.left - left - lean, rect.bottom)
        ..close();

  /// 水色のラベル。[rect]を、下へ[down]、右へ[right]広げた四角形。右端は、斜め。
  @visibleForTesting
  static Path cyanLabel(Rect rect, double down, double right, double lean) =>
      Path()
        ..moveTo(rect.left, rect.top)
        ..lineTo(rect.right + right + lean, rect.top)
        ..lineTo(rect.right + right, rect.bottom + down)
        ..lineTo(rect.left - lean, rect.bottom + down)
        ..close();

  /// 2枚のラベルの重なり。[rect]を覆う。描かない範囲（背景が見える）。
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
    // 傾き。高さに対して横へ0.4倍。上限を付け、背の高い項目でも、細く斜めに見せる。
    final lean = math.min(rect.height * 0.4, 8.0);

    final pw = pinkWidth(t, rect.height);
    final cw = cyanWidth(t + cyanShift, rect.height);
    // 上と左、下と右で、太さを少しずらし、のぞきが一様にならないようにする。
    final pink = pinkLabel(rect, pw * 0.5, pw * 0.7, lean);
    final cyan = cyanLabel(rect, cw * 0.5, cw * 0.7, lean);

    // 重なりは、何も描かない。下の背景（単色・粒子・画像）が、そのまま見える。重なりを背景色で
    // 塗ると、粒子・意匠・チョークで、スキャフォールドが透明な時に、重なりが塗られない（2026-12-12）。
    canvas.drawPath(
      pinkOnly(pink, cyan),
      Paint()..color = FlickerPalette.swing(palette.pink, pinkPhase(t)),
    );
    canvas.drawPath(
      cyanOnly(pink, cyan),
      Paint()
        ..color = FlickerPalette.swing(palette.cyan, cyanPhase(t + cyanShift)),
    );
  }

  @override
  bool shouldRepaint(FlickerPainter old) =>
      old.palette.pink != palette.pink ||
      old.palette.cyan != palette.cyan ||
      old.inset != inset ||
      old.frozen != frozen;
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
      child: Builder(
        builder: (inner) {
          final body = builder(inner, selected && !flicker);
          // 選択中の行は、自分の面（塗り・枠・角丸）を持たない。面が、2枚のラベルの重なりを覆うため。
          return selected && flicker ? FaceBlock(child: body) : body;
        },
      ),
    );
  }
}
