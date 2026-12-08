import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// 画面遷移と選択の動きは、それぞれ専用の設定を持つ。アニメーションの設定がオフでも
/// 動くように、`AnimationBehavior.preserve`を指定した部品を置く（2026-12-08）。

/// ルート（画面・ダイアログ・ポップアップ）の開閉を、常に通常の長さで動かす。
mixin PreservedRouteMotion<T> on TransitionRoute<T> {
  @override
  AnimationController createAnimationController() => AnimationController(
    duration: transitionDuration,
    reverseDuration: reverseTransitionDuration,
    debugLabel: debugLabel,
    vsync: navigator!,
    animationBehavior: AnimationBehavior.preserve,
  );
}

class AppMaterialPageRoute<T> extends MaterialPageRoute<T>
    with PreservedRouteMotion<T> {
  AppMaterialPageRoute({
    required super.builder,
    super.settings,
    super.maintainState,
    super.fullscreenDialog,
  });
}

class AppPageRouteBuilder<T> extends PageRouteBuilder<T>
    with PreservedRouteMotion<T> {
  AppPageRouteBuilder({
    required super.pageBuilder,
    super.settings,
    super.transitionsBuilder,
    super.transitionDuration,
    super.reverseTransitionDuration,
    super.opaque,
    super.barrierDismissible,
    super.barrierColor,
    super.barrierLabel,
    super.maintainState,
    super.fullscreenDialog,
  });
}

/// 既定の`MaterialPage`と同じ。開閉だけを常に動かす。
class AppMaterialPage<T> extends MaterialPage<T> {
  const AppMaterialPage({required super.child, super.key, super.name});

  @override
  Route<T> createRoute(BuildContext context) =>
      _AppMaterialPageBasedRoute<T>(this);
}

class _AppMaterialPageBasedRoute<T> extends PageRoute<T>
    with MaterialRouteTransitionMixin<T>, PreservedRouteMotion<T> {
  _AppMaterialPageBasedRoute(MaterialPage<T> page) : super(settings: page);

  MaterialPage<T> get _page => settings as MaterialPage<T>;

  @override
  Widget buildContent(BuildContext context) => _page.child;

  @override
  bool get maintainState => _page.maintainState;

  @override
  bool get fullscreenDialog => _page.fullscreenDialog;
}

/// `go_router`の`CustomTransitionPage`と同じ。開閉だけを常に動かす。
class AppTransitionPage<T> extends CustomTransitionPage<T> {
  const AppTransitionPage({
    required super.child,
    required super.transitionsBuilder,
    super.transitionDuration,
    super.reverseTransitionDuration,
    super.opaque,
    super.key,
  });

  @override
  Route<T> createRoute(BuildContext context) =>
      _AppTransitionPageRoute<T>(this);
}

class _AppTransitionPageRoute<T> extends PageRoute<T>
    with PreservedRouteMotion<T> {
  _AppTransitionPageRoute(CustomTransitionPage<T> page) : super(settings: page);

  CustomTransitionPage<T> get _page => settings as CustomTransitionPage<T>;

  @override
  bool get barrierDismissible => _page.barrierDismissible;

  @override
  Color? get barrierColor => _page.barrierColor;

  @override
  String? get barrierLabel => _page.barrierLabel;

  @override
  Duration get transitionDuration => _page.transitionDuration;

  @override
  Duration get reverseTransitionDuration => _page.reverseTransitionDuration;

  @override
  bool get maintainState => _page.maintainState;

  @override
  bool get fullscreenDialog => _page.fullscreenDialog;

  @override
  bool get opaque => _page.opaque;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: _page.child,
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _page.transitionsBuilder(context, animation, secondaryAnimation, child);
}

class _PreservedDialogRoute<T> extends RawDialogRoute<T>
    with PreservedRouteMotion<T> {
  _PreservedDialogRoute({
    required super.pageBuilder,
    super.barrierDismissible,
    super.barrierColor,
    super.barrierLabel,
    super.transitionDuration,
    super.transitionBuilder,
    super.settings,
    super.anchorPoint,
  });
}

/// `showGeneralDialog`と同じ。開閉だけを常に動かす。
Future<T?> showPreservedGeneralDialog<T extends Object?>({
  required BuildContext context,
  required RoutePageBuilder pageBuilder,
  bool barrierDismissible = false,
  String? barrierLabel,
  Color barrierColor = const Color(0x80000000),
  Duration transitionDuration = const Duration(milliseconds: 200),
  RouteTransitionsBuilder? transitionBuilder,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
  Offset? anchorPoint,
}) => Navigator.of(context, rootNavigator: useRootNavigator).push<T>(
  _PreservedDialogRoute<T>(
    pageBuilder: pageBuilder,
    barrierDismissible: barrierDismissible,
    barrierLabel: barrierLabel,
    barrierColor: barrierColor,
    transitionDuration: transitionDuration,
    transitionBuilder: transitionBuilder,
    settings: routeSettings,
    anchorPoint: anchorPoint,
  ),
);

/// `TweenAnimationBuilder`の代わり。アニメーションの設定がオフでも動く。
/// 使い方は同じで、[tween]の`end`が変わると、今の値からそこへ動く。
class PreservedTweenAnimationBuilder<T extends Object?> extends StatefulWidget {
  const PreservedTweenAnimationBuilder({
    required this.tween,
    required this.duration,
    required this.builder,
    this.curve = Curves.linear,
    this.onEnd,
    this.child,
    super.key,
  });

  final Tween<T> tween;
  final Duration duration;
  final Curve curve;
  final ValueWidgetBuilder<T> builder;
  final VoidCallback? onEnd;
  final Widget? child;

  @override
  State<PreservedTweenAnimationBuilder<T>> createState() =>
      _PreservedTweenAnimationBuilderState<T>();
}

class _PreservedTweenAnimationBuilderState<T extends Object?>
    extends State<PreservedTweenAnimationBuilder<T>>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    animationBehavior: AnimationBehavior.preserve,
  );
  late final Tween<T> _tween = widget.tween;
  late CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: widget.curve,
  );

  @override
  void initState() {
    super.initState();
    _tween.begin ??= _tween.end;
    _controller.addStatusListener((status) {
      if (status.isCompleted) widget.onEnd?.call();
    });
    if (_tween.begin != _tween.end) _controller.forward();
  }

  @override
  void didUpdateWidget(PreservedTweenAnimationBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.duration;
    if (widget.curve != oldWidget.curve) {
      _curved.dispose();
      _curved = CurvedAnimation(parent: _controller, curve: widget.curve);
    }
    final end = widget.tween.end;
    if (end != _tween.end) {
      _tween
        ..begin = _tween.evaluate(_curved)
        ..end = end;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _curved,
    child: widget.child,
    builder: (context, child) =>
        widget.builder(context, _tween.evaluate(_curved), child),
  );
}
