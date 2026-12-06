import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

final _registered = <String>{};
var _seq = 0;
final _viewIds = <String, String>{};

/// [uri]を開くiframe。同じ[uri]には同じ部品を使い回す。ドメインが違う為、中へ
/// CSS・JSは差し込めない（背景色の同期・横スワイプ・画面遷移の動きは効かない）。
Widget yokochoIframe(Uri uri, {required VoidCallback onLoaded}) {
  final key = uri.toString();
  // 背面の粒子を見せる為、横丁のページの背景は透明（サイト側の`html[data-embed]`）。iframeの中と外で
  // `color-scheme`が違うと、ブラウザが透明にせず不透明な下地を敷く。外（このページ）を、中と同じにする。
  final theme = uri.queryParameters['theme'];
  if (theme == 'dark' || theme == 'light') {
    (web.document.documentElement as web.HTMLElement?)?.style.setProperty(
      'color-scheme',
      theme!,
    );
  }
  final viewType = _viewIds.putIfAbsent(key, () => 'yokocho-iframe-${_seq++}');
  if (_registered.add(viewType)) {
    ui_web.platformViewRegistry.registerViewFactory(viewType, (int _) {
      final frame = web.HTMLIFrameElement()
        ..src = key
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%';
      frame.addEventListener('load', ((web.Event _) => onLoaded()).toJS);
      return frame;
    });
  }
  return HtmlElementView(viewType: viewType);
}
