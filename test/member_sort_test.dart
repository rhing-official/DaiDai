import 'package:daidai/utils/member_sort.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('アルファベット、ひらがな、カタカナ、漢字、その他の順に並ぶ', () {
    final names = ['山田', 'ミキ', 'あい', 'bob', '123', 'Alice', 'さくら'];
    names.sort(compareMemberName);
    expect(names, ['Alice', 'bob', 'あい', 'さくら', 'ミキ', '山田', '123']);
  });
  test('アルファベットは大文字小文字を区別せずに並ぶ', () {
    final names = ['b', 'A', 'a', 'B'];
    names.sort(compareMemberName);
    expect(names.map((e) => e.toLowerCase()).toList(), ['a', 'a', 'b', 'b']);
  });
}
