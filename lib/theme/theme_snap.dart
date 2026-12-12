import '../models/app_ui_style.dart';

/// 背景色だけを変えた時に、テーマの補間（既定200ms）を止めて、1回で切り替えるか。
///
/// 補間すると、元の色から中間の色を経て新しい色へ変わる。補間する面（`scaffoldBackgroundColor`・
/// `backdropFloorColor`）と、背景色を直接読んで即座に変わる面が混ざる。ブラウザ版のデバッグ版
/// では描画が重く、中間の色が1〜2コマ見えて、2段階に見える（2026-12-12、ユーザー報告。アプリ版は
/// 滑らかな1回に見えて、気付かれにくい）。
///
/// 止めるのは、UIスタイルが前回と同じで、背景（[background]）だけが違う時。スタイルの切り替えは、
/// 下地が透けて白く光るのを補間が隠すので（2026-12-03）、補間を残す。
/// [background]は、`==`で比べられる値（色の数値や、有効かどうかとの組）を渡す。劇画は劇画専用の
/// 背景色、それ以外は設定>背景の色を渡す。前回の値が無い最初のビルドは、止めない。
bool shouldSnapTheme({
  required AppUiStyle? previousStyle,
  required AppUiStyle style,
  required Object? previousBackground,
  required Object? background,
}) =>
    previousStyle != null &&
    previousStyle == style &&
    previousBackground != background;
