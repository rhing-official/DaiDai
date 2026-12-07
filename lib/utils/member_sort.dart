/// メンバーの呼び名の並び（2026-12-07）。アルファベット → ひらがな → カタカナ → 漢字 → それ以外。
/// 同じ区分の中は、コードポイント順。読み仮名のデータを持たないので、漢字は読みの順にならない。
/// 語らい一覧の五十音順（`kana_sort.dart`の`compareKana`）とは、アルファベットの位置が違う為、
/// 別に持つ。
int compareMemberName(String a, String b) {
  final categoryDiff = _category(a) - _category(b);
  if (categoryDiff != 0) return categoryDiff;
  final lowerA = a.toLowerCase();
  final lowerB = b.toLowerCase();
  final byLower = lowerA.compareTo(lowerB);
  return byLower != 0 ? byLower : a.compareTo(b);
}

int _category(String s) {
  if (s.isEmpty) return 4;
  final code = s.runes.first;
  if ((code >= 0x41 && code <= 0x5A) || (code >= 0x61 && code <= 0x7A)) {
    return 0; // アルファベット
  }
  if (code >= 0x3041 && code <= 0x3096) return 1; // ひらがな
  if ((code >= 0x30A1 && code <= 0x30FA) ||
      (code >= 0x31F0 && code <= 0x31FF)) {
    return 2; // カタカナ
  }
  if (code >= 0x4E00 && code <= 0x9FFF) return 3; // 漢字
  return 4;
}
