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

  // 粒子は、横丁の部品の背面（WebViewの背面のFlutterの層）に描く。ページの背景が不透明だと、粒子が
  // 隠れて見えない。この不具合は再発した（2026-12-06）ので、規則を外したらテストが落ちるようにする。
  test('横丁へ差し込むCSSは、ページの背景を透明にする（背面の粒子を見せる為）', () {
    final css = yokochoTransparentPageCssForTest();
    expect(css, contains('html,body{'));
    expect(css, contains('background:transparent!important'));
  });

  test('アクセントカラーは、透明度を捨てたRRGGBBで、横丁へ渡す', () {
    expect(yokochoAccentHex(const Color(0xCCF08567)), 'f08567');
    expect(yokochoAccentHex(const Color(0xFF2563EB)), '2563eb');
  });
}
