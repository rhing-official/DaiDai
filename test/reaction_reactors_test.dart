import 'package:daidai/utils/reaction_emoji.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const reactions = {
    'a': ['👍', '❤️'],
    'b': ['👍'],
    'c': <String>[],
  };

  test('その絵文字を付けた住人だけを返す', () {
    expect(reactorsOf(reactions, '👍'), ['a', 'b']);
    expect(reactorsOf(reactions, '❤️'), ['a']);
  });

  test('誰も付けていない絵文字は空', () {
    expect(reactorsOf(reactions, '😂'), isEmpty);
  });
}
