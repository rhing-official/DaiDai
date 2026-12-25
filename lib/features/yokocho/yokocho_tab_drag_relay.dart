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
/// 指の動きは、作った時から常に記録する（2026-12-23）。合図は、指が少し動いてから、非同期で届く為、
/// 合図の後だけを拾うと、引き始めと速さが欠け、他のタブより大きく引かないと移れなかった。素早く
/// はじくと、合図より先に指が離れる事も有る。記録した分は、他のタブの`GestureDetector`と同じく、
/// [kTouchSlop]を引いて渡す。
///
/// 合図の後の判定（今、本当に横丁のトップか）は非同期になる為、確認が済むまでの動きは、量を
/// 合算して持ち、済んでから渡す。トップでなければ、捨てる。
class YokochoTabDragRelay {
  YokochoTabDragRelay({
    required this.controller,
    required this.isTop,
    required this.router,
    this.idleTimeout = const Duration(milliseconds: 600),
  }) {
    router.addGlobalRoute(_route);
  }

  final HomeTabDragController controller;

  /// 今、横丁のトップを開いているか。
  final Future<bool> Function() isTop;
  final PointerRouter router;

  /// 指の動きが、この間、1つも来なければ、取り消しとして終える。合図が届かなかった時や、指を
  /// 離した後に遅れて届いた時に、古い動きが残り続けないようにする為。
  final Duration idleTimeout;

  bool _active = false;
  bool _confirmed = false;
  double _pending = 0;
  Timer? _idle;

  // 直近の指の記録。合図の前から取る。
  int? _pointer;
  VelocityTracker? _tracker;
  double _total = 0;
  double? _releaseVelocity;
  Timer? _expire;

  bool get active => _active;

  /// JSから`tabdrag`が届いた時。
  void start() {
    if (_active) return;
    _active = true;
    _confirmed = false;
    _pending = _total.abs() <= kTouchSlop
        ? 0
        : _total - _total.sign * kTouchSlop;
    if (_releaseVelocity == null) _restartIdle();
    isTop().then((ok) {
      if (!_active) return;
      if (!ok) {
        _stop();
        return;
      }
      _confirmed = true;
      if (_pending != 0) {
        controller.onDelta?.call(_pending);
        _pending = 0;
      }
      final v = _releaseVelocity;
      if (v != null) _finish(v);
    });
  }

  void dispose() {
    _stop();
    router.removeGlobalRoute(_route);
  }

  void _route(PointerEvent event) {
    if (event is PointerDownEvent) {
      // 引いている最中の、2本目の指は数えない。
      if (_pointer != null && _releaseVelocity == null) return;
      if (_active) return;
      _forget();
      _track(event);
    } else if (event is PointerMoveEvent) {
      if (_pointer == null) _track(event);
      if (event.pointer != _pointer || _releaseVelocity != null) return;
      _tracker!.addPosition(event.timeStamp, event.position);
      final dx = event.delta.dx;
      _total += dx;
      if (!_active) return;
      _restartIdle();
      if (_confirmed) {
        controller.onDelta?.call(dx);
      } else {
        _pending += dx;
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      if (_pointer != null && event.pointer != _pointer) return;
      _releaseVelocity = event is PointerUpEvent
          ? _tracker?.getVelocity().pixelsPerSecond.dx ?? 0
          : 0;
      if (_active) {
        _finish(_releaseVelocity!);
      } else {
        _expire?.cancel();
        _expire = Timer(idleTimeout, _forget);
      }
    }
  }

  void _track(PointerEvent event) {
    _pointer = event.pointer;
    _tracker = VelocityTracker.withKind(PointerDeviceKind.touch)
      ..addPosition(event.timeStamp, event.position);
  }

  void _forget() {
    _expire?.cancel();
    _expire = null;
    _pointer = null;
    _tracker = null;
    _total = 0;
    _releaseVelocity = null;
  }

  void _restartIdle() {
    _idle?.cancel();
    _idle = Timer(idleTimeout, () => _finish(0));
  }

  void _finish(double velocity) {
    if (!_active) return;
    if (!_confirmed) {
      // 確認が済むまで待ち、済んでから渡す。
      _releaseVelocity = velocity;
      _idle?.cancel();
      return;
    }
    controller.onEnd?.call(velocity);
    _stop();
  }

  void _stop() {
    _idle?.cancel();
    _idle = null;
    _active = false;
    _forget();
  }
}
