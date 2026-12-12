import 'preserved_motion.dart';
import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/slide_transition_style.dart';
import 'liquify_effect.dart';
import '../providers/home_shell_providers.dart';
import '../theme/motion.dart';
import 'sweep_reveal.dart';
import 'slide_drilldown.dart';
import 'swipe_gestures.dart';

/// トラックパッド/マウスホイールの水平スクロールで「戻る」を発火させる
/// 際のしきい値（px、2026-09-10追加）。`embedded_call_pane.dart`の縦方向
/// 実装（`dy < -2.0`）に倣った値。
const kSwipeBackScrollThreshold = 2.0;

/// ゆっくり指を離した場合に「戻る」を確定させる、画面幅に対する位置の
/// 閾値（0.4 = 40%）。フリックの場合は[kSwipeGestureVelocityThreshold]の
/// 速度判定を優先する。
const kSwipeBackPositionThreshold = 0.4;

/// 語らい画面の右スワイプ「戻る」ジェスチャーの進行状態を保持し、
/// ドラッグ中の追従・指を離した時のコミット（戻る）／キャンセル（復帰）を
/// 判定・アニメーションするコントローラ（2026-09-07追加）。
///
/// 背景（[InteractiveSwipeBackTransition]自身のGestureDetector）と、
/// メッセージ吹き出し上のドラッグ（`chat_screen.dart`の
/// `_MessageInteractionsState`）の両方から、常に「現在の絶対px」で
/// [syncFromExternalDrag]を呼ぶ設計にすることで、差分の二重積算を避ける。
class InteractiveSwipeBackController {
  InteractiveSwipeBackController({
    required TickerProvider vsync,
    required this.onCommit,
    this.onWillCommit,
    this.consumeBack,
    this.notifyNavigator = true,
  }) : _animationController = AnimationController(
         vsync: vsync,
         animationBehavior: AnimationBehavior.preserve,
       );

  final VoidCallback onCommit;

  /// 確定すると決まり、開き切る（[onCommit]）アニメーションを始める時に、先に呼ばれる
  /// （2026-11-12）。開く画面を、動きの最中に先に用意しておく用途（寄合一覧の左スワイプ）。
  final VoidCallback? onWillCommit;

  /// 戻るを確定する時（指を離した時）に先に呼ばれ、内側の階層を1つ閉じたら`true`を
  /// 返す（2026-10-15）。`true`なら外側の戻る（[onCommit]）はせず、画面は元の位置へ
  /// 戻る。ローカルNavigatorを持つ画面（ライセンス一覧の中の項目など）で、1階層だけ
  /// 戻る為に使う。
  final bool Function()? consumeBack;

  /// メッセージ吹き出し上のドラッグを、この中継先へ流してよいか（2026-11-27）。nullなら常に
  /// 流す。語らいの全画面表示から一覧へ戻す中継では、全画面になっていない間は流さない。
  /// 流すと、全画面でない状態の吹き出しをドラッグしただけで、意図せず全画面になる。
  /// ドラッグ中（[isGestureActive]）は、この値に関わらず流し続ける。
  bool Function()? relayEnabled;

  /// ドラッグ中、`Navigator.didStartUserGesture`／`didStopUserGesture`で
  /// Navigatorへ通知するか（2026-10-07追加）。Flutterの`ModalRoute`は通知中
  /// 全ルートを`IgnorePointer`にする為、終了が呼ばれないとアプリ全体が
  /// タッチ不能のまま固まる（タブレット横表示の3分割で右スワイプすると固まる
  /// 不具合の原因）。ルートをpopするジェスチャーではない用途（3分割の開閉、
  /// 寄合一覧の左スワイプで開く）ではfalseにして、バランスが崩れても被害が
  /// 出ないようにする。
  final bool notifyNavigator;

  /// 開始時に通知した[NavigatorState]。終了時は`context`が無効でも確実に
  /// 同じNavigatorへ通知を返せるよう保持する。
  NavigatorState? _navigator;
  final AnimationController _animationController;

  final ValueNotifier<double> progress = ValueNotifier<double>(0);

  /// 呼び出し側（[InteractiveSwipeBackTransition]）が都度反映する画面幅。
  double maxDrag = 1;

  bool isGestureActive = false;
  bool _disposed = false;

  int _blocks = 0;

  /// 戻るを止めているか（2026-12-05）。中の部品が、横方向のドラッグを、別の操作に使っている間
  /// （談論の看板で、箱を掴んで動かす間）は、右へ動かしても、戻らない。
  bool get blocked => _blocks > 0;

