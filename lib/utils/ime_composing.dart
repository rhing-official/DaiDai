/// IMEで変換中かを調べる（2026-12-07）。変換を確定するEnterで、送信などの操作をしない為。
/// Webは、ブラウザの変換のイベントを見る。それ以外は、入力欄の`composing`の範囲を見る。
library;

export 'ime_composing_stub.dart'
    if (dart.library.js_interop) 'ime_composing_web.dart';
