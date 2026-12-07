import 'package:daidai/utils/download_file_name.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('画像と動画だけを写真へ入れる', () {
    expect(galleryKindOf('a.JPG'), GalleryKind.image);
    expect(galleryKindOf('a.mov'), GalleryKind.video);
    expect(galleryKindOf('a.pdf'), isNull);
    expect(galleryKindOf('a'), isNull);
  });

  test('パスに使えない文字を除く', () {
    expect(safeFileName('../a/b:c.png'), '_a_b_c.png');
    expect(safeFileName('  '), 'file');
  });

  test('同じ名前が有れば番号を付ける', () {
    final taken = {'/d/a.png', '/d/a (1).png'};
    expect(uniqueFilePath('/d', 'a.png', taken.contains), '/d/a (2).png');
    expect(uniqueFilePath('/d', 'b', taken.contains), '/d/b');
  });
}