  /// 戻るを止める。[unblock]と、必ず対にして呼ぶ。止めた時に、始まっていた戻る操作は、取り消す。
  void block() {
    _blocks++;
    cancelExternalDrag();
  }

  void unblock() {
    if (_blocks > 0) _blocks--;
  }

  void syncFromExternalDrag(BuildContext context, double absoluteOffsetPx) {
    if (blocked) return;
    if (!isGestureActive) {
      isGestureActive = true;
      _animationController.stop();
      if (notifyNavigator) {
        _navigator = Navigator.of(context)..didStartUserGesture();
      }
    }
    progress.value = absoluteOffsetPx.clamp(0.0, maxDrag);
  }

  void endExternalDrag(BuildContext context, double? velocityPxPerSec) {
    if (!isGestureActive) return;
    final velocity = velocityPxPerSec ?? 0;
    final bool commit;
    if (velocity <= -kSwipeGestureVelocityThreshold) {
      commit = false;
    } else if (velocity >= kSwipeGestureVelocityThreshold) {
      commit = true;
    } else {
      commit = progress.value / maxDrag >= kSwipeBackPositionThreshold;
    }
    _finish(commit);
  }

  /// ドラッグがキャンセルされた（ブラウザ/OSがタッチを奪った、ウィジェットが
  /// 消えた、等で`onHorizontalDragEnd`が来ない）時に呼ぶ（2026-10-07追加）。
  /// コミットせず元の位置へ戻し、Navigatorへの通知も必ず解除する。
  void cancelExternalDrag() {
    if (!isGestureActive) return;
    _finish(false);
  }

  /// ドラッグ中のウィジェットがツリーの破棄中（`dispose`）に消える場合の中断
  /// （2026-11-04）。[cancelExternalDrag]は`didStopUserGesture`を同期的に呼ぶため、
  /// ツリーのロック中に各ルートのリスナーが再構築を要求して例外になり、復帰の
  /// アニメーションも始まらず画面がずれたまま・操作不能になっていた。ここでは
  /// アニメーションを使わず位置を戻し、Navigatorへの通知は次のマイクロタスクで返す。
  void abandonExternalDrag() {
    if (!isGestureActive) return;
    isGestureActive = false;
    final navigator = _navigator;
    _navigator = null;
    if (navigator != null) {
      scheduleMicrotask(() {
        if (navigator.mounted) navigator.didStopUserGesture();
      });
    }
    scheduleMicrotask(() {
      if (!_disposed && !isGestureActive) progress.value = 0;
    });
  }

  void _stopNavigatorGesture() {
    final navigator = _navigator;
    _navigator = null;
    if (navigator != null && navigator.mounted) navigator.didStopUserGesture();
  }

  /// 右スワイプで戻ると決まった時刻（2026-12-10）。画面を戻る処理（`onExit`の層の確認を含む）が
  /// 終わるまでの間、「スワイプでは閉じない層」（ぺったんドック）を飛ばす判定に使う。
  static DateTime? _lastSwipeCommitAt;

  /// 直近に、右スワイプで戻ると決まったか（画面を戻る処理の間だけ真）。
  static bool get swipeCommitRecent =>
      _lastSwipeCommitAt != null &&
      DateTime.now().difference(_lastSwipeCommitAt!) <
          const Duration(seconds: 2);

  void _finish(bool wantCommit) {
    isGestureActive = false;
    if (wantCommit) _lastSwipeCommitAt = DateTime.now();
    // 内側の階層を閉じた場合は、外側へ戻らず元の位置へ戻す。
    final consumed = wantCommit && (consumeBack?.call() ?? false);
    if (consumed) _lastSwipeCommitAt = null;
    final commit = wantCommit && !consumed;

    final start = progress.value;
    final target = commit ? maxDrag : 0.0;
    final remaining = (target - start).abs();
    final fraction = maxDrag == 0 ? 0.0 : remaining / maxDrag;
    final duration = Duration(
      milliseconds: (popSlideDuration.inMilliseconds * fraction).round().clamp(
        120,
        popSlideDuration.inMilliseconds,
      ),
    );

    _stopNavigatorGesture();
    if (commit) onWillCommit?.call();

    _animationController
      ..duration = duration
      ..value = 0;
    final animation = Tween<double>(begin: start, end: target).animate(
      CurvedAnimation(parent: _animationController, curve: popSlideCurve),
    );
    void listener() => progress.value = animation.value;
    animation.addListener(listener);
    _animationController.forward().whenCompleteOrCancel(() {
      animation.removeListener(listener);
      if (commit) onCommit();
    });
  }

