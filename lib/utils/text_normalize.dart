/// カタカナ→ひらがな変換＋大文字小文字統一。「ありがとう」と「アリガトウ」、
/// "OK"と"ok"のような表記ゆれを部分一致の対象として吸収する為の簡易正規化
/// （元は`sticker_suggestion.dart`の私有関数を共通化したもの）。
String normalizeForMatch(String input) {
  final buffer = StringBuffer();
  for (final rune in input.toLowerCase().runes) {
    // カタカナ（ァ-ヶ、0x30A1-0x30F6）は+0x60した位置に対応するひらがな
    // （ぁ-ゖ、0x3041-0x3096）がある為、そのまま引き算で変換出来る。
    if (rune >= 0x30A1 && rune <= 0x30F6) {
      buffer.writeCharCode(rune - 0x60);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}
