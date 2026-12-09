import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// 寄合一覧が有る語らいと無い語らいを切り替える時の動きの部品（コンピューターの左右分割）。
///
/// メッセージ画面の幅は、動きの間は変えない（2026-12-09、ユーザー指示）。以前は毎コマ幅を
/// 変えていた為、表示中のメッセージを毎コマ並べ直して重かった。広い方の幅のまま滑らせ、
/// はみ出す右側は、外側のクリップで隠す。左端は寄合一覧の端に付いて動くので、名前の行も
/// 一緒に動く。どの部品も、木の形は変えない（チャット本体の状態を保つ為）。

/// 出現の曲線。寄合一覧と検索欄で共通にする。
double roomEntryProgress(double value) => Curves.easeOutCubic.transform(value);

/// 収納の曲線。寄合一覧と検索欄で共通にする。
double roomExitProgress(double value) => Curves.easeInCubic.transform(value);

/// 浮いた検索欄の幅。寄合一覧と同じアニメーションの値と曲線で決めて、速度を揃える。
/// [animation]がnullなら動いていないので、[wide]に応じた幅にする。動いている時は、
/// [entering]なら伸び、そうでなければ縮む。
class RoomSlideSearchBox extends StatelessWidget {
  const RoomSlideSearchBox({
    super.key,
    required this.animation,
    required this.narrowWidth,
    required this.wideWidth,
    required this.wide,
    required this.entering,
    required this.child,
  });

  final Animation<double>? animation;
  final double narrowWidth;
  final double wideWidth;
  final bool wide;
  final bool entering;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation ?? kAlwaysCompleteAnimation,
      builder: (context, child) {
        final value = animation?.value;
        final double width;
        if (value == null) {
          width = wide ? wideWidth : narrowWidth;
        } else {
          final expanded = entering
              ? roomEntryProgress(value)
              : 1 - roomExitProgress(value);
          width = lerpDouble(narrowWidth, wideWidth, expanded)!;
        }
        return SizedBox(width: width, child: child);
      },
      child: child,
    );
  }
}

/// 寄合一覧が、左からスライドして現れる（[animation]が0→1）。無ければ、そのまま。
/// 一覧の幅は最初から確保し、位置だけを動かす。
class RoomPaneEntry extends StatelessWidget {
  const RoomPaneEntry({
    super.key,
    required this.animation,
    required this.child,
  });

  final Animation<double>? animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation ?? kAlwaysCompleteAnimation,
      builder: (context, child) {
        final t = roomEntryProgress(
          (animation ?? kAlwaysCompleteAnimation).value,
        );
        return ClipRect(
          child: FractionalTranslation(
            translation: Offset(-(1 - t), 0),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// 寄合一覧が現れる間、区切り線を一覧の端に合わせて動かす。[shift]は寄合一覧の幅。
class RoomEntryShift extends StatelessWidget {
  const RoomEntryShift({
    super.key,
    required this.animation,
    required this.shift,
    required this.child,
  });

  final Animation<double>? animation;
  final double shift;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation ?? kAlwaysCompleteAnimation,
      builder: (context, child) {
        final t = roomEntryProgress(
          (animation ?? kAlwaysCompleteAnimation).value,
        );
        return Transform.translate(
          offset: Offset(-shift * (1 - t), 0),
          child: child,
        );
      },
      child: child,
    );
  }
}

/// 寄合一覧が現れる間のメッセージ画面。寄合一覧が無い時の広い幅（今の幅＋[shift]）の
/// まま滑らせ、動き終わりに1回だけ狭い幅へ並べ直す。左右分割の左から右の並びだけで使う。
class RoomEntryChat extends StatelessWidget {
  const RoomEntryChat({
    super.key,
    required this.animation,
    required this.shift,
    required this.child,
  });

  final Animation<double>? animation;
  final double shift;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final extra = animation == null ? 0.0 : shift;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth + extra;
        return OverflowBox(
          alignment: Alignment.centerLeft,
          minWidth: width,
          maxWidth: width,
          child: RoomEntryShift(
            animation: animation,
            shift: extra,
            child: child,
          ),
        );
      },
    );
  }
}

/// 前の語らいの寄合一覧が左へ消える間、新しい語らいのメッセージ画面の左端を、一覧の端に
/// 合わせて動かす（2026-12-08、看板の収納と同じ）。幅は最初から最後の幅で、位置だけを
/// 動かす。[animation]がnullなら何もしない。
class RoomPaneFollow extends StatelessWidget {
  const RoomPaneFollow({
    super.key,
    required this.animation,
    required this.slotWidth,
    required this.child,
  });

  final Animation<double>? animation;
  final double slotWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // 木の形を変えない（状態を保つ）為、常に包む。
    return AnimatedBuilder(
      animation: animation ?? kAlwaysCompleteAnimation,
      builder: (context, child) {
        final t = roomExitProgress(
          (animation ?? kAlwaysCompleteAnimation).value,
        );
        return Transform.translate(
          offset: Offset(slotWidth * (1 - t), 0),
          child: child,
        );
      },
      child: child,
    );
  }
}
