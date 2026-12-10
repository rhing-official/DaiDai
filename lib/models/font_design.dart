import '../l10n/app_locale.dart';

/// フォントデザインの選択UI（設定タブの`_FontDesignFolder`、蔵の
/// `_FontDesignMaterialDialog`）が展開前に表示する件数（2026-09-15追加）。
/// これを超える場合は「もっと見る」タイルを出し、タップで全件表示に切り替える。
const kFontDesignPreviewCount = 5;

/// アプリの文字に使うフォント（2026-09-06追加）。端末毎の個人設定で、
/// フラット・劇画・ガラス全てのUIスタイルの`TextTheme`に適用する
/// （劇画は見出し・ロゴ・カウンター表示のみ固定のAntonを上書き適用する、
/// `GekigaTheme`参照）。
///
/// [standard]（プラットフォーム既定のフォントのまま変更しない選択肢）は
/// 2026-09-14にユーザー指示で廃止した。全ての選択肢が具体的なフォントを
/// 指定する（[fontFamily]が非null）。
///
/// 宣言順は設定画面の表示順そのもの（2026-09-15、ユーザー指示で並び替え）。
/// 「使う人が多そうなものを上に」「提供元が同じものを固めて」の2軸で、
/// 各メンバーのdocコメントに明記した提供元毎にグループ化した上で
/// グループ単位の知名度順に並べている（Noto→Zenlab→モリサワ(BIZ UD)→
/// 自家製フォント工房→Google Fonts個人制作の手書き系→極み限定2種→
/// 単独のドット/明朝2種→8:51:22 pm→もじワク研究→単独の装飾系2種）。
enum FontDesign {
  /// Noto Sans JP（Google/Adobe、SIL Open Font License 1.1）。角ゴシック
  /// の定番。2026-09-14追加。
  notoSansJp,

  /// Noto Serif JP（Google/Adobe、SIL Open Font License 1.1）。明朝体の
  /// 定番。2026-09-14追加。
  notoSerifJp,

  /// Zen Kaku Gothic New（Zenlab、SIL Open Font License 1.1）。
  /// 2026-09-14追加。
  zenKakuGothicNew,

  /// Zen Maru Gothic（Zenlab、SIL Open Font License 1.1）。丸ゴシック。
  /// 2026-09-14追加。
  zenMaruGothic,

  /// Zen Old Mincho（Zenlab、SIL Open Font License 1.1）。オールドスタイル
  /// 明朝体。2026-09-14追加。
  zenOldMincho,

  /// BIZ UDGothic（モリサワ、Google Fonts経由、SIL Open Font License 1.1）。
  /// 企画書に元々記載されていたフォントの1つ（2026-09-14実装）。
  bizUdGothic,

  /// BIZ UDPMincho（モリサワ、Google Fonts経由、SIL Open Font License 1.1）。
  /// 企画書に元々記載されていたフォントの1つ（2026-09-14実装）。
  bizUdpMincho,

  /// 源真ゴシック（自家製フォント工房、SIL Open Font License 1.1）。
  /// 源ノ角ゴシック（Noto Sans CJK）ベースの角ゴシック。2026-09-14追加。
  genShinGothic,

  /// 源柔ゴシック（自家製フォント工房、SIL Open Font License 1.1）。
  /// 源真ゴシックの丸ゴシック版。2026-09-14追加。
  genJyuuGothic,

  /// 自家製 Rounded M+（自家製フォント工房、M+ FONT LICENSE）。やわらかい
  /// 丸ゴシック。2026-09-14追加。
  roundedMPlus,

  /// Klee One（SIL Open Font License 1.1）。手書き風の明朝体。2026-09-14追加。
  kleeOne,

  /// Yomogi（SIL Open Font License 1.1）。手書き風フォント。2026-09-14追加。
  yomogi,

  /// Kaisei Decol（SIL Open Font License 1.1）。装飾的な明朝体。
  /// 2026-09-14追加。
  kaiseiDecol,

  /// キウイ丸（SIL Open Font License 1.1）。企画書の極みプラン限定
  /// 「追加フォント10種」の1つ（2026-09-06追加、[isKiwamiExclusive]参照）。
  kiwiMaru,

  /// しっぽり明朝（SIL Open Font License 1.1）。企画書の極みプラン限定
  /// 「追加フォント10種」の1つ（2026-09-06追加、[isKiwamiExclusive]参照）。
  shipporiMincho,

