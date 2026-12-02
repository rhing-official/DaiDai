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
}
