import 'package:flutter/widgets.dart';

/// Web以外では使わない（アプリはWebViewで開く）。
Widget yokochoIframe(Uri uri, {required VoidCallback onLoaded}) =>
    const SizedBox.shrink();
