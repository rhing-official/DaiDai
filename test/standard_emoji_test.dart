import 'dart:io';

import 'package:daidai/models/group_emoji.dart';
import 'package:daidai/models/standard_emoji.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('標準の絵文字の名前は全て有効で、重複しない', () {
    final names = <String>{};
    for (final e in kStandardEmojis) {
      expect(isValidEmojiName(e.name), isTrue, reason: e.name);
      expect(names.add(e.name.toLowerCase()), isTrue, reason: '重複 ${e.name}');
    }
    expect(kStandardEmojis.length, greaterThan(100));
  });

  test('標準の絵文字の画像が、全て同梱されている', () {
    for (final e in kStandardEmojis) {
      expect(
        File(builtinEmojiAsset(e.path)).existsSync(),
        isTrue,
        reason: e.path,
      );
    }
    expect(File('assets/twemoji/LICENSE-GRAPHICS.txt').existsSync(), isTrue);
  });

  test('同梱のパスだけを、同梱と判定する', () {
    expect(isBuiltinEmojiPath(kStandardEmojis.first.path), isTrue);
    expect(isBuiltinEmojiPath('groupEmojis/g/a.webp'), isFalse);
  });
}