  void dispose() {
    _disposed = true;
    isGestureActive = false;
    // ツリーの破棄中にNavigatorのリスナー（各ルートのIgnorePointer）を
    // 再構築させないよう、解除は次のマイクロタスクで行う。
    final navigator = _navigator;
    _navigator = null;
    if (navigator != null) {
      scheduleMicrotask(() {
        if (navigator.mounted) navigator.didStopUserGesture();
      });
    }
    _animationController.dispose();
    progress.dispose();
  }
}

/// [InteractiveSwipeBackController]を子孫（メッセージ吹き出しの
/// ドラッグハンドラ）へ配布する為の非購読ルックアップ用スコープ。
/// コントローラのインスタンスはルートの生存期間中不変なので、
/// 値の変化を購読する必要は無い。
class InteractiveSwipeBackScope extends InheritedWidget {
  const InteractiveSwipeBackScope({
    required this.controller,
    required super.child,
    super.key,
  });

  final InteractiveSwipeBackController controller;

  static InteractiveSwipeBackController? maybeOf(BuildContext context) {
    return context
        .getInheritedWidgetOfExactType<InteractiveSwipeBackScope>()
        ?.controller;
  }

  @override
  bool updateShouldNotify(InteractiveSwipeBackScope oldWidget) => false;
}

/// 語らい画面（[DmChatPane]/[GroupChatPane]相当）を右スワイプで
/// インタラクティブに戻れるようにするラッパー（2026-09-07追加）。
/// ドラッグ中は指の位置にリアルタイムに追従して[child]全体が右へ
/// スライドし、一覧画面（Navigatorスタック上で下に残っている画面）が
/// 見えるようになる。指を離した時、閾値を超えていれば画面外まで
/// スライドし切ってから[onBack]（戻る）を呼び、超えていなければ
/// 元の位置へアニメーションで復帰する。トラックパッド/マウスホイールの
/// 右スクロールでも同じく[onBack]を呼ぶ（`_handleScroll`参照）。
///
/// 左スワイプでの「戻る」は以前は対応していたが（`alsoSwipeLeft`、
/// ユーザー要望で追加）、誤操作につながるとの判断で2026-09-10に廃止した。
/// 現在は右方向（ドラッグ・スクロールとも）のみが指追従の「戻る」に対応する。
/// [swipeToNextTab]（2026-12-10）がtrueなら、左方向のドラッグを、ホームの隣のタブへの
/// 移動として指追従で中継する（設定/身だしなみのドリルダウン用）。以前の、左フリックで
/// 隣接カテゴリへ切り替える離散的な`onNext`は廃止した。
class InteractiveSwipeBackTransition extends StatefulWidget {
  const InteractiveSwipeBackTransition({
    required this.onBack,
    required this.child,
    this.swipeToNextTab = false,
    this.consumeBack,
    this.enabled = true,
    this.handleSystemBack = false,
    super.key,
  });

  final VoidCallback onBack;

  /// trueなら、左へのドラッグを、ホームの隣のタブへの移動として中継する（2026-12-10）。
  /// 指に追従して2つのタブが動き、離すと確定か戻りを決める。`HomeTabSwipe`と同じ中継先
  /// （[homeTabDragControllerProvider]）を使う。右へのドラッグは従来どおり「戻る」。
  final bool swipeToNextTab;

  /// trueなら、Androidのシステムの戻る（3ボタンの戻る・戻るジェスチャー）も、右スワイプで戻ると
  /// 同じ処理にする（2026-12-10）。この画面が最前面の間だけ、[consumeBack]を先に呼び、
  /// 閉じるものが無ければ[onBack]を呼ぶ。上にダイアログ等が有る時は、受けずに任せる。
  /// Webはブラウザの履歴が担当するので何もしない。ルートの画面（`slideDetailPage`・
  /// `slideBackRoute`）だけが指定し、ホーム内のペインは、戻る履歴が受けるので指定しない。
  final bool handleSystemBack;

  /// 戻るを確定する直前に呼ばれ、内側の階層を1つ閉じたら`true`を返す
  /// （[InteractiveSwipeBackController.consumeBack]参照）。
  final bool Function()? consumeBack;
  final Widget child;

  /// falseの間は右スワイプ・右スクロールの「戻る」を受け付けない
  /// （2026-10-07追加、ノートのモバイル限定・カーソル非表示時のみ有効の
  /// 条件用）。切り替えで子のStateが作り直されないよう、
  /// `GestureDetector`/`Listener`/`Transform`の木構造は変えずハンドラだけ
  /// 外す（`SwipeBackDetector.enabled`と同じ方針）。
  final bool enabled;

