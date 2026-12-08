import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/utils/media_cache.dart';

/// 添付の写真は、枠を覆える大きさまで縮めて読み込む（2026-12-08）。
void main() {
  CoverResizeImage image(int w, int h) =>
      CoverResizeImage(const NetworkImage('x'), width: w, height: h);

  test('比率を保ったまま、枠を覆う最小の大きさにする', () {
    final t = image(140, 140).targetSize(4000, 3000);
    expect((t.width, t.height), (187, 140));
    final tall = image(140, 140).targetSize(3000, 4000);
    expect((tall.width, tall.height), (140, 187));
  });

  test('片方が0なら、もう片方で決める', () {
    final t = image(560, 0).targetSize(4000, 3000);
    expect((t.width, t.height), (560, 420));
  });

  test('枠より小さい画像は拡大しない', () {
    final t = image(560, 560).targetSize(200, 100);
    expect((t.width, t.height), (200, 100));
  });
}
