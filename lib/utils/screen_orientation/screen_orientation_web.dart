import 'package:web/web.dart' as web;

bool get isPortraitScreen => web.window.innerHeight > web.window.innerWidth;

bool get hasMultiTouch => web.window.navigator.maxTouchPoints > 1;
