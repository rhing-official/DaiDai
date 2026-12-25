import 'dart:convert';

import 'package:daidai/features/yokocho/yokocho_webview_tab.dart';
import 'package:daidai/utils/yokocho.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('購入済みのページは、横丁のトップではない', () {
    expect(kYokochoOwnedUrl, 'https://rhing.jp/daidai-yokocho/owned');
    expect(isYokochoTopUri(Uri.parse('$kYokochoOwnedUrl?embed=1')), isFalse);
  });

  test('「ぺったんと意匠を管理」の行き先', () {
    OwnedManageAction act(bool tab, bool chip, bool links) => ownedManageAction(
      tabAvailable: tab,
      chipEnabled: chip,
      linksAllowed: links,
    );
    expect(act(true, true, false), OwnedManageAction.tab);
    expect(act(true, false, true), OwnedManageAction.browser);
    expect(act(false, true, true), OwnedManageAction.browser);
    expect(act(true, false, false), OwnedManageAction.showChipNotice);
  });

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

  // アプリが最初に開く横丁のURLには、embed・platform・theme・bg・accentが付く（2026-12-06）。
  // bg・accentの追加で、トップと判定されず、横スワイプが動かなくなった。
  test('アプリが付けるクエリ（bg・accentを含む）が付いていても、トップになる', () {
    bool top(String url) => isYokochoTopUri(Uri.parse(url));
    const base = 'https://rhing.jp/daidai-yokocho';
    const app = 'embed=1&platform=android&theme=dark&bg=121212&accent=3d2ee0';
    expect(top('$base?$app'), isTrue);
    expect(top('$base?$app&kind=design'), isTrue);
    expect(top('$base?$app#token=abc'), isTrue);
    expect(top('$base?$app&q=cat'), isFalse);
    expect(top('$base?$app&sort=new'), isFalse);
    expect(top('$base/abc123?$app'), isFalse);
  });

  test('差し込みJSの許可キーは、Dartの集合と同じで、アプリが付ける全てのキーを含む', () {
    final js = (jsonDecode(yokochoTopQueryKeysJs()) as List).cast<String>();
    expect(js.toSet(), kYokochoAppQueryKeys);
    for (final key in ['embed', 'platform', 'theme', 'bg', 'accent', 'kind']) {
      expect(js, contains(key));
    }
  });

  // `onaccent`を足した時に一覧への追加が漏れ、横スワイプが動かなくなった（2026-12-23）。
  // アプリが実際に組み立てるクエリから確かめる。
  test('アプリが組み立てるクエリのキーは、全て許可キーに入っている', () {
    final query = yokochoEmbedQuery(
      platform: 'android',
      dark: true,
      bg: '121212',
      accent: 'ff0000',
      onAccent: 'ffffff',
    );
    expect(query, contains('onaccent'));
    expect(kYokochoAppQueryKeys, containsAll(query.keys));
    final uri = Uri.parse(kYokochoUrl).replace(queryParameters: query);
    expect(isYokochoTopUri(uri), isTrue);
  });
}
