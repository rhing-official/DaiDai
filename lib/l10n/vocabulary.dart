import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_locale_provider.dart';
import 'app_locale.dart';

/// DaiDai独自の世界観用語（蔵・仕立て・一対・広場…）の対訳。
/// 以前は[AppLocale]（日本語／English）に加え、利便性重視の言い換え
/// スタイルとの2軸（4通り）を持っていたが、「言語・用語設定によって
/// ブロックの大きさが変わり、全画面での対応が困難になった」ため
/// 2026-08-13に世界観重視の用語へ一本化し、[AppLocale]のみの1軸にした
/// （`docs/マップ.md`の対訳表のうち世界観重視の列を採用）。
class Vocabulary {
  const Vocabulary._({
    required this.dm,
    required this.plaza,
    required this.publicPlaza,
    required this.privatePlaza,
    required this.profileStorage,
    required this.profileCreator,
    required this.textChannel,
    required this.privateChannel,
    required this.category,
    required this.privateCategory,
    required this.projectBoard,
    required this.privateProjectBoard,
    required this.nickname,
    required this.statusMessage,
    required this.friendConnect,
    required this.owner,
    required this.sticker,
  });

  /// 1対1のチャット（一対／Direct）。
  final String dm;

  /// サーバー全体の場（広場／Plaza）。
  final String plaza;

  /// 不特定多数のサーバー（広場／Public Plaza）。
  final String publicPlaza;

  /// 友人のみのサーバー（内広場／Private Plaza）。
  final String privatePlaza;

  /// プロフィールの保存庫（蔵／Material Box）。
  final String profileStorage;

  /// 複数プロフィールの作成画面（仕立て／Tailoring。2026-10-17に旧称「工房」から改名）。
  final String profileCreator;

  /// 通常のチャット（寄合／Text Channel）。
  final String textChannel;

  /// 非公開チャット（内寄合／Private Channel）。
  final String privateChannel;

  /// 通常のカテゴリ（組／Category）。
  final String category;

  /// 非公開カテゴリ（内組／Private Category）。
  final String privateCategory;

  /// 目的達成・進行型のフォーラム（談論／Project Board）。
  final String projectBoard;

  /// 鍵付きの談論（内談論／Private Project Board）。
  final String privateProjectBoard;

  /// 友達に表示する呼び名（呼び名／ニックネーム、Englishは共通でNickname）。
  final String nickname;

  /// ひとことのステータス表示（一言／ステータスメッセージ、Englishは共通）。
  final String statusMessage;

  /// 招待リンク・QRコードで友達を追加する画面（縁結び／Add friends）。
  final String friendConnect;

  /// 広場の管理者（長／Owner）。
  final String owner;

  /// スタンプ機能（ぺったん／Englishは共通でSticker）。
  final String sticker;

  static const japanese = Vocabulary._(
    dm: '一対',
    plaza: '広場',
    publicPlaza: '広場',
    privatePlaza: '内広場',
    profileStorage: '蔵',
    profileCreator: '仕立て',
    textChannel: '寄合',
    privateChannel: '内寄合',
    category: '組',
    privateCategory: '内組',
    projectBoard: '談論',
    privateProjectBoard: '内談論',
    nickname: '呼び名',
    statusMessage: '一言',
    friendConnect: '縁結び',
    owner: '長',
    sticker: 'ぺったん',
  );

  static const english = Vocabulary._(
    dm: 'Direct',
    plaza: 'Plaza',
    publicPlaza: 'Plaza',
    privatePlaza: 'Private Plaza',
    profileStorage: 'Profile library',
    profileCreator: 'Profile editor',
    textChannel: 'Room',
    privateChannel: 'Private Room',
    category: 'Category',
    privateCategory: 'Private Category',
    projectBoard: 'Project Board',
    privateProjectBoard: 'Private Project Board',
    nickname: 'Nickname',
    statusMessage: 'Status',
    friendConnect: 'Add friends',
    owner: 'Owner',
    sticker: 'Sticker',
  );

  /// フランス語（2026-10-17追加）。一対＝Duo（二人組）、広場＝Place（広場・公共の場）、
  /// 寄合＝Salon（Discordのフランス語版でもチャンネルをこう呼ぶ）、蔵＝Bibliothèque de profils、
  /// 仕立て＝Éditeur de profil。AIによる初稿の為、公開前にネイティブの確認を推奨。
  static const french = Vocabulary._(
    dm: 'Duo',
    plaza: 'Place',
    publicPlaza: 'Place',
    privatePlaza: 'Place privée',
    profileStorage: 'Bibliothèque de profils',
    profileCreator: 'Éditeur de profil',
    textChannel: 'Salon',
    privateChannel: 'Salon privé',
    category: 'Catégorie',
    privateCategory: 'Catégorie privée',
    projectBoard: 'Tableau de projet',
    privateProjectBoard: 'Tableau de projet privé',
    nickname: 'Pseudo',
    statusMessage: 'Statut',
    friendConnect: 'Ajouter des amis',
    owner: 'Propriétaire',
    sticker: 'Sticker',
  );

  static Vocabulary of(AppLocale locale) {
    return switch (locale) {
      AppLocale.japanese => japanese,
      AppLocale.britishEnglish => english,
      AppLocale.french => french,
    };
  }
}

/// 現在の表示言語に対応するDaiDai語彙（世界観重視の用語で固定）。
final vocabularyProvider = Provider<Vocabulary>((ref) {
  final locale = ref.watch(appLocaleProvider);
  return Vocabulary.of(locale);
});
