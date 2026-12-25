import 'package:flutter/material.dart';

import '../widgets/vertical_edge_fade.dart';

/// アプリ全体のスクロールの挙動（2026-11-27、ユーザー指示）。上下のスクロールで、上限・下限を
/// 越えて動かせないようにする。iOS・macOSの跳ね返り（バウンス）は`ClampingScrollPhysics`で止め、
/// Androidの端の伸び・光りの表示は、縦方向では出さない。横方向の表示は従来のまま
/// （一対⇄広場の横スワイプは`talks_tab.dart`の`_NoHorizontalOverscroll`が別に消している）。
/// 画面ごとに`physics`を指定している所は、その指定が優先される。
/// Web・デスクトップで自動で付くスクロールバーは、出さない（2026-12-04、ユーザー指示）。
/// 画面が`Scrollbar`を明示して置いている所（通話のBGMのアルバム列、ノートのキャンバス）は、
/// そのまま出る。
class NoVerticalOverscrollBehavior extends MaterialScrollBehavior {
  const NoVerticalOverscrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    // 縦は、端の光る表示の代わりに、続きの有る側を滲ませる（2026-12-25、全ての一覧）。
    if (axisDirectionToAxis(details.direction) == Axis.vertical) {
      return VerticalEdgeFade(child: child);
    }
    return super.buildOverscrollIndicator(context, child, details);
  }
}