  /// KHドットフォント 12神楽坂（SIL Open Font License 1.1）。ドット
  /// （ビットマップ風）の明朝体。
  kagurazaka,

  /// はんなり明朝（IPAフォントライセンスv1.0、IPAex明朝の派生）。
  hannariMincho,

  /// 851ゴチカクット（8:51:22 pm、非商用/商用利用とも許諾済みの独自利用規約）。
  /// カクカクした電機文字風のデザインフォント。2026-09-14追加。
  gochikakutto851,

  /// 851チカラヅヨク かなA（8:51:22 pm、非商用/商用利用とも許諾済みの
  /// 独自利用規約）。企画書の「チカラヅヨク」に対応（2026-09-14実装）。
  chikaraDzuyoku851,

  /// 851チカラヨワク（8:51:22 pm、非商用/商用利用とも許諾済みの独自
  /// 利用規約）。企画書の「チカラヨワク」に対応（2026-09-14実装）。
  chikaraYowaku851,

  /// マキナス（4 Flat、もじワク研究、フリーフォント・商用利用可。
  /// アプリへの組み込みは利用規約の「文字編集機能・システムフォントとして
  /// の使用」に該当し許諾済み）。手書きの線を意識したデザインフォント。
  /// ユーザーから依頼のあった「マキナス Scrap」は配布元サイトで廃盤に
  /// なっており入手できなかった為、同シリーズの現行版で代用
  /// （2026-09-15、ユーザー確認済み）。
  makinas4Flat,

  /// ピグモ01（もじワク研究、フリーフォント・商用利用可、makinas4Flatと
  /// 同じ利用規約）。1文字毎に形の違う遊び心のあるデザインフォント。
  /// 2026-09-15追加。
  pigmo01,

  /// ポプらむ☆キュート（もじワク研究、フリーフォント・商用利用可、
  /// makinas4Flatと同じ利用規約）。1970〜90年代流行の丸文字を再現した
  /// フォント。2026-09-15追加。
  popRumCute,

  /// 黒薔薇シンデレラ（MODI工場、M+ FONTS派生・フリーフォント・商用利用可。
  /// アプリへの組み込みは配布元サイトのライセンス概要「M+派生：アプリ等への
  /// フォント埋め込み可」に該当）。ゴシック体寄りの手書き風フォント。
  /// 2026-09-15追加。
  kurobaraCinderella,

  /// けいふぉんと！（Do-Font、Apache License 2.0）。アニメロゴ風の
  /// ポップなデザインフォント。ひらがな・カタカナ以外は源真ゴシック等の
  /// オープンソースフォント由来。2026-09-15追加。
  keifont;

  /// pubspec.yamlに登録したfontFamily名。
  String get fontFamily => switch (this) {
    FontDesign.notoSansJp => 'NotoSansJP',
    FontDesign.notoSerifJp => 'NotoSerifJP',
    FontDesign.zenKakuGothicNew => 'ZenKakuGothicNew',
    FontDesign.zenMaruGothic => 'ZenMaruGothic',
    FontDesign.zenOldMincho => 'ZenOldMincho',
    FontDesign.bizUdGothic => 'BIZUDGothic',
    FontDesign.bizUdpMincho => 'BIZUDPMincho',
    FontDesign.genShinGothic => 'GenShinGothic',
    FontDesign.genJyuuGothic => 'GenJyuuGothic',
    FontDesign.roundedMPlus => 'RoundedMPlus1c',
    FontDesign.kleeOne => 'KleeOne',
    FontDesign.yomogi => 'Yomogi',
    FontDesign.kaiseiDecol => 'KaiseiDecol',
    FontDesign.kiwiMaru => 'KiwiMaru',
    FontDesign.shipporiMincho => 'ShipporiMincho',
    FontDesign.kagurazaka => 'KHDotKagurazaka16',
    FontDesign.hannariMincho => 'HannariMincho',
    FontDesign.gochikakutto851 => 'Gochikakutto851',
    FontDesign.chikaraDzuyoku851 => 'Chikara851Dzuyoku',
    FontDesign.chikaraYowaku851 => 'Chikara851Yowaku',
    FontDesign.makinas4Flat => 'Makinas4Flat',
    FontDesign.pigmo01 => 'Pigmo01',
    FontDesign.popRumCute => 'PopRumCute',
    FontDesign.kurobaraCinderella => 'KurobaraCinderella',
    FontDesign.keifont => 'Keifont',
  };

