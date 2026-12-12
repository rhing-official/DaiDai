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
import '../theme/slant/slant_theme.dart';

/// 選択の動き「揺らぎ」（2026-12-12、`SelectionMotion.flicker`）。参考動画（ゲームのメニュー）を、
/// 30コマ毎秒で測った値から作った。他の選択の動きと違い、選択している間、止まらずに動き続ける。
///
/// 動画の選択中の項目は、水色とピンクの細い斜めの欠片が、縁に重なって明滅していた。ピンクは、
/// 約0.65秒の周期で、面積が±5%ほど息をするように増減し、水色は、帯の後ろ端で、約0.5〜0.8秒の
/// 不規則な周期で、0から最大まで脈打ち、2〜3コマ消えた。周期は、2つの正弦波の和に見えた。
/// 動きは滑らかで、階段状ではなかった。
///
/// 理想と違う点（2026-12-12、`文書/日記.md`にも記載）:
/// ①動画では、選択中の文字そのものが、ピンクと白の斜めの境で塗り分けられ、境が動く。文字色は、
///   各部品の前景が決めている。文字だけを塗り分けるには、全ての文字部品を作り替える必要がある為、
///   やらなかった。代わりに、部品の縁に、欠片を重ねるだけで表す。
/// ②欠片は部品の上に重ねる。中身（アイコン・文字）を隠さない為、欠片は縁の細い帯に限った。
///   動画の、面全体が揺れる広いピンクは、出していない。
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

/// 選択中の[child]の縁に、揺らぎの欠片を重ねる。揺らぎでない時、選択中でない時は、何も重ねない。
///
/// 木の形は、状態によらず同じ（[Stack]の1番目が[child]）。選択が変わっても、[child]の状態を失わない。
class FlickerOverlay extends ConsumerStatefulWidget {
  const FlickerOverlay({
    super.key,
    required this.selected,
    required this.shape,
    required this.child,
    this.enabled = true,
  });

  final bool selected;

  /// 欠片を切り抜く部品の形。
  final ShapeBorder shape;

  /// false なら、揺らぎの時でも重ねない（呼び出し側の事情で、描き分けたい時）。
  final bool enabled;

  final Widget child;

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
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        widget.child,
        if (active)
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: FlickerPainter(
                    clock: FlickerClock.instance,
                    palette: FlickerPalette.fromAccent(base!),
                    shape: widget.shape,
                    frozen: frozen,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 欠片を描く。位相の式は、[pinkWidth]・[cyanWidth]・[pinkPhase]・[cyanPhase]に出して、テストで測る。
class FlickerPainter extends CustomPainter {
  FlickerPainter({
    required this.clock,
    required this.palette,
    required this.shape,
    this.frozen = false,
  }) : super(repaint: clock);

  final FlickerClock clock;
  final FlickerPalette palette;
  final ShapeBorder shape;
  final bool frozen;

  /// 止めている時の時刻。欠片が両方見える位相にする。
  static const double frozenSeconds = 0.2;

  /// ピンクの欠片の、幅の上限の基準（論理ピクセル）。中身を隠さない為、細い帯に限る。
  static const double pinkBase = 16;
  static const double cyanBase = 11;

  static double _sin(double t, double period, [double shift = 0]) =>
      math.sin(2 * math.pi * t / period + shift);

  /// ピンクの幅。約0.65秒の周期で±30%、約0.55秒の周期で±10%、息をするように増減する。
  static double pinkWidth(double t, double w) {
    final base = math.min(w * 0.2, pinkBase);
    return base * (1 + 0.3 * _sin(t, 0.65) + 0.1 * _sin(t, 0.55, 1.0));
  }

  /// 水色の幅。2つの周期（0.5秒・0.8秒）の和が正の間だけ、脈打つ。負の間は消える。
  static double cyanWidth(double t, double w) {
    final base = math.min(w * 0.2, cyanBase);
    final pulse = (_sin(t, 0.5) + _sin(t, 0.8, 2.0)) / 2;
    return base * math.max(0.0, pulse) * 1.4;
  }

  static double pinkPhase(double t) => _sin(t, 0.65);
  static double cyanPhase(double t) => _sin(t, 0.7, 0.5);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = frozen ? frozenSeconds : clock.seconds;
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipPath(shape.getOuterPath(rect));
    // 欠片の傾き。高さに対して横へ0.6倍。上限を付け、背の高い項目でも、細く斜めに見せる。
    final lean = math.min(size.height * 0.6, 14.0);

    final pw = pinkWidth(t, size.width);
    if (pw > 0.5) {
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(pw + lean, 0)
        ..lineTo(pw, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = FlickerPalette.swing(palette.pink, pinkPhase(t)),
      );
    }
    final cw = cyanWidth(t, size.width);
    if (cw > 0.5) {
      final w = size.width;
      final path = Path()
        ..moveTo(w - cw + lean, 0)
        ..lineTo(w, 0)
        ..lineTo(w, size.height)
        ..lineTo(w - cw, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = FlickerPalette.swing(palette.cyan, cyanPhase(t)),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(FlickerPainter old) =>
      old.palette.pink != palette.pink ||
      old.palette.cyan != palette.cyan ||
      old.shape != shape ||
      old.frozen != frozen;
}

/// 一覧の行・矩形の箱用。形は、斜陽なら平行四辺形、他は矩形。
class FlickerRowOverlay extends ConsumerWidget {
  const FlickerRowOverlay({
    super.key,
    required this.selected,
    required this.child,
  });

  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => FlickerOverlay(
    selected: selected,
    shape: appRoundShape(context, BorderRadius.zero),
    child: child,
  );
}
