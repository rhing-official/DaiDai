/// 画面遷移（右からのスライドイン・右スワイプで戻る・ローカルNavigatorの画面）の
/// 動きの種類（2026-11-04追加）。端末毎の個人設定で、自分の画面の動きだけを変える。
/// 右スワイプで戻る操作は種類にかかわらず指に追従して動く（操作性を保つため）。
/// 全ての画面遷移の種類に共通の、基準の長さ（2026-12-13、ユーザー指示「画面遷移の全ての種類の
/// アニメーションの速度を揃えて」）。以前は、種類と場所ごとに、220・300・420・500msとばらばらだった。
/// 曲線は、種類ごとの性格なので揃えず、長さだけを揃える。
const Duration kSlideBaseDuration = Duration(milliseconds: 400);

enum SlideTransitionStyle {
  /// スライド＋フェード＋ぼかし（既定）。
  slideBlur,

  /// スライドのみ。
  slide,

  /// 右下の角へ縮みながら吸い込まれていく（2026-11-04、初版・調整前提）。
  suck,

  /// 語らい一覧の「＋」で開くポップアップの動き（2026-11-06）。画面の中央から、
  /// 少し行き過ぎて弾むように拡大しながら現れる（スライドもぼかしも無し）。
  pop,

  /// ペンで往復して、枠も中身も丸ごと描き出す（2026-11-28）。薄くもぼかしもスライドも拡大も
  /// しない。選択の動きの「描き」と同じ[ScribbleReveal]を使う。
  draw,

  /// 斜めの縁が左から右へ走り、縁の後ろから新しい画面が現れる。縁には黒と赤の帯が走る
  /// （2026-12-12、参考動画から。`sweep_reveal.dart`）。薄くもぼかしもスライドも拡大もしない。
  sweep;

  /// 重なるページを薄くするか。
  bool get usesFade => this == slideBlur || this == suck || this == pop;

  /// ペンで描き出す動き（[draw]）か。
  bool get usesDraw => this == draw;

  /// 斜めの縁が走って現れる動き（[sweep]）か。
  bool get usesSweep => this == sweep;

  /// 現れ方を、切り抜きで表す種類（[draw]か[sweep]）か。動かさず、薄くせず、切り抜きだけが進む。
  bool get usesReveal => this == draw || this == sweep;

  /// 重なるページが離れる間、滲ませるか。
  bool get usesBlur => this == slideBlur || this == suck;

  /// 中央から拡大して現れる動き（[pop]）か。
  bool get usesPopScale => this == pop;

  /// 入場で右からスライドさせるか（吸い込みは縮小で動くのでスライドしない）。
  bool get usesSlide =>
      this != suck && this != pop && this != draw && this != sweep;

  static SlideTransitionStyle fromName(String? name) {
    return SlideTransitionStyle.values.firstWhere(
      (style) => style.name == name,
      orElse: () => SlideTransitionStyle.pop,
    );
  }
}
