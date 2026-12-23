import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Androidの3ボタンナビゲーションの下へ、画面が入り込まないようにする（2026-12-07）。
///
/// Androidは画面を端まで描くので、下端のプルダウンや一覧がボタンの下に隠れ、押せなかった。
/// 3ボタンの時だけ、ボタンの高さの分、下を空ける。ジェスチャーナビゲーションは、左右の端に
/// 戻る操作の範囲（`systemGestureInsets`）を持つので、それで見分けて、何もしない。
/// 中の部品には、下の余白が無いものとして伝える。キーボードの高さも、空けた分を引く。
class AndroidNavBarInset extends StatelessWidget {
  const AndroidNavBarInset({required this.child, super.key});

  final Widget child;

  /// この下で空けている高さ（3ボタンでなければ0）。`MediaQuery`を通さないOSの生の値
  /// （キーボードの動きの途中の高さ）を使う部品は、この分を引く。
  static double of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_AndroidNavBarInsetScope>()
          ?.inset ??
      0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final gestures = media.systemGestureInsets;
    final threeButtons =
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        gestures.left == 0 &&
        gestures.right == 0;
    final inset = threeButtons ? media.viewPadding.bottom : 0.0;
    // 有無で木の形を変えない（下の画面の状態が作り直されないように）。
    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: MediaQuery(
        data: inset == 0
            ? media
            : media.copyWith(
                size: Size(media.size.width, media.size.height - inset),
                padding: media.padding.copyWith(bottom: 0),
                viewPadding: media.viewPadding.copyWith(bottom: 0),
                viewInsets: media.viewInsets.copyWith(
                  bottom: math.max(0, media.viewInsets.bottom - inset),
                ),
              ),
        child: _AndroidNavBarInsetScope(inset: inset, child: child),
      ),
    );
  }
}

class _AndroidNavBarInsetScope extends InheritedWidget {
  const _AndroidNavBarInsetScope({required this.inset, required super.child});

  final double inset;

  @override
  bool updateShouldNotify(_AndroidNavBarInsetScope oldWidget) =>
      oldWidget.inset != inset;
}
