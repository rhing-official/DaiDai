import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

import 'ime_composition_tracker.dart';

final _tracker = ImeCompositionTracker();
bool _listening = false;

/// 変換のイベントの監視を始める。変換が始まる前に呼ぶ。2回目以降は何もしない。
void ensureImeTracking() {
  if (_listening) return;
  _listening = true;
  void listen(String type, void Function() onEvent) {
    web.window.addEventListener(
      type,
      ((web.Event _) => onEvent()).toJS,
      true.toJS,
    );
  }

  listen('compositionstart', _tracker.start);
  listen('compositionend', _tracker.end);
  listen('focusout', _tracker.reset);
}

/// Webの入力欄の`composing`は、文の途中の文節を変換する時に取れないことや、確定の後に
/// 残ることが有るので使わない。
bool isImeComposing(TextEditingValue value) => _tracker.isActive;
