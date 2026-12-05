import 'package:daidai/utils/media_cache.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('アプリ版はディスクキャッシュのプロバイダーを返し、URLを取り出せる', () {
    final provider = cachedNetworkImage('https://example.com/a.png');
    expect(provider, isA<CachedNetworkImageProvider>());
    expect(imageProviderUrl(provider), 'https://example.com/a.png');
  });

  test('同じURLのプロバイダーは等しい', () {
    expect(
      const CachedNetworkImageProvider('https://example.com/a.png'),
      const CachedNetworkImageProvider('https://example.com/a.png'),
    );
  });

  test('NetworkImageからもURLを取り出せる', () {
    expect(
      imageProviderUrl(const NetworkImage('https://e.com/b')),
      'https://e.com/b',
    );
  });
}
