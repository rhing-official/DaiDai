import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/features/yokocho/yokocho_webview_tab.dart';
import 'package:daidai/widgets/nav_chip.dart';

void main() {
  test('縦画面は、メニューチップの帯の高さをページの末尾に空ける', () {
    expect(yokochoBottomInset(390), kNavChipSize + kNavChipMargin * 2);
    expect(yokochoBottomInset(1200), 0);
  });

  test('差し込みのCSSが、ページの末尾に余白を取る', () {
    expect(
      yokochoInjectedCssForTest(),
      contains('padding-bottom:var(--embed-bottom-inset,0px)'),
    );
  });

  test('差し込みのCSSが、ページの下端を透明へ滲ませるマスクを持つ', () {
    final css = yokochoInjectedCssForTest();
    expect(css, contains('mask-image:linear-gradient'));
    expect(css, contains('--daidai-fade-a'));
    expect(css, contains('--daidai-fade-b'));
    // 上端も、他のタブと同じく透明から始まる。
    expect(css, contains('--daidai-fade-t0'));
    expect(css, contains('--daidai-fade-t1'));
  });
}
