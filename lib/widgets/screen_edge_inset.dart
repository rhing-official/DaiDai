import 'package:flutter/widgets.dart';

/// アプリ全体で共通の、画面の左右の余白（2026-12-10、ユーザー指示）。
///
/// 文字・ボタン・一覧・カードなど、読み取りと操作の対象は、画面の左右の端からこの値より
/// 外には出さない。背景・粒子、画像・動画の拡大表示、通話の映像、端の滲みは、端いっぱいの
/// まま残す（[EdgeToEdge]で、外周の余白を打ち消す）。
///
/// 2026-12-13、ユーザー指示で、12から0へ変えた。「メニューチップの外側の余白が気になる」ため、
/// 全画面の左右の余白を無くした。**元へ戻す時は、この値を12にするだけで足りる**。包む部品
/// （[ScreenEdgeInset]・[EdgeToEdge]）、ホームと[ChipNavShell]の統合は、値に従って動く。
const double kScreenEdgeInset = 0;

/// 画面の外周の余白（[kScreenEdgeInset]）を、左右に付ける。`MaterialApp.builder`で、
/// 画面の本体だけを包む。背景の層は、この外側に有るので、端まで描かれる。
class ScreenEdgeInset extends StatelessWidget {
  const ScreenEdgeInset({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: kScreenEdgeInset),
    child: child,
  );
}

/// [ScreenEdgeInset]の内側で、外周の余白を打ち消し、子を画面の端いっぱいまで広げる。
/// 背景・映像・拡大表示・端の滲みなど、端いっぱいが正当な部品を囲む。
class EdgeToEdge extends StatelessWidget {
  const EdgeToEdge({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (!constraints.hasBoundedWidth) return child;
      final width = constraints.maxWidth + kScreenEdgeInset * 2;
      return OverflowBox(
        minWidth: width,
        maxWidth: width,
        minHeight: constraints.minHeight,
        maxHeight: constraints.maxHeight,
        child: child,
      );
    },
  );
}
