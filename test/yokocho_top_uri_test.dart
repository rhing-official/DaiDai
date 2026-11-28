import 'package:daidai/utils/yokocho.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('絞り込み無しのトップの一覧だけが、トップになる', () {
    bool top(String url) => isYokochoTopUri(Uri.parse(url));
    const base = 'https://rhing.jp/daidai-yokocho';
    expect(top(base), isTrue);
    expect(top('$base/'), isTrue);
    expect(top('$base?embed=1&platform=android&theme=dark'), isTrue);
    expect(top('$base?embed=1#token=abc'), isTrue);
    expect(top('$base?embed=1&kind=design'), isTrue);
    expect(top('$base?q=cat'), isFalse);
    expect(top('$base?embed=1&sort=new'), isFalse);
    expect(top('$base/abc123'), isFalse);
    expect(top('$base/cart'), isFalse);
    expect(top('$base/favorites?embed=1'), isFalse);
  });
}
