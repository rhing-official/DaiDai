import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 画面上部のOSの表示（電池残量・時刻・通知）の色を、背景の明るさから決める
/// （2026-12-01）。明るい背景なら黒い文字、暗い背景なら白い文字。
/// `AppBar`は未指定だと自分の背景色から決めるため、背景を透明にしているメッセージ画面では
/// 暗いと誤判定して白い文字になり、画面を閉じても残っていた。
SystemUiOverlayStyle systemOverlayStyleForBackground(Color background) {
  final dark =
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
    // iOSは、背景の明るさを指定する（文字色の向きは逆）。
    statusBarBrightness: dark ? Brightness.dark : Brightness.light,
  );
}

/// 今のテーマの面の色（カスタムの背景色・各スタイルの背景に追従する）から決める。
SystemUiOverlayStyle systemOverlayStyleOf(BuildContext context) =>
    systemOverlayStyleForBackground(Theme.of(context).colorScheme.surface);
