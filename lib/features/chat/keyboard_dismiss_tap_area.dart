import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../utils/platform_info.dart';

/// タップとみなす、押している間の最大の移動量。標準の18pxより厳しくして、
/// 小さなスクロールをタップと取り違えないようにする。
const _kMaxTapDistance = 10.0;

/// タップとみなす、押している時間の上限。
const _kMaxTapDuration = Duration(milliseconds: 300);

/// この時間内にスクロールが有れば、一覧は流れている最中とみなす。
const _kScrollSettleDuration = Duration(milliseconds: 150);

/// 縦画面で、[child]（メッセージ一覧）の短いタップで[focusNode]のキーボードを閉じる。
///
/// スクロール、わずかなドラッグ、長押し、流れているスクロールを止めるタップ、
/// 2本指の操作では閉じない。子が自分でタップを受け取る物（画像・リンク・引用など）は、
/// ジェスチャーの競合で子が勝つので、その操作だけを行って閉じない。
/// 横画面とコンピューターは、入力欄の標準の動きのまま。
class KeyboardDismissTapArea extends StatefulWidget {
  const KeyboardDismissTapArea({
    super.key,
    required this.focusNode,
    required this.child,
  });

  final FocusNode focusNode;
  final Widget child;

  @override
  State<KeyboardDismissTapArea> createState() => _KeyboardDismissTapAreaState();
}

class _KeyboardDismissTapAreaState extends State<KeyboardDismissTapArea> {
  Timer? _scrollSettle;
  final _pointers = <int>{};
  Offset _downPosition = Offset.zero;
  Duration _downTime = Duration.zero;

  /// 今の一連の操作が、タップの条件をまだ満たしているか。
  bool _cleanTap = false;

  @override
  void dispose() {
    _scrollSettle?.cancel();
    super.dispose();
  }

  bool _onScroll(ScrollUpdateNotification notification) {
    _scrollSettle?.cancel();
    _scrollSettle = Timer(_kScrollSettleDuration, () => _scrollSettle = null);
    return false;
  }

  void _onPointerDown(PointerDownEvent event) {
    _pointers.add(event.pointer);
    if (_pointers.length > 1) {
      _cleanTap = false;
      return;
    }
    _cleanTap =
        event.kind == PointerDeviceKind.touch &&
        !(_scrollSettle?.isActive ?? false);
    _downPosition = event.position;
    _downTime = event.timeStamp;
  }

  void _onPointerMove(PointerMoveEvent event) {
    // 離した位置だけでなく途中も測る。動かして元へ戻した操作はタップではない。
    if ((event.position - _downPosition).distance > _kMaxTapDistance) {
      _cleanTap = false;
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    _pointers.remove(event.pointer);
    if ((event.position - _downPosition).distance > _kMaxTapDistance ||
        event.timeStamp - _downTime > _kMaxTapDuration) {
      _cleanTap = false;
    }
  }

  void _onTap() {
    if (_cleanTap && widget.focusNode.hasFocus) widget.focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final active =
        classifyDevice(context) != DeviceClass.computer &&
        MediaQuery.orientationOf(context) == Orientation.portrait;
    // 一覧を入力欄の「内側」扱いにする。モバイルのブラウザは、標準では外に指が触れた
    // 瞬間にフォーカスを外すので、スクロールでもキーボードが閉じてしまう。
    return TextFieldTapRegion(
      enabled: active,
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: _onScroll,
        child: Listener(
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointerUp,
          onPointerCancel: (event) {
            _pointers.remove(event.pointer);
            _cleanTap = false;
          },
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            onTap: active ? _onTap : null,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
