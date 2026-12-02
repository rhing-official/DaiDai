/// Web版の横丁タブが使う、横丁のiframe（2026-12-02）。`package:web`はWeb以外では
/// コンパイルできない為、条件付きexportでWeb版／何もしないstub版を切り替える
/// （`lib/utils/page_exit/page_exit.dart`と同じ作り）。
///
/// 提供するAPI:
/// - `Widget yokochoIframe(Uri uri, {required VoidCallback onLoaded})`
library;

export 'yokocho_iframe_stub.dart'
    if (dart.library.js_interop) 'yokocho_iframe_web.dart';
