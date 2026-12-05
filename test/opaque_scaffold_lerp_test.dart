import 'package:daidai/theme/backdrop_base.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// UIスタイルの切り替えで、画面の下の背景層が透けて、白が見えないこと（2026-12-05）。
// チョークや意匠の画像など、背景の層が有るスタイルは、画面の塗りの透明度が0になる
// （main.dartの`transparentScaffold`）。そこから不透明のスタイルへ補間する間、
// `opaqueScaffoldBackground`が半透明になると、下の白い地が見える。
void main() {
  ThemeData transparent(Color c) =>
      ThemeData(scaffoldBackgroundColor: c.withValues(alpha: 0));
  ThemeData opaque(Color c) => ThemeData(scaffoldBackgroundColor: c);

  test('背景層が有る（透明）→不透明の補間の間、下地は常に不透明', () {
    final from = transparent(const Color(0xFF2B3A2F));
    final to = opaque(const Color(0xFFF2F2F7));
    for (var i = 0; i <= 10; i++) {
      final t = ThemeData.lerp(from, to, i / 10);
      expect(t.backdropFloorColor.a, 1.0, reason: 't=${i / 10}で下地が透ける');
    }
  });

  test('不透明→背景層が有る（透明）の補間でも、下地は常に不透明', () {
    final from = opaque(const Color(0xFFF2F2F7));
    final to = transparent(const Color(0xFF2B3A2F));
    for (var i = 0; i <= 10; i++) {
      final t = ThemeData.lerp(from, to, i / 10);
      expect(t.backdropFloorColor.a, 1.0, reason: 't=${i / 10}で下地が透ける');
    }
  });
}
