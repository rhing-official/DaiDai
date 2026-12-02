import '../l10n/app_locale.dart';
import '../utils/text_normalize.dart';
import 'emoji_catalog.g.dart';
import 'standard_emoji.dart';

export 'emoji_catalog.g.dart' show kEmojiCatalog;

/// 全絵文字のカタログ（2026-12-02）。データは`tool/gen_emoji_data.dart`が、Unicodeの
/// `emoji-test.txt`とCLDRの注釈から生成する（`emoji_catalog.g.dart`。手では編集しない）。
/// 名前を1つずつ手で付けることはしない。画像はTwemoji（`assets/twemoji/`）。

/// ピッカーのグループ（Unicodeの9グループ。順序は`CatalogEmoji.group`の番号）。
enum EmojiGroup {
  smileys,
  people,
  animals,
  food,
  travel,
  activities,
  objects,
  symbols,
  flags,
}

class CatalogEmoji {
  const CatalogEmoji(
    this.file,
    this.group,
    this.code,
    this.nameJa,
    this.nameEn,
    this.nameFr,
    this.keywordsJa,
    this.keywordsEn,
    this.keywordsFr,
    this.toneFiles,
  );

  /// `assets/twemoji/`の中のファイル名（拡張子を除く）。
  final String file;

  /// [EmojiGroup]の番号。
  final int group;

  /// 本文の`:コード:`に使う名前（英語のスネークケース、2〜32文字）。
  final String code;

  final String nameJa;
  final String nameEn;
  final String nameFr;

  /// 検索用のキーワード（`|`区切り）。
  final String keywordsJa;
  final String keywordsEn;
  final String keywordsFr;

  /// 肌色1〜5（薄い→濃い）のファイル名を`,`で連ねたもの。肌色を持たない絵文字はnull。
  final String? toneFiles;

  EmojiGroup get emojiGroup => EmojiGroup.values[group];

  String get path => '$kBuiltinEmojiPrefix$file.svg';

  bool get hasTones => toneFiles != null;

  /// 肌色ごとのパス（5件）。肌色を持たなければ空。
  List<String> get tonePaths => toneFiles == null
      ? const []
      : [for (final f in toneFiles!.split(',')) '$kBuiltinEmojiPrefix$f.svg'];

  /// 肌色[tone]（1〜5）の`:コード:`。
  String toneCode(int tone) => '${code}_tone$tone';

  String nameFor(AppLocale locale) {
    final n = switch (locale) {
      AppLocale.japanese => nameJa,
      AppLocale.britishEnglish => nameEn,
      AppLocale.french => nameFr,
    };
    return n.isEmpty ? nameEn : n;
  }
}

/// 検索の索引。名前と全言語のキーワードを、正規化して1本にする（初回だけ作る）。
class _Indexed {
  _Indexed(this.emoji, this.primary, this.all);
  final CatalogEmoji emoji;

  /// 名前・コード（優先して並べる）。
  final String primary;

  /// 名前・キーワード全て。
  final String all;
}

List<_Indexed>? _index;

List<_Indexed> _ensureIndex() {
  return _index ??= [
    for (final e in kEmojiCatalog)
      _Indexed(
        e,
        normalizeForMatch('${e.code}|${e.nameJa}|${e.nameEn}|${e.nameFr}'),
        normalizeForMatch(
          '${e.code}|${e.nameJa}|${e.nameEn}|${e.nameFr}|'
          '${e.keywordsJa}|${e.keywordsEn}|${e.keywordsFr}',
        ),
      ),
  ];
}

/// [query]で絵文字を検索する。名前・キーワードの部分一致を、日本語・英語・フランス語の
/// 全てに対して行う。名前に当たったものを先に、キーワードだけに当たったものを後に並べる。
List<CatalogEmoji> searchEmojiCatalog(
  String query, {
  AppLocale locale = AppLocale.japanese,
  int limit = 400,
}) {
  final q = normalizeForMatch(query.trim());
  if (q.isEmpty) return const [];
  final byName = <CatalogEmoji>[];
  final byKeyword = <CatalogEmoji>[];
  for (final i in _ensureIndex()) {
    if (i.primary.contains(q)) {
      byName.add(i.emoji);
    } else if (i.all.contains(q)) {
      byKeyword.add(i.emoji);
    }
  }
  return [...byName, ...byKeyword].take(limit).toList();
}

/// `:コード:`の前方一致で、入力中の候補を返す（コードは英語、日本語名・別名も引く）。
List<CatalogEmoji> suggestEmojiByPrefix(String prefix, {int limit = 30}) {
  final q = normalizeForMatch(prefix.trim());
  if (q.isEmpty) return const [];
  final out = <CatalogEmoji>[];
  for (final i in _ensureIndex()) {
    final e = i.emoji;
    if (normalizeForMatch(e.code).startsWith(q) ||
        normalizeForMatch(e.nameJa).startsWith(q)) {
      out.add(e);
      if (out.length >= limit) break;
    }
  }
  return out;
}

/// グループごとの一覧（ピッカーの表示順）。
final Map<EmojiGroup, List<CatalogEmoji>> kEmojiByGroup = () {
  final m = {for (final g in EmojiGroup.values) g: <CatalogEmoji>[]};
  for (final e in kEmojiCatalog) {
    m[e.emojiGroup]!.add(e);
  }
  return m;
}();

/// 肌色違いのパス→基底の絵文字（最近使った・候補で、基底を引く）。
final Map<String, CatalogEmoji> kEmojiByPath = () {
  final m = <String, CatalogEmoji>{};
  for (final e in kEmojiCatalog) {
    m[e.path] = e;
    for (final p in e.tonePaths) {
      m[p] = e;
    }
  }
  return m;
}();

/// コード（`:コード:`）→パス。標準の絵文字の名前引きに足す。
/// 肌色違いは`<コード>_tone1`〜`_tone5`（[CatalogEmoji.toneCode]）。
final Map<String, String> kEmojiCodePaths = {
  for (final e in kEmojiCatalog) ...{
    e.code: e.path,
    if (e.hasTones)
      for (var i = 0; i < 5; i++) e.toneCode(i + 1): e.tonePaths[i],
  },
};
