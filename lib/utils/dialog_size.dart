import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// ダイアログの大きさの段階（2026-12-05）。
///
/// 全スタイルのテーマは、短い確認ダイアログが横長になるのを防ぐ為に`maxWidth: 400`を持つ。
/// 入力欄・フォーム・一覧のように内容が多いダイアログは、この値だと画面に余裕が有っても
/// 細い一列でスクロールになる。内容に応じて、[KeyboardAlertDialog.constraints]と
/// [GlassAlertDialog.constraints]へ[dialogConstraints]の値を渡して使う。
/// 向きではなく、実際に使える幅と高さで決める。
enum DialogSize {
  /// 短い確認・入力。従来どおり400。
  compact,

  /// 入力欄・一覧・フォーム。狭い画面はほぼ全幅、広い画面は最大720。
  form,

  /// 詳細・管理など、情報が多いもの。広い画面は最大960。
  wide,
}

/// 広い画面の境目。`home_screen.dart`の600と、`ai_integration_dialog`・
/// `call_bgm_sheet`の720〜760に合わせた値。
const double kDialogMediumWidth = 600;
const double kDialogWideWidth = 960;

/// 高さがこれ未満なら、横向きのスマホ等で、縦に積むと溢れやすい。
const double kDialogLowHeight = 480;

/// [AlertDialog]の既定の左右の余白（`insetPadding`）。
const double _kInsetHorizontal = 40;

/// 画面に合わせたダイアログの幅の上限。
double dialogMaxWidth(Size screen, DialogSize size) {
  final available = math.max(280.0, screen.width - _kInsetHorizontal * 2);
  final target = switch (size) {
    DialogSize.compact => 400.0,
    DialogSize.form => screen.width >= kDialogWideWidth ? 720.0 : 560.0,
    DialogSize.wide =>
      screen.width >= kDialogWideWidth
          ? 960.0
          : (screen.width >= kDialogMediumWidth ? 720.0 : 560.0),
  };
  return math.min(target, available);
}

/// [KeyboardAlertDialog.constraints]・[GlassAlertDialog.constraints]へ渡す制約。
/// 幅は固定せず、上限だけを決める（下限280は、入力欄付きで幅が揺れない為）。
BoxConstraints dialogConstraints(BuildContext context, DialogSize size) {
  final screen = MediaQuery.sizeOf(context);
  return BoxConstraints(minWidth: 280, maxWidth: dialogMaxWidth(screen, size));
}

/// 2列に並べてよい広さか。幅も高さも十分な時だけ。
bool dialogFitsTwoColumns(BuildContext context) {
  final screen = MediaQuery.sizeOf(context);
  return screen.width >= kDialogWideWidth && screen.height >= kDialogLowHeight;
}

/// 高さが低い（横向きのスマホ等）か。固定の高さをやめ、画面の高さに追従させる判断に使う。
bool dialogIsLow(BuildContext context) =>
    MediaQuery.sizeOf(context).height < kDialogLowHeight;

/// 固定の高さ[preferred]を、画面の高さに収まる値へ丸める。余白の分として96を引く。
double dialogHeightFor(BuildContext context, double preferred) {
  final available = MediaQuery.sizeOf(context).height - 96;
  return math.max(160.0, math.min(preferred, available));
}
