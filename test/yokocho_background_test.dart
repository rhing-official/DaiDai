import 'package:daidai/features/yokocho/yokocho_webview_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('画面の塗りが不透明なら、その色を横丁へ写す', () {
    final theme = ThemeData(
      colorScheme: const ColorScheme.light(surface: Color(0xFF123456)),
      scaffoldBackgroundColor: const Color(0xFFF1F1F4),
    );
    expect(yokochoBackgroundColor(theme), const Color(0xFFF1F1F4));
  });

  test('画面の塗りが透明（チョーク・背景画像の意匠）なら、surfaceを横丁へ写す', () {
    final theme = ThemeData(
      colorScheme: const ColorScheme.dark(surface: Color(0xFF223322)),
      scaffoldBackgroundColor: Colors.transparent,
    );
    expect(yokochoBackgroundColor(theme), const Color(0xFF223322));
  });
}
