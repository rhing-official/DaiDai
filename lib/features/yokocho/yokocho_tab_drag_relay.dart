import 'dart:async';

import 'package:flutter/gestures.dart';

import '../../providers/home_shell_providers.dart';

/// 横丁のトップで、隣のタブへ向けて横に引いた指の動きを、`HomeScreen`のタブの追従
/// （[HomeTabDragController]）へ渡す中継（2026-12-11、ユーザー指示）。
///
/// 横丁はWebViewで、横に引くとタッチはネイティブ側が取り、Flutter側の`GestureDetector`には届かない。
/// また、WebView自身が動くと、JSの座標（`clientX`）は、ビューの内側の座標になり、指の動きと
/// 合わなくなる。そこでJSは、引き始めに`tabdrag`の合図だけを送り、指の動きは、このクラスが、
/// Flutterの画面座標（[PointerRouter]の全体の経路）で拾う。ビューが動いても、座標はずれない。
///
/// 合図の後の判定（今、本当に横丁のトップか）は非同期になる為、確認が済むまでの動きは、量を
/// 合算して持ち、済んでから渡す。トップでなければ、捨てる。
class YokochoTabDragRelay {
  YokochoTabDragRelay({
    required this.controller,
    required this.isTop,
    required this.router,
    this.idleTimeout = const Duration(milliseconds: 600),
  });

  final HomeTabDragController controller;

  /// 今、横丁のトップを開いているか。
  final Future<bool> Function() isTop;
  final PointerRouter router;

  /// 指の動きが、この間、1つも来なければ、取り消しとして終える。合図が、指を離した後に届いた時に、
  /// 経路が残り続けないようにする為。
  final Duration idleTimeout;

  bool _active = false;
  bool _confirmed = false;
  bool _discard = false;
  int? _pointer;
  double _pending = 0;
  double? _endVelocity;
  VelocityTracker? _tracker;
  Timer? _idle;

  bool get active => _active;

  /// JSから`tabdrag`が届いた時。
  void start() {
    if (_active) return;
    _active = true;
    _confirmed = false;
    _discard = false;
    _pointer = null;
    _pending = 0;
    _endVelocity = null;
    _tracker = VelocityTracker.withKind(PointerDeviceKind.touch);
    router.addGlobalRoute(_route);
    _restartIdle();
    isTop().then((ok) {
      if (!_active) return;
      if (!ok) {
        _discard = true;
        _stop();
        return;
      }
      _confirmed = true;
      if (_pending != 0) {
        controller.onDelta?.call(_pending);
        _pending = 0;
      }
      final v = _endVelocity;
      if (v != null) _finish(v);
    });
  }

  void dispose() => _stop();

  void _route(PointerEvent event) {
    if (!_active) return;
    if (event is PointerMoveEvent) {
      _pointer ??= event.pointer;
      if (event.pointer != _pointer) return;
      _tracker?.addPosition(event.timeStamp, event.position);
      _restartIdle();
      final dx = event.delta.dx;
      if (_confirmed) {
        controller.onDelta?.call(dx);
      } else {
        _pending += dx;
      }
    } else if (event is PointerUpEvent) {
      if (_pointer != null && event.pointer != _pointer) return;
      _finish(_tracker?.getVelocity().pixelsPerSecond.dx ?? 0);
    } else if (event is PointerCancelEvent) {
      if (_pointer != null && event.pointer != _pointer) return;
      _finish(0);
    }
  }

  void _restartIdle() {
    _idle?.cancel();
    _idle = Timer(idleTimeout, () => _finish(0));
  }

  void _finish(double velocity) {
    if (!_active) return;
    if (!_confirmed && !_discard) {
      // 確認が済むまで待ち、済んでから渡す。
      _endVelocity = velocity;
      _idle?.cancel();
      return;
    }
    if (!_discard) controller.onEnd?.call(velocity);
    _stop();
  }

  void _stop() {
    _idle?.cancel();
    _idle = null;
    if (_active) router.removeGlobalRoute(_route);
    _active = false;
  }
}
