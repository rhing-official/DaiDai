import '../theme/backdrop_base.dart';
import 'package:flutter/material.dart';

import '../theme/motion.dart';
import 'vertical_edge_fade.dart';
import 'background_particles.dart';
import '../providers/background_particles_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'interactive_swipe_back.dart';

/// 設定・身だしなみの狭い画面ドリルダウン用。カテゴリ一覧（[master]、常時
/// マウント）の上に、選択中カテゴリの詳細（[detail]）を重ねて表示する。
/// [detail]はチャット画面と同じ「画面右外からスライドイン＋右スワイプで
/// 指追従して戻る」動きになる（[InteractiveSwipeBackTransition]をラップ）。
/// 従来の`AnimatedSwitcher`＋`SwipeBackDetector`（離散的なフェード/拡大の
/// 入れ替え）を置き換える（2026-09-12追加）。
/// [SlideDrilldownStack]の上端から、中身の縦スクロールが始まるまでの余白（2026-12-10）。
/// 余白を外側の`Padding`で取ると、スクロールする中身が余白の手前で切られ、上端の滲みも余白の下から
/// 始まる。余白を中身のスクロールの先頭の余白（`padding.top`）として取れば、滲みを画面の上端近くから
/// 掛けられる。縦スクロールの根は、[withTopInset]で`padding`にこの値を足す。
class TopScrollInset extends InheritedWidget {
  const TopScrollInset({required this.inset, required super.child, super.key});

  final double inset;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TopScrollInset>()?.inset ?? 0;

  @override
  bool updateShouldNotify(TopScrollInset oldWidget) => inset != oldWidget.inset;
}

/// 縦画面の詳細の、上端から先頭の項目までの余白（2026-12-10）。上端の滲み（[kDrilldownEdgeFadeTop]）より
/// 下から項目が始まるようにする。滲みの中に入ると、先頭の項目が薄く見える。
const double kDrilldownTopInset = 64;

/// [padding]の上に、[TopScrollInset]の分を足す。
EdgeInsets withTopInset(BuildContext context, EdgeInsets padding) =>
    padding.copyWith(top: padding.top + TopScrollInset.of(context));

/// 縦画面で詳細を重ねている間の、上下端の滲みの長さ（2026-12-10）。下端は、メニューチップの帯が近いので短く、
/// 上端は長くする。
const double kDrilldownEdgeFadeTop = 48;
const double kDrilldownEdgeFadeBottom = 12;

class SlideDrilldown extends StatefulWidget {
  const SlideDrilldown({
    required this.master,
    required this.detail,
    required this.detailKey,
    this.onBack,
    this.swipeToNextTab = false,
    this.consumeBack,
    this.topInset = 0,
    super.key,
  });

  final Widget master;
  final Widget? detail;
  final Object? detailKey;

  /// 上端の余白。中身の縦スクロールの先頭に足し（[TopScrollInset]）、滲みは余白の上から掛ける。
  /// [master]は自分で余白を取る（呼び出し側）。
  final double topInset;

  /// nullなら右スワイプの「戻る」自体を付けず、スライドイン入場だけを行う
  /// （2026-10-07追加。ノートのように、[detail]側が自前で
  /// `InteractiveSwipeBackTransition`（`enabled`切替付き）を持つ場合に使う）。
  final VoidCallback? onBack;
  final bool swipeToNextTab;

  /// 右スワイプで戻る確定の直前に呼ばれ、内側の階層を1つ閉じたら`true`を返す
  /// （外側へは戻らない、2026-10-15、設定のライセンス一覧の項目用）。
  final bool Function()? consumeBack;

  @override
  State<SlideDrilldown> createState() => _SlideDrilldownState();
}

class _SlideDrilldownState extends State<SlideDrilldown> {
  /// 詳細が動き終わって止まっているか（2026-12-04）。粒子・意匠の背景が有る時は、止まっている
  /// 間だけ詳細の塗りを透明にし、裏の一覧を描かない。こうすると、詳細の裏にも背景が見える。
  bool _settled = false;
  Object? _settledKey;

