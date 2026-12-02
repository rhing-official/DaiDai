import 'package:cloud_firestore/cloud_firestore.dart';

import 'profile_card.dart' show ImageFocal;

/// 公開の広場（旧称: 表広場、2026-12-02）の一覧用の要約。`publicPlazas/{groupId}`に
/// Cloud Functionsだけが書く。名前・説明・アイコン・人数・参加方法・言語だけを持ち、
/// メンバーのid・メッセージは含まない（参加前に見せるのはこの範囲だけ）。
class PublicPlaza {
  const PublicPlaza({
    required this.groupId,
    required this.name,
    this.description = '',
    this.iconUrl,
    this.backgroundImageUrl,
    this.iconFocal,
    this.backgroundFocal,
    this.memberCount = 0,
    this.requiresApproval = true,
    this.language = PublicPlazaLanguage.ja,
    this.publishedAt,
  });

  final String groupId;
  final String name;
  final String description;
  final String? iconUrl;
  final String? backgroundImageUrl;
  final ImageFocal? iconFocal;
  final ImageFocal? backgroundFocal;
  final int memberCount;

  /// 欠落は承認必須（`joinGroup`と同じ）。
  final bool requiresApproval;
  final PublicPlazaLanguage language;
  final DateTime? publishedAt;

  factory PublicPlaza.fromJson(String groupId, Map<String, dynamic> json) {
    final published = json['publishedAt'];
    return PublicPlaza(
      groupId: groupId,
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      iconUrl: json['iconUrl'] as String?,
      backgroundImageUrl: json['backgroundImageUrl'] as String?,
      iconFocal: ImageFocal.fromJson(json['iconFocal']),
      backgroundFocal: ImageFocal.fromJson(json['backgroundFocal']),
      memberCount: (json['memberCount'] as num?)?.toInt() ?? 0,
      requiresApproval: json['requiresApproval'] as bool? ?? true,
      language: PublicPlazaLanguage.fromName(json['language'] as String?),
      publishedAt: published is Timestamp ? published.toDate() : null,
    );
  }
}

/// 公開の広場の言語（`functions/src/publicPlaza.ts`の`PUBLIC_PLAZA_LANGUAGES`と一致させる）。
enum PublicPlazaLanguage {
  ja,
  en,
  fr;

  static PublicPlazaLanguage fromName(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return PublicPlazaLanguage.ja;
  }
}

/// 一覧の並び順。
enum PublicPlazaSort { popular, newest }

/// 一覧の検索（名前・説明の部分一致、ひらがな・カタカナ・大文字小文字を区別しない）。
/// Firestoreに部分一致の検索が無い為、取得済みの一覧をクライアントで絞る。
List<PublicPlaza> filterPublicPlazas(List<PublicPlaza> plazas, String query) {
  final key = _searchKey(query);
  if (key.isEmpty) return plazas;
  return [
    for (final plaza in plazas)
      if (_searchKey(plaza.name).contains(key) ||
          _searchKey(plaza.description).contains(key))
        plaza,
  ];
}

String _searchKey(String text) {
  final buffer = StringBuffer();
  for (final rune in text.trim().toLowerCase().runes) {
    // カタカナをひらがなに寄せる。
    if (rune >= 0x30A1 && rune <= 0x30F6) {
      buffer.writeCharCode(rune - 0x60);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}
