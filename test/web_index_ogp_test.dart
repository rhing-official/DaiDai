import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // noteやSNSにリンクを貼った時のプレビュー。説明と画像が無いと、既定の文言「A new Flutter project.」になる。
  test('トップのindex.htmlに、説明と画像のOGPタグが有る', () {
    final html = File('web/index.html').readAsStringSync();
    expect(html, isNot(contains('A new Flutter project.')));
    for (final tag in [
      'property="og:title"',
      'property="og:description"',
      'property="og:image"',
      'name="twitter:card" content="summary_large_image"',
    ]) {
      expect(html, contains(tag));
    }
    expect(html, contains('https://daidai.rhing.jp/ogp.png'));
    expect(File('web/ogp.png').existsSync(), isTrue);
  });
}