  @override
  Widget build(BuildContext context) {
    final detail = widget.detail;
    final layered = backdropLayered(context);
    final hideMaster =
        detail != null &&
        _settled &&
        _settledKey == widget.detailKey &&
        layered;
    return TopScrollInset(
      inset: widget.topInset,
      child: VerticalEdgeFade(
        top: kDrilldownEdgeFadeTop,
        bottom: kDrilldownEdgeFadeBottom,
        enabled: layered && detail != null,
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 詳細を重ねている間は、裏の画面にフォーカス・キー入力を渡さない
              // （裏がフォーカスを持ったままだと、Escが前面のペインに届かない）。
              Offstage(
                offstage: hideMaster,
                child: ExcludeFocus(
                  excluding: detail != null,
                  child: widget.master,
                ),
              ),
              if (detail != null)
                Positioned.fill(
                  child: _SlideInDetail(
                    key: ValueKey(widget.detailKey),
                    onBack: widget.onBack,
                    swipeToNextTab: widget.swipeToNextTab,
                    consumeBack: widget.consumeBack,
                    onSettledChanged: (v) => setState(() {
                      _settled = v;
                      _settledKey = widget.detailKey;
                    }),
                    child: detail,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideInDetail extends StatefulWidget {
  const _SlideInDetail({
    super.key,
    this.onBack,
    this.swipeToNextTab = false,
    this.consumeBack,
    required this.onSettledChanged,
    required this.child,
  });

  final VoidCallback? onBack;
  final bool swipeToNextTab;
  final bool Function()? consumeBack;
  final ValueChanged<bool> onSettledChanged;
  final Widget child;

  @override
  State<_SlideInDetail> createState() => _SlideInDetailState();
}

class _SlideInDetailState extends State<_SlideInDetail>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: popSlideDuration,
    animationBehavior: AnimationBehavior.preserve,
  )..forward();

  bool _settled = false;

  void _onSettled(bool value) {
    if (value == _settled) return;
    setState(() => _settled = value);
    widget.onSettledChanged(value);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onBack = widget.onBack;
    if (onBack == null) {
      return buildSlideInFromRightTransition(_controller, widget.child);
    }
    return buildSlideInFromRightTransition(
      _controller,
      InteractiveSwipeBackTransition(
        onBack: onBack,
        swipeToNextTab: widget.swipeToNextTab,
        consumeBack: widget.consumeBack,
        // masterへのヒットテスト透過・見た目上の欠けを防ぐため、detail全体を
        // 不透明な背景で裏打ちする（2026-09-12追加）。`ColoredBox`だと
        // detail内のListTile等がここより上にあるMaterial祖先の
        // 背景色/インク効果を隠してしまう（Flutterのアサーションで検出済み）
        // ため、それ自体がMaterial祖先になる`Material`を使う。
        child: _DetailBackdrop(
          settled: _settled,
          child: _SettleTracker(
            animation: _controller,
            onChanged: _onSettled,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// 詳細の動きが止まっているか（スライドインが終わり、右スワイプで引かれてもいない）を伝える
/// （2026-12-04）。右スワイプの制御は、祖先の[InteractiveSwipeBackScope]から取る。
class _SettleTracker extends StatefulWidget {
  const _SettleTracker({
    required this.animation,
    required this.onChanged,
    required this.child,
  });

  final Animation<double> animation;
  final ValueChanged<bool> onChanged;
  final Widget child;

  @override
  State<_SettleTracker> createState() => _SettleTrackerState();
}

class _SettleTrackerState extends State<_SettleTracker> {
  InteractiveSwipeBackController? _swipe;

  @override
  void initState() {
    super.initState();
    widget.animation.addListener(_update);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _swipe?.progress.removeListener(_update);
    _swipe = InteractiveSwipeBackScope.maybeOf(context);
    _swipe?.progress.addListener(_update);
  }

  void _update() {
    final swipe = _swipe;
    final settled =
        widget.animation.isCompleted &&
        (swipe == null ||
            (swipe.progress.value <= 0 && !swipe.isGestureActive));
    widget.onChanged(settled);
  }

  @override
  void dispose() {
    widget.animation.removeListener(_update);
    _swipe?.progress.removeListener(_update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// [SlideDrilldownStack]の1階層分。
class DrilldownLayer {
  const DrilldownLayer({
    required this.key,
    required this.child,
    required this.onBack,
    this.swipeToNextTab = false,
    this.consumeBack,
    this.insetAware = false,
  });

  /// 中身が[TopScrollInset]を、縦スクロールの先頭の余白（[withTopInset]）として自分で取るか。
  /// falseなら、[SlideDrilldownStack.topInset]の分を、外側の余白として取る（2026-12-10）。
  final bool insetAware;

  /// 階層の同一性。同じキーの間は入場スライドを再生し直さず、Stateも保つ。
  final Object key;
  final Widget child;
  final VoidCallback onBack;
  final bool swipeToNextTab;
  final bool Function()? consumeBack;
}

/// [SlideDrilldown]の多階層版（2026-10-16追加）。[base]の上に[layers]を
/// 順に重ねる。[SlideDrilldown]は階層毎に`master`/`detail`を差し替えて
/// いた為、戻ると1段上の画面が新しい`detail`として作り直され、既に
/// 見えているはずの画面が右からもう一度スライドインしていた。こちらは
/// 各階層を同じキーのまま保持し、最上位の階層を取り除くだけなので、
/// 戻った先は再演出されない。右スワイプで戻る間は直下の階層が見える。
///
/// 右スワイプで戻れるのは最上位の階層だけ（下位は`enabled: false`のまま
/// 木構造を変えず、最上位になっても子のStateが作り直されない）。
class SlideDrilldownStack extends StatefulWidget {
  const SlideDrilldownStack({
    required this.base,
    required this.layers,
    this.topInset = 0,
    super.key,
  });

  final Widget base;
  final List<DrilldownLayer> layers;

  /// 上端の余白。中身の縦スクロールの先頭に足し（[TopScrollInset]）、滲みは余白の上から掛ける。
  final double topInset;

  @override
  State<SlideDrilldownStack> createState() => _SlideDrilldownStackState();
}

class _SlideDrilldownStackState extends State<SlideDrilldownStack> {
  /// 最上位の階層が、動き終わって止まっているか（[_SlideDrilldownState._settled]と同じ、
  /// 2026-12-04）。止まっている間、背景が有るデザインでは、最上位より下を描かない。
  bool _topSettled = false;
  Object? _topSettledKey;

  @override
  Widget build(BuildContext context) {
    final layers = widget.layers;
    final layered = backdropLayered(context);
    final topKey = layers.isEmpty ? null : layers.last.key;
    final hideBelow =
        layered && _topSettled && topKey != null && _topSettledKey == topKey;
    return TopScrollInset(
      inset: widget.topInset,
      child: VerticalEdgeFade(
        top: kDrilldownEdgeFadeTop,
        bottom: kDrilldownEdgeFadeBottom,
        enabled: layered && layers.isNotEmpty,
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 階層を重ねている間は、裏の画面にフォーカス・キー入力を渡さない
              // （[SlideDrilldown]と同じ理由）。
              Offstage(
                offstage: hideBelow,
                child: ExcludeFocus(
                  excluding: layers.isNotEmpty,
                  child: widget.base,
                ),
              ),
              for (var i = 0; i < layers.length; i++)
                Positioned.fill(
                  key: ValueKey(layers[i].key),
                  child: Offstage(
                    offstage: hideBelow && i != layers.length - 1,
                    child: ExcludeFocus(
                      excluding: i != layers.length - 1,
                      child: _StackLayer(
                        isTop: i == layers.length - 1,
                        layer: layers[i],
                        onSettledChanged: (v) {
                          if (i != layers.length - 1) return;
                          setState(() {
                            _topSettled = v;
                            _topSettledKey = layers[i].key;
                          });
                        },
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StackLayer extends StatefulWidget {
  const _StackLayer({
    required this.isTop,
    required this.layer,
    required this.onSettledChanged,
  });

  final bool isTop;
  final DrilldownLayer layer;
  final ValueChanged<bool> onSettledChanged;

  @override
  State<_StackLayer> createState() => _StackLayerState();
}

class _StackLayerState extends State<_StackLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: popSlideDuration,
    animationBehavior: AnimationBehavior.preserve,
  )..forward();

  bool _settled = false;

  void _onSettled(bool value) {
    if (value == _settled) return;
    setState(() => _settled = value);
    widget.onSettledChanged(value);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layer = widget.layer;
    return buildSlideInFromRightTransition(
      _controller,
      InteractiveSwipeBackTransition(
        enabled: widget.isTop,
        onBack: layer.onBack,
        swipeToNextTab: layer.swipeToNextTab,
        consumeBack: layer.consumeBack,
        // 直下の階層へのヒットテスト透過・見た目上の欠けを防ぐため、不透明な
        // `Material`で裏打ちする（[_SlideInDetail]と同じ）。
        child: _DetailBackdrop(
          settled: _settled,
          child: _SettleTracker(
            animation: _controller,
            onChanged: _onSettled,
            child: layer.insetAware
                ? layer.child
                : _TopInsetPadding(child: layer.child),
          ),
        ),
      ),
    );
  }
}

/// [TopScrollInset]を自分で取らない階層の、上の余白。中の部品には、余白を渡さない（二重に取らない為）。
class _TopInsetPadding extends StatelessWidget {
  const _TopInsetPadding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: TopScrollInset.of(context)),
      child: TopScrollInset(inset: 0, child: child),
    );
  }
}

/// 粒子の設定を読む。粒子を切り替えると、画面の塗りの透明度も変わって作り直されるので、
/// 購読はしない。状態の入れ物が無い環境（部品単体のテスト等）では、粒子なしとして扱う。
bool _particlesEnabled(BuildContext context) {
  try {
    return ProviderScope.containerOf(
      context,
    ).read(backgroundParticlesEnabledProvider);
  } on StateError {
    return false;
  }
}

/// 詳細の裏打ち（不透明な`Material`）。動いている間（スライドイン・右スワイプで引かれている間）は
/// 裏の一覧が透けないよう不透明に塗るが、粒子の背景が有る時は、その塗りの上に、同じ粒子を重ねて描く
/// （2026-12-05）。粒子の座標は画面全体のものなので、詳細が動いても、粒子は画面に固定されて見える。
/// 止まっている間（[settled]）は、塗りが透明で、本物の背景の層が見えるので、重ねない。
class _DetailBackdrop extends StatelessWidget {
  const _DetailBackdrop({required this.settled, required this.child});

  final bool settled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showParticles =
        !settled &&
        theme.scaffoldBackgroundColor.a < 1 &&
        _particlesEnabled(context);
    return Material(
      color: _opaqueBackdrop(theme, settled: settled),
      // 粒子の有無で木の形を変えない（[OpaqueScreenBackdrop]と同じ）。`showParticles`は右スワイプの
      // 開始と終了で切り替わるので、形を変えると詳細の画面が作り直され、スクロール位置が失われる。
      child: Stack(
        fit: StackFit.expand,
        children: [
          showParticles
              ? const BackgroundParticlesOverlay()
              : const SizedBox.shrink(),
          child,
        ],
      ),
    );
  }
}

/// 全画面の画面を、不透明な面で裏打ちする（2026-11-28）。チョークや背景画像の意匠は、
/// 画面の塗りが透明で、後ろの層を見せる。画面を重ねて開くと、下の画面が透けて見える。
/// 画面の塗りが不透明なデザインでは、何も足さずに子をそのまま返す（木の形は変えない）。
/// 右スワイプで戻る動きは、この中で動くので、下の画面は、ずらした分だけ見える。
///
/// [particles]は、裏打ちの上に背景と同じ粒子を重ねる（2026-12-08）。不透明な裏打ちが本物の粒子を
/// 隠すので、全画面のメッセージ画面と看板で使う。作りは[_DetailBackdrop]と同じ。
class OpaqueScreenBackdrop extends StatelessWidget {
  const OpaqueScreenBackdrop({
    required this.child,
    this.particles = false,
    super.key,
  });

  final Widget child;
  final bool particles;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _opaqueBackdrop(theme);
    if (!particles) return ColoredBox(color: color, child: child);
    final show =
        theme.scaffoldBackgroundColor.a < 1 && _particlesEnabled(context);
    // 粒子の有無で木の形を変えない（変えると、中の画面の状態が作り直される）。
    return ColoredBox(
      color: color,
      child: Stack(
        fit: StackFit.expand,
        children: [
          show ? const BackgroundParticlesOverlay() : const SizedBox.shrink(),
          child,
        ],
      ),
    );
  }
}

/// 詳細画面の裏打ちの色。チョークや背景画像の意匠は、画面の塗りを透明にして後ろの層を
/// 見せる為、そのまま使うと一覧が透けて見える。透明な時だけ、面の色（`colorScheme.surface`）で
/// 不透明に塗る（他のデザインは従来どおり画面の塗り）。
///
/// [settled]（動き終わって止まっている）は、2026-12-04に足した。背景の層（粒子・意匠）が有る間は、
/// 止まったら塗りを透明にして、詳細の裏にも背景を見せる。呼び出し側が、その間は裏の画面を描かない。
/// 動いている間と、右スワイプで引かれている間は、従来どおり不透明に塗る。
Color _opaqueBackdrop(ThemeData theme, {bool settled = false}) {
  if (settled && theme.scaffoldBackgroundColor.a < 1) return Colors.transparent;
  final color = theme.opaqueScaffoldBackground;
  return color.a < 1 ? theme.colorScheme.surface : color;
}
