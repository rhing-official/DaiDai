import 'package:flutter/material.dart';

/// 背景の粒子を出している間、画面の塗り（`scaffoldBackgroundColor`）は透明になる
/// （後ろの粒子を見せる為、2026-12-02）。そのままでは、画面の塗りの色を読んで不透明な面を作る
/// 部品（選択中のチップの色・詳細画面の裏打ち・メッセージ画面の滲み等）が、透けてしまう。
/// 本来の（不透明な）画面の塗りを、ここに持つ。
class BackdropBase extends ThemeExtension<BackdropBase> {
  const BackdropBase(this.color);

  final Color color;

  @override
  BackdropBase copyWith({Color? color}) => BackdropBase(color ?? this.color);

  @override
  BackdropBase lerp(ThemeExtension<BackdropBase>? other, double t) =>
      other is BackdropBase
      ? BackdropBase(Color.lerp(color, other.color, t)!)
      : this;
}

/// 本来の画面の塗りの色。粒子で透明にしていなければ、`scaffoldBackgroundColor`そのもの。
extension OpaqueScaffoldColor on ThemeData {
  Color get opaqueScaffoldBackground =>
      extension<BackdropBase>()?.color ?? scaffoldBackgroundColor;

  /// 画面の一番下に敷く下地の色。背景の層（チョークの粉・意匠の画像）が有るスタイルは、画面の塗りの
  /// 透明度が0で、不透明なスタイルへ切り替える間、テーマの補間で透明度が0から1へ動く。そのまま
  /// 下地に使うと、途中で下地が透けて、後ろの白い地が一瞬見える（2026-12-05）。色だけ補間に従い、
  /// 透明度は常に1にする。他の部品が使う[opaqueScaffoldBackground]は変えない（チョークの粉を
  /// 隠さない為）。
  Color get backdropFloorColor => opaqueScaffoldBackground.withValues(alpha: 1);
}

/// ペイン全体（アイコンの列・寄合一覧など、ブロックを並べる面）の塗りの色。背景の層（粒子・意匠・
/// チョークの粉）が有って画面の塗りが透明な間は、ブロックの周りの余白にも背景が見えるよう、透明にする。
/// 層が無ければ、従来どおり面の色（`colorScheme.surface`）。ブロック自身の塗りは、各部品が別に持つので、
/// 透けない（2026-12-03）。
extension PaneFillColor on ThemeData {
  Color get paneFillColor =>
      scaffoldBackgroundColor.a < 1 ? Colors.transparent : colorScheme.surface;
}
