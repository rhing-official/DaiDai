import 'package:daidai/widgets/linkified_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('絵文字ちょうど1個は真（ZWJ・肌の色・旗・キーキャップ・前後の空白を含む）', () {
    for (final s in [
      '😀',
      '👍🏽',
      '👨‍👩‍👧',
      '🇯🇵',
      '1️⃣',
      '😀 ',
      '\n😀\n',
      '❤️',
    ]) {
      expect(isSingleEmoji(s), isTrue, reason: s);
    }
  });

  test('2個以上・文字が混じる・絵文字でない記号・空は偽', () {
    for (final s in [
      '😀😀',
      'a😀',
      '😀a',
      'hello',
      '©',
      '☺',
      '',
      '  ',
      '😀 😀',
    ]) {
      expect(isSingleEmoji(s), isFalse, reason: '"$s"');
    }
  });
}
