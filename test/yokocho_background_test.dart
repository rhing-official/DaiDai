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

  // 透明なページ越しに、アプリの背景の粒子を見せる（2026-12-07）。ページ内に別の粒子を描くと、
  // チップの帯の裏の粒子と動きが揃わない。
  test('差し込むCSSは、ページの背景を透明にする', () {
    expect(
      yokochoInjectedCssForTest(),
      contains('html,body{background:transparent!important}'),
    );
  });

  test('アクセントカラーは、透明度を捨てたRRGGBBで、横丁へ渡す', () {
    expect(yokochoAccentHex(const Color(0xCCF08567)), 'f08567');
    expect(yokochoAccentHex(const Color(0xFF2563EB)), '2563eb');
    expect(yokochoOnAccentHex(null), isNull);
    expect(yokochoOnAccentHex(const Color(0xFFEFEFF1)), 'efeff1');
  });
}
