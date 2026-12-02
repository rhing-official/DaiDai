import 'dart:io';

import 'package:daidai/models/emoji_catalog.dart';
import 'package:daidai/models/group_emoji.dart';
import 'package:daidai/models/standard_emoji.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('全絵文字のコードは有効で、重複しない', () {
    final names = <String>{};
    for (final e in kEmojiCatalog) {
      expect(isValidEmojiName(e.code), isTrue, reason: e.code);
      expect(names.add(e.code), isTrue, reason: '重複 ${e.code}');
      if (e.hasTones) {
        expect(e.tonePaths.length, 5, reason: e.code);
        for (var t = 1; t <= 5; t++) {
          expect(isValidEmojiName(e.toneCode(t)), isTrue, reason: e.code);
          expect(names.add(e.toneCode(t)), isTrue, reason: e.toneCode(t));
        }
      }
    }
    expect(kEmojiCatalog.length, greaterThan(1800));
  });

  test('カタログの画像が、全て同梱されている', () {
    for (final e in kEmojiCatalog) {
      for (final p in [e.path, ...e.tonePaths]) {
        expect(File(builtinEmojiAsset(p)).existsSync(), isTrue, reason: p);
      }
    }
  });

  test('9つのグループ全てに絵文字が有る', () {
    for (final g in EmojiGroup.values) {
      expect(kEmojiByGroup[g]!, isNotEmpty, reason: g.name);
    }
  });

  test('過去の日本語の別名が、全て引ける', () {
    for (final e in kStandardEmojis) {
      expect(kStandardEmojiPaths[e.name], e.path, reason: e.name);
    }
    expect(kStandardEmojiPaths['grinning_face'], isNotNull);
  });

  test('日本語・英語・フランス語・キーワードで検索できる', () {
    List<String> codes(String q) => [
      for (final e in searchEmojiCatalog(q)) e.code,
    ];
    expect(codes('ねこ'), contains('cat_face'));
    expect(codes('cat'), contains('cat_face'));
    expect(codes('chat'), contains('cat_face'));
    expect(codes('にっこり'), contains('grinning_face'));
    expect(codes('ニッコリ'), contains('grinning_face'));
    expect(searchEmojiCatalog('zzzzqqqq'), isEmpty);
  });

  test('肌色を持つ絵文字は、肌色のコードで引ける', () {
    final wave = kEmojiCatalog.firstWhere((e) => e.code == 'waving_hand');
    expect(wave.hasTones, isTrue);
    expect(kStandardEmojiPaths[wave.toneCode(3)], wave.tonePaths[2]);
    expect(kEmojiByPath[wave.tonePaths[2]], wave);
  });
}
