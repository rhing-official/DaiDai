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

  // 粒子は、iOS・Androidとも、ページの中に描く（2026-12-06）。Androidで、WebViewの背面のFlutterの層に
  // 描く作りは、実機で透明が効かず、見えなかった。
  test('粒子は、iOS・Androidとも、ページの中に描く', () {
    expect(yokochoDrawsParticlesInPage(TargetPlatform.iOS), isTrue);
    expect(yokochoDrawsParticlesInPage(TargetPlatform.android), isTrue);
    expect(yokochoDrawsParticlesInPage(TargetPlatform.linux), isFalse);
  });

  test('粒子のJSは、bodyが無い読み込みの始めは、DOMContentLoadedまで待って始める', () {
    final js = yokochoParticlesJsForTest();
    expect(js, contains('DOMContentLoaded'));
    expect(js, contains('if(document.body)start();'));
    // 何度差し込んでも、動かすのは1組だけ。
    expect(js, contains('window.__daidaiPRun'));
  });

  test('アクセントカラーは、透明度を捨てたRRGGBBで、横丁へ渡す', () {
    expect(yokochoAccentHex(const Color(0xCCF08567)), 'f08567');
    expect(yokochoAccentHex(const Color(0xFF2563EB)), '2563eb');
  });
}
