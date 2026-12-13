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
/// 敷く。ラベルだけが、不規則に微かに揺れる（[FlickerPainter.shake]）。項目は静止する（2026-12-13、ユーザー指示）。
///
/// 動きの強化（2026-12-13、ユーザー指示）: 平行四辺形が固定で少し動くだけでは、参考動画より大人しい。
/// ラベルを、4頂点が別々の周期で大きく動く四角形にし、約2秒に1回、三角形になる。全体は、5秒で元に戻る
/// ループ（[FlickerPainter.loopSeconds]）。動画は不規則で、ループしていない。5秒に収める為、周期は、5秒の整数分の1の
/// 正弦波の和に限った（理想は、動画どおりの不規則な動き）。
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
/// 選択中でない時は、何も足さない（何も足さない）。ラベルの重なりは、何も描かず、背景が見える。[child]は、その上に載る。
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
    // 劇画は、2枚のラベルの重なりを黒で塗る。他は、塗らず、背景を見せる。
    final gekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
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

/// 2枚のラベルを描く。式は、[pinkQuad]・[cyanQuad]・[shake]などに出して、テストで測る。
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

  /// 頂点の突き出しの上限（論理ピクセル）。最大の係数1.5を掛けても、層の余白（[FlickerOverlay.overflow]）に収まる。
  static const double maxReach = 24;

  /// [loopSeconds]に[n]周する正弦波。`n`は整数で、5秒で元に戻る。
  static double _h(double t, int n, [double phase = 0]) =>
      math.sin(2 * math.pi * (n * t / loopSeconds + phase));

  /// 0〜1の脈。[n]周のうち、正の半分だけ山になり、2乗で尖らせる。
  static double _pulse(double t, int n, [double phase = 0]) {
    final v = math.max(0.0, _h(t, n, phase));
    return v * v;
  }

  static double pinkPhase(double t) => _h(t, 8);
  static double cyanPhase(double t) => _h(t, 7, 0.07);

  /// ラベルの突き出しの基準。低い部品では抑える。
  static double reach(double height) => math.min(height * 0.6, maxReach);

  /// ピンクのラベルの4頂点（左上・右上・右下・左下）。上と左へ大きく突き出し、右下の頂点が、
  /// 左下へ寄って、三角形になる瞬間が有る。
  @visibleForTesting
  static List<Offset> pinkQuad(Rect rect, double t) {
    final u = reach(rect.height);
    final k = _pulse(t, 3) * 0.9;
    final brX = rect.right + u * 0.2 * _h(t, 13, 0.2);
    final blX = rect.left - u * (1.1 + 0.4 * _h(t, 10, 0.9));
    return [
      Offset(
        rect.left - u * (1.0 + 0.5 * _h(t, 6)),
        rect.top - u * (0.9 + 0.5 * _h(t, 7, 0.1)),
      ),
      Offset(
        rect.right + u * (0.35 + 0.85 * _h(t, 9, 0.3)),
        rect.top - u * (0.7 + 0.7 * _h(t, 11, 0.5)),
      ),
      Offset(brX + (blX - brX) * k, rect.bottom + u * 0.2 * _h(t, 8, 0.7)),
      Offset(blX, rect.bottom + u * 0.15 * _h(t, 12, 0.4)),
    ];
  }

  /// 水色のラベルの4頂点。下と右へ大きく突き出し、左上の頂点が、右上へ寄って、三角形になる瞬間が有る。
  @visibleForTesting
  static List<Offset> cyanQuad(Rect rect, double t) {
    final u = reach(rect.height);
    final k = _pulse(t, 4, 0.25) * 0.9;
    final tlX = rect.left - u * 0.2 * _h(t, 13, 0.6);
    final trX = rect.right + u * (1.1 + 0.4 * _h(t, 12, 0.3));
    return [
      Offset(tlX + (trX - tlX) * k, rect.top + u * 0.2 * _h(t, 8, 0.1)),
      Offset(trX, rect.top - u * 0.15 * _h(t, 10, 0.5)),
      Offset(
        rect.right + u * (1.0 + 0.5 * _h(t, 7, 0.6)),
        rect.bottom + u * (0.9 + 0.5 * _h(t, 6, 0.2)),
      ),
      Offset(
        rect.left - u * (0.35 + 0.85 * _h(t, 11, 0.1)),
        rect.bottom + u * (0.7 + 0.7 * _h(t, 9, 0.8)),
      ),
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

  /// ラベルだけの揺れの平行移動（論理ピクセル）。±1.5px。
  static Offset shake(double t) => Offset(
    1.5 * (0.6 * _h(t, 13) + 0.4 * _h(t, 22, 0.2)),
    1.0 * (0.6 * _h(t, 17, 0.3) + 0.4 * _h(t, 26)),
  );

  /// ラベルの揺れの回転（ラジアン）。±0.6°。
  static double shakeAngle(double t) =>
      0.6 * math.pi / 180 * (0.6 * _h(t, 12, 0.5) + 0.4 * _h(t, 19));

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

    // ラベルだけを、微かに揺らす。項目は動かさない。止めている時は、揺らさない。
    canvas.save();
    if (!frozen) {
      final o = shake(t);
      canvas.translate(rect.center.dx + o.dx, rect.center.dy + o.dy);
      canvas.rotate(shakeAngle(t));
      canvas.translate(-rect.center.dx, -rect.center.dy);
    }
    final pink = quadPath(pinkQuad(rect, t));
    final cyan = quadPath(cyanQuad(rect, t));

    // 重なりは、何も描かない。下の背景（単色・粒子・画像）が、そのまま見える。重なりを背景色で
    // 塗ると、粒子・意匠・チョークで、スキャフォールドが透明な時に、重なりが塗られない（2026-12-12）。
    final fill = overlapColor;
    if (fill != null) {
      canvas.drawPath(overlap(pink, cyan), Paint()..color = fill);
    }
    canvas.drawPath(
      pinkOnly(pink, cyan),
      Paint()..color = FlickerPalette.swing(palette.pink, pinkPhase(t)),
    );
    canvas.drawPath(
      cyanOnly(pink, cyan),
      Paint()..color = FlickerPalette.swing(palette.cyan, cyanPhase(t)),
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
      child: Builder(
        builder: (inner) {
          final body = builder(inner, selected && !flicker);
          // 行は、自分の面（塗り・枠・角丸）を持たない。選択中の面は、2枚のラベルの重なりを覆い、
          // 選択中でない行の面は、ラベルを背面に隠す為（2026-12-13、ユーザー指示）。劇画だけは例外で、
          // 選択中でない行は、面を残す。
          final faceless =
              flicker &&
              (selected || ref.watch(appUiStyleProvider) != AppUiStyle.gekiga);
          return faceless ? FaceBlock(child: body) : body;
        },
      ),
    );
  }
}
