import 'package:flutter/material.dart';

/// ペインの間の縦の区切り線（2026-12-02）。つかみ代の幅[width]の中央に、1本の線を引く。
/// 寄合一覧とメッセージ画面の間の区切り（`SplitDivider`）と、看板のカードを開いた時の、列と
/// メッセージ画面の間の区切りで、同じ部品を使う。
///
/// 線の太さは1px（論理）。**線の位置が画素の境に乗るかで、見え方が変わる**。この箱の左端が
/// 整数の位置に有れば、線は、半画素ずれて描かれ、2画素にまたがって、薄い灰色に見える。左端が
/// 半端な位置に有ると、線は画素に揃い、くっきりした白に見える。区切りの左右の余白を決める時は、
/// 他の区切りと同じ（箱の左端が整数）になるようにする。
class PaneDividerBox extends StatelessWidget {
  const PaneDividerBox({this.width = kPaneDividerWidth, super.key});

  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: const Center(child: VerticalDivider(width: 1)),
    );
  }
}

/// [PaneDividerBox]の既定の幅（`kIconSplitHandleWidth`と同じ）。
const double kPaneDividerWidth = 14.0;
