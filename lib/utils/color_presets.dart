/// アクセントカラーの固定プリセット（6桁hex＝RRGGBB、透明度なし）。2026-12-10に、以前の10色
/// （8桁、透明度CC）を全て外し、白い背景と暗い背景の両方で塗りの対比3:1以上になる色へ入れ替えた
/// （0033FFだけ、暗い背景で2.6）。フラット/ガラス/劇画の
/// 3スタイル共通の1リスト（2026-09-15）。カードの文字色のプリセットも、この
/// 色（アルファを落とした不透明の色）を引用する（2026-10-31）。
const kDefaultColorPresets = [
  'FF0000',
  '0033FF',
  '1AAAAA',
  '88B04B',
  'E0457B',
  'B5479A',
  '0F7B9E',
  '7A5AF8',
  'A997CC',
];

/// カードの文字色の固定プリセット（6桁hex＝RRGGBB）。アクセントの固定プリセットを
/// 不透明にした色に、白（標準）を足したもの。
final List<String> kFontColorPresets = [
  for (final hex in kDefaultColorPresets) hex.substring(0, 6),
  'FFFFFF',
];