  @override
  State<InteractiveSwipeBackTransition> createState() =>
      _InteractiveSwipeBackTransitionState();
}

class _InteractiveSwipeBackTransitionState
    extends State<InteractiveSwipeBackTransition>
    with SingleTickerProviderStateMixin {
  late final InteractiveSwipeBackController _controller =
      InteractiveSwipeBackController(
        vsync: this,
        onCommit: widget.onBack,
        consumeBack: () => widget.consumeBack?.call() ?? false,
      );

  double _cumulativeDx = 0;

  /// 左ドラッグをタブの移動へ中継している間の、中継した合計（0以下）。nullなら中継していない。
  double? _tabDx;

  /// トラックパッド/マウスホイールの水平スクロールで「戻る」を発火させる
  /// 際のデバウンス用タイマー（2026-09-10追加、`_handleScroll`参照）。
  Timer? _scrollBackTimer;

  @override
  void dispose() {
    _scrollBackTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// コンピューターUI（タッチではなくトラックパッド/マウスホイール操作）
  /// 向けに、指ドラッグでの右スワイプと同じ「戻る」を右スクロールでも
  /// 行えるようにする（2026-09-10追加）。`embedded_call_pane.dart`の
  /// 縦方向実装（上スクロールで「戻る」）と同じ、離散的なスクロール
  /// イベントを150msデバウンスしてから直接[onBack]を呼ぶだけの単純な
  /// 実装で、ドラッグ版のような追従アニメーションは行わない（トラック
  /// パッドのスクロールには連続した「指の位置」に相当する情報が無い為）。
  ///
  /// メッセージ一覧（[widget.child]内の`ChatScreen`のListView）は縦
  /// スクロールが主用途の為、縦方向が主のスクロール中に横方向の微小な
  /// ノイズで誤って「戻る」が発火しないよう、横方向が縦方向より明確に
  /// 大きいことを条件にする（`embedded_call_pane.dart`等の縦方向のみの
  /// 既存実装には無いガード。それらは元々縦スクロールしかしない画面
  /// だったため不要だった）。
  void _handleScroll(PointerScrollEvent event) {
    final dx = event.scrollDelta.dx;
    final dy = event.scrollDelta.dy;
    if (dx <= kSwipeBackScrollThreshold || dx.abs() <= dy.abs()) return;
    _scrollBackTimer?.cancel();
    _scrollBackTimer = Timer(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      if (widget.consumeBack?.call() ?? false) return;
      widget.onBack();
    });
  }

  void _finishTabDrag(double velocity) {
    if (_tabDx == null) return;
    _tabDx = null;
    ProviderScope.containerOf(
      context,
      listen: false,
    ).read(homeTabDragControllerProvider).onEnd?.call(velocity);
  }

  Future<bool> _onSystemBack() async {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return false;
    if (widget.consumeBack?.call() ?? false) return true;
    widget.onBack();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final body = _buildBody(context);
    if (!widget.handleSystemBack || kIsWeb) return body;
    return BackButtonListener(onBackButtonPressed: _onSystemBack, child: body);
  }

  Widget _buildBody(BuildContext context) {
    _controller.maxDrag = MediaQuery.sizeOf(context).width;
    return InteractiveSwipeBackScope(
      controller: _controller,
      child: Listener(
        onPointerSignal: (event) {
          if (widget.enabled && event is PointerScrollEvent) {
            _handleScroll(event);
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: widget.enabled
              ? (_) {
                  _cumulativeDx = _controller.progress.value;
                  _tabDx = null;
                }
              : null,
          onHorizontalDragUpdate: widget.enabled
              ? (details) {
                  if (_controller.blocked) {
                    _cumulativeDx = 0;
                    return;
                  }
                  if (widget.swipeToNextTab &&
                      !_controller.isGestureActive &&
                      (_tabDx != null ||
                          _cumulativeDx + details.delta.dx < 0)) {
                    // 左へ引いている間は、隣のタブへ中継する。右へ戻しても0で止め、
                    // 指を離すまで「戻る」には切り替えない。
                    final before = _tabDx ?? 0;
                    final after = (before + details.delta.dx).clamp(
                      double.negativeInfinity,
                      0.0,
                    );
                    _tabDx = after;
                    ProviderScope.containerOf(context, listen: false)
                        .read(homeTabDragControllerProvider)
                        .onDelta
                        ?.call(after - before);
                    return;
                  }
                  _cumulativeDx += details.delta.dx;
                  if (_cumulativeDx > 0 || _controller.isGestureActive) {
                    _controller.syncFromExternalDrag(
                      context,
                      _cumulativeDx.clamp(0.0, _controller.maxDrag),
                    );
                  }
                }
              : null,
          onHorizontalDragCancel: widget.enabled
              ? () {
                  _finishTabDrag(0);
                  _cumulativeDx = 0;
                  _controller.cancelExternalDrag();
                }
              : null,
          onHorizontalDragEnd: widget.enabled
              ? (details) {
                  if (_tabDx != null) {
                    _finishTabDrag(details.primaryVelocity ?? 0);
                    return;
                  }
                  if (!_controller.isGestureActive) return;
                  _controller.endExternalDrag(context, details.primaryVelocity);
                }
              : null,
          child: ValueListenableBuilder<double>(
            valueListenable: _controller.progress,
            child: RepaintBoundary(child: widget.child),
            builder: (context, value, child) {
              // 平行移動と右下基点の縮小を1つの`Transform`で表す（種類で木の形を
              // 変えない）。吸い込みは平行移動せず、右下の角へ縮む。
              final isSuck =
                  activeSlideTransitionStyle == SlideTransitionStyle.suck;
              final dragProgress = (_controller.maxDrag <= 0 || value <= 0)
                  ? 0.0
                  : (value / _controller.maxDrag).clamp(0.0, 1.0);
              final isPop = activeSlideTransitionStyle.usesPopScale;
              final scale = isSuck
                  ? 1 - (1 - suckMinScale) * dragProgress
                  : (isPop ? 1 - (1 - popMinScale) * dragProgress : 1.0);
              final moved = Transform(
                alignment: isPop ? Alignment.center : Alignment.bottomRight,
                transform: Matrix4.identity()
                  // 描きは、閉じる時も動かさず、描きだけが引く（2026-12-01）。
                  ..translateByDouble(
                    (isSuck || isPop || activeSlideTransitionStyle.usesReveal)
                        ? 0.0
                        : value,
                    0.0,
                    0.0,
                    1.0,
                  )
                  ..scaleByDouble(scale, scale, 1.0, 1.0),
                child: LiquifyEffect(
                  progress: dragProgress,
                  enabled: isSuck,
                  child: child!,
                ),
              );
              // 右へ動かすほど薄くなり、入場（薄→濃）と対称にする（2026-11-04）。
              // 静止時も常にOpacityを挟む（有無で木の形が変わると、子の画面全体が
              // アンマウント→再マウントされ、ドラッグ中に画面が作り直されて閉じられ
              // なくなる。不透明度1のOpacityは追加のレイヤーを作らない）。
              final max = _controller.maxDrag;
              // 薄くするのは種類が許す時だけ（`Opacity`自体は挟み続ける）。
              final fades = activeSlideTransitionStyle.usesFade;
              final progressed = (max <= 0 || value <= 0)
                  ? 0.0
                  : (value / max).clamp(0.0, 1.0);
              final opacity = fades ? 1 - progressed : 1.0;
              // 描きは、戻るほど塗りが引いていく（2026-11-28）。
              return buildLayerReveal(
                style: activeSlideTransitionStyle,
                progress: activeSlideTransitionStyle.usesReveal
                    ? 1 - progressed
                    : 1.0,
                child: Opacity(
                  opacity: opacity,
                  child: buildTransitionBlur(progressed, moved),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// go_routerを経由しない`Navigator.push`向けに、右スワイプでの
/// インタラクティブな「戻る」（[InteractiveSwipeBackTransition]）と、
/// 画面右外からのスライド入場（[buildSlideInFromRightTransition]）を
/// 適用するルート（`app_router.dart`の`slideDetailPage`のNavigator版、
/// 2026-09-12追加）。承認待ち画面・QRスキャン画面など、GoRouteを
/// 持たないpush先で使う。
Route<T> slideBackRoute<T>({required WidgetBuilder builder}) {
  return AppPageRouteBuilder<T>(
    opaque: false,
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        buildSlideInFromRightTransition(animation, child),
    pageBuilder: (context, animation, secondaryAnimation) {
      return InteractiveSwipeBackTransition(
        handleSystemBack: true,
        onBack: () {
          if (Navigator.of(context).canPop()) Navigator.of(context).pop();
        },
        child: OpaqueScreenBackdrop(child: Builder(builder: builder)),
      );
    },
  );
}
