import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/widgets/ime_highlight_controller.dart';

void main() {
  /// [text]を入れた入力欄で、[start]から[end]までを削除した後の値。
  TextEditingValue delete(String text, int start, int end) {
    final c = ImeHighlightController()
      ..customEmojis = {'ねこ': 'a.webp', 'aa': 'b.webp'};
    c.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: end),
    );
    c.value = TextEditingValue(
      text: text.replaceRange(start, end, ''),
      selection: TextSelection.collapsed(offset: start),
    );
    return c.value;
  }

  void expectValue(TextEditingValue v, String text, int cursor) {
    expect(v.text, text);
    expect(v.selection, TextSelection.collapsed(offset: cursor));
  }

  test('末尾の削除で、絵文字ごと消える', () {
    expectValue(delete('あ:ねこ:い', 4, 5), 'あい', 1);
  });

  test('前方削除と、一部の範囲の削除でも、絵文字ごと消える', () {
    expectValue(delete('あ:ねこ:い', 1, 2), 'あい', 1);
    expectValue(delete('あ:ねこ:い', 3, 6), 'あ', 1);
  });

  test('同じ絵文字が並んでいても、消した側だけが消える', () {
    expectValue(delete(':aa::aa:', 3, 4), ':aa:', 0);
    expectValue(delete(':aa::aa:', 7, 8), ':aa:', 4);
  });

  test('絵文字の外と、未登録の名前は、1文字ずつ消える', () {
    expectValue(delete('あ:ねこ: ', 5, 6), 'あ:ねこ:', 5);
    expectValue(delete(':ない:', 3, 4), ':ない', 3);
  });
}