  /// 有料プラン「極み」限定のフォントか（企画書6章の「追加フォント10種」、
  /// 2026-10-17に10種を確定: キウイ丸・しっぽり明朝・はんなり明朝・Zen Old Mincho・
  /// Klee One・Yomogi・Kaisei Decol・黒薔薇シンデレラ・ピグモ01・ポプらむ☆キュート。
  /// 個性・手書き・デザイン系を極み限定、本文向けの定番と標準（Noto Sans JP）は無料）。
  /// 極みでない住人の画面では、保存された選択が極み限定でも表示は標準に戻し
  /// （[resolvedFor]）、選ぶ操作は極みの人だけにする。
  bool get isKiwamiExclusive => switch (this) {
    FontDesign.notoSansJp => false,
    FontDesign.notoSerifJp => false,
    FontDesign.zenKakuGothicNew => false,
    FontDesign.zenMaruGothic => false,
    FontDesign.zenOldMincho => true,
    FontDesign.bizUdGothic => false,
    FontDesign.bizUdpMincho => false,
    FontDesign.genShinGothic => false,
    FontDesign.genJyuuGothic => false,
    FontDesign.roundedMPlus => false,
    FontDesign.kleeOne => true,
    FontDesign.yomogi => true,
    FontDesign.kaiseiDecol => true,
    FontDesign.kiwiMaru => true,
    FontDesign.shipporiMincho => true,
    FontDesign.kagurazaka => false,
    FontDesign.hannariMincho => true,
    FontDesign.gochikakutto851 => false,
    FontDesign.chikaraDzuyoku851 => false,
    FontDesign.chikaraYowaku851 => false,
    FontDesign.makinas4Flat => false,
    FontDesign.pigmo01 => true,
    FontDesign.popRumCute => true,
    FontDesign.kurobaraCinderella => true,
    FontDesign.keifont => false,
  };

  /// この表示言語の文字を（アクセント付きのラテン文字を含めて）全て収録しているか
  /// （2026-10-17追加）。神楽坂ドットだけは英字のA-Z/a-zしか持たず、フランス語等の
  /// アクセント付き文字（é・ü・ñ など）が欠ける為、日本語・英語以外の表示では
  /// 使えないものとして扱う。他の24種は収録済みを確認している。
  bool supportsLocale(AppLocale locale) {
    if (this != FontDesign.kagurazaka) return true;
    return locale == AppLocale.japanese || locale == AppLocale.britishEnglish;
  }

  /// 設定画面などの選択肢に出す、その表示言語で使えるフォント。
  /// 極み限定のフォントは、無料のものの後ろ（下）に詰めて並べる（2026-10-31）。
  /// それぞれの中の順序は定義順のまま。
  static List<FontDesign> availableFor(AppLocale locale) {
    final usable = [
      for (final design in values)
        if (design.supportsLocale(locale)) design,
    ];
    return [
      for (final design in usable)
        if (!design.isKiwamiExclusive) design,
      for (final design in usable)
        if (design.isKiwamiExclusive) design,
    ];
  }

  /// 実際に適用するフォント。選択中のフォントがその表示言語で使えない場合は
  /// 既定（[notoSansJp]）にする。保存された選択は書き換えない為、日本語・英語へ
  /// 戻せば元のフォントに戻る。
  ///
  /// [kiwami]が`false`（極みでない）で、このフォントが極み限定
  /// （[isKiwamiExclusive]）なら、同じく既定にする（保存値は書き換えない）。
  FontDesign resolvedFor(AppLocale locale, {bool kiwami = true}) =>
      supportsLocale(locale) && (kiwami || !isKiwamiExclusive)
      ? this
      : FontDesign.notoSansJp;

  /// 保存された値が無い間（設定するまで）の既定は、キウイ丸（2026-12-10、ユーザー指示）。
  /// キウイ丸は極み限定なので、極みでない人は、表示が[notoSansJp]に戻る（[resolvedFor]）。
  static FontDesign fromName(String? name) {
    return FontDesign.values.firstWhere(
      (design) => design.name == name,
      orElse: () => FontDesign.kiwiMaru,
    );
  }
}
