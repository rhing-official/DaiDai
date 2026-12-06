import 'package:daidai/features/yokocho/yokocho_webview_tab.dart';
import 'package:flutter_test/flutter_test.dart';

// 横丁の右上のバー（お気に入り・カート・アカウント）は、サイトが全ページ共通のメニューを`embed-hide`で
// 包んだ為、埋め込みで消えた（2026-12-06）。差し込みCSSで、表示へ戻し、翻訳される`aria-label`に
// 頼らず選ぶ。
void main() {
  final css = yokochoInjectedCssForTest();

  test('バーを含む`embed-hide`の包みだけ、埋め込みでも表示へ戻す', () {
    expect(
      css,
      contains(
        'html[data-embed] .embed-hide:has(#account-chips-slot)'
        '{display:block!important}',
      ),
    );
  });

  test('バーは、翻訳されるaria-labelではなく、#account-chips-slotで選ぶ', () {
    expect(css, isNot(contains('aria-label')));
    expect(css, contains('nav:has(>#account-chips-slot)'));
  });
}
