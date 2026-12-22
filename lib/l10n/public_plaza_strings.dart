import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_locale_provider.dart';
import 'app_locale.dart';

/// 公開の広場（旧称: 表広場）の画面の文言（2026-12-02）。日本語・英語（en-GB）・フランス語。
/// 広場・内広場という語そのものは`Vocabulary.publicPlaza`・`privatePlaza`を呼び出し側で渡す。
class PublicPlazaStrings {
  const PublicPlazaStrings({
    required this.browseTitle,
    required this.searchHint,
    required this.sortPopular,
    required this.sortNewest,
    required this.languageLabel,
    required this.languageAll,
    required this.languageJa,
    required this.languageEn,
    required this.languageFr,
    required this.memberCount,
    required this.approvalRequired,
    required this.joinFreely,
    required this.empty,
    required this.loadFailed,
    required this.retry,
    required this.report,
    required this.searchPublicRow,
    required this.createDescriptionLabel,
    required this.createDescriptionRequired,
    required this.createPublishFailed,
    required this.browseMenuSubtitle,
    required this.browseSettingTitle,
    required this.browseSettingSubtitle,
    required this.settingsTitle,
    required this.settingsSubtitle,
    required this.confirmPublicTitle,
    required this.confirmPublicBody,
    required this.confirmPublicButton,
    required this.confirmPrivateTitle,
    required this.confirmPrivateBody,
    required this.confirmPrivateButton,
    required this.chooseLanguage,
    required this.cancel,
    required this.failed,
    required this.removeMember,
    required this.banMember,
    required this.removeMemberConfirm,
    required this.banMemberConfirm,
    required this.bannedList,
    required this.unban,
    required this.noBanned,
    required this.timeoutMember,
    required this.timeoutTenMinutes,
    required this.timeoutOneHour,
    required this.timeoutOneDay,
    required this.timeoutOneWeek,
    required this.clearTimeout,
    required this.timedOutUntil,
  });

  /// 一覧画面の見出し。引数は広場の語。
  final String Function(String plaza) browseTitle;
  final String searchHint;
  final String sortPopular;
  final String sortNewest;
  final String languageLabel;
  final String languageAll;
  final String languageJa;
  final String languageEn;
  final String languageFr;
  final String Function(int count) memberCount;
  final String approvalRequired;
  final String joinFreely;
  final String Function(String plaza) empty;
  final String loadFailed;
  final String retry;
  final String report;

  /// 広場の設定の、公開のスイッチ。
  final String Function(String plaza, String query) searchPublicRow;
  final String browseMenuSubtitle;
  final String createDescriptionLabel;
  final String createDescriptionRequired;
  final String createPublishFailed;
  final String Function(String plaza) browseSettingTitle;
  final String browseSettingSubtitle;
  final String Function(String plaza) settingsTitle;
  final String settingsSubtitle;
  final String Function(String plaza) confirmPublicTitle;
  final String confirmPublicBody;
  final String confirmPublicButton;
  final String Function(String plaza) confirmPrivateTitle;
  final String confirmPrivateBody;
  final String confirmPrivateButton;
  final String chooseLanguage;
  final String cancel;
  final String failed;

  /// メンバー一覧の、キック・BAN。
  final String removeMember;
  final String banMember;
  final String Function(String name) removeMemberConfirm;
  final String Function(String name) banMemberConfirm;
  final String bannedList;
  final String unban;
  final String noBanned;
  final String timeoutMember;
  final String timeoutTenMinutes;
  final String timeoutOneHour;
  final String timeoutOneDay;
  final String timeoutOneWeek;
  final String clearTimeout;

  /// タイムアウト中の本人に、送信欄の代わりに出す案内。[until]は期限（端末の時刻）。
  final String Function(DateTime until) timedOutUntil;

  static final japanese = PublicPlazaStrings(
    browseTitle: (plaza) => '$plazaを探す',
    searchHint: '名前・説明で探す',
    sortPopular: '人数が多い順',
    sortNewest: '新しい順',
    languageLabel: '言語',
    languageAll: 'すべて',
    languageJa: '日本語',
    languageEn: 'English',
    languageFr: 'Français',
    memberCount: (count) => '$count人',
    approvalRequired: '承認が必要',
    joinFreely: 'すぐ参加できる',
    empty: (plaza) => '条件に合う$plazaは、まだ有りません',
    loadFailed: '読み込めませんでした',
    retry: 'もう一度',
    report: '通報する',
    searchPublicRow: (plaza, query) => '公開の$plazaで「$query」を探す',
    browseMenuSubtitle: '名前や言葉で、探します',
    createDescriptionLabel: '広場の説明文（一覧に載ります）',
    createDescriptionRequired: '公開するには、説明文を入れてください',
    createPublishFailed: '広場は作成しましたが、公開にできませんでした。広場の設定から、もう一度試してください',
    browseSettingTitle: (plaza) => '公開の$plazaを探す',
    browseSettingSubtitle:
        '検索結果の下と「＋」のポップアップから、公開の広場の一覧を開けるようにします。オフにすると、入口を出さず、一覧を取りに行きません。この端末だけに保存されます',
    settingsTitle: (plaza) => '$plazaとして公開する',
    settingsSubtitle: '一覧に載り、誰でも見つけて参加を申請できます。参加するまで見えるのは、名前・説明・アイコン・人数だけです',
    confirmPublicTitle: (plaza) => '$plazaとして公開しますか？',
    confirmPublicBody:
        '広場の名前・説明・アイコン・人数が、一覧で誰にでも見えるようになります。メッセージとメンバーの一覧は、参加した人にしか見えません。公開は、設定からいつでも戻せます',
    confirmPublicButton: '公開する',
    confirmPrivateTitle: (plaza) => '$plazaの公開をやめますか？',
    confirmPrivateBody: '一覧から消えます。すでに参加している人は、そのまま残ります',
    confirmPrivateButton: '公開をやめる',
    chooseLanguage: '広場で使う言語',
    cancel: 'やめる',
    failed: '変更できませんでした',
    removeMember: '広場から外す',
    banMember: '外して、再参加を禁じる',
    removeMemberConfirm: (name) => '$nameさんを外しますか？ 招待や申請で、また参加できます',
    banMemberConfirm: (name) => '$nameさんを外し、再参加を禁じますか？',
    bannedList: '再参加を禁じた人',
    unban: '解除',
    noBanned: '再参加を禁じた人は、いません',
    timeoutMember: 'タイムアウトにする',
    timeoutTenMinutes: '10分',
    timeoutOneHour: '1時間',
    timeoutOneDay: '1日',
    timeoutOneWeek: '1週間',
    clearTimeout: 'タイムアウトを解除',
    timedOutUntil: (until) => '${_fmt(until)}まで、この広場には送信できません',
  );

  static final english = PublicPlazaStrings(
    browseTitle: (plaza) => 'Find a $plaza',
    searchHint: 'Search by name or description',
    sortPopular: 'Most members',
    sortNewest: 'Newest',
    languageLabel: 'Language',
    languageAll: 'All',
    languageJa: '日本語',
    languageEn: 'English',
    languageFr: 'Français',
    memberCount: (count) => count == 1 ? '1 member' : '$count members',
    approvalRequired: 'Approval needed',
    joinFreely: 'Join straight away',
    empty: (plaza) => 'No ${plaza}s match yet',
    loadFailed: 'Could not load',
    retry: 'Try again',
    report: 'Report',
    searchPublicRow: (plaza, query) => 'Search public ${plaza}s for “$query”',
    browseMenuSubtitle: 'Search by name or keyword',
    createDescriptionLabel: 'Description (shown in the list)',
    createDescriptionRequired: 'Enter a description to make it public',
    createPublishFailed:
        'The place was created, but could not be made public. Try again from its settings',
    browseSettingTitle: (plaza) => 'Browse public ${plaza}s',
    browseSettingSubtitle:
        'Adds a row under search results and in the “+” pop-up to open the list of public places. When off, no entry point is shown and the list is never requested. Saved on this device only',
    settingsTitle: (plaza) => 'Make this a public $plaza',
    settingsSubtitle:
        'It appears in the list, and anyone can find it and ask to join. Until they join, people see only the name, description, icon and member count',
    confirmPublicTitle: (plaza) => 'Make this a public $plaza?',
    confirmPublicBody:
        'The name, description, icon and member count will be visible to everyone in the list. Messages and the member list stay visible only to those who have joined. You can make it private again in the settings',
    confirmPublicButton: 'Make public',
    confirmPrivateTitle: (plaza) => 'Stop listing this $plaza?',
    confirmPrivateBody:
        'It will disappear from the list. People who have already joined stay in',
    confirmPrivateButton: 'Stop listing',
    chooseLanguage: 'Language used here',
    cancel: 'Cancel',
    failed: 'Could not change this',
    removeMember: 'Remove from the plaza',
    banMember: 'Remove and stop them rejoining',
    removeMemberConfirm: (name) =>
        'Remove $name? They can join again by invitation or request',
    banMemberConfirm: (name) => 'Remove $name and stop them rejoining?',
    bannedList: 'Barred from rejoining',
    unban: 'Lift',
    noBanned: 'No one is barred from rejoining',
    timeoutMember: 'Time out',
    timeoutTenMinutes: '10 minutes',
    timeoutOneHour: '1 hour',
    timeoutOneDay: '1 day',
    timeoutOneWeek: '1 week',
    clearTimeout: 'End the timeout',
    timedOutUntil: (until) =>
        'You can\'t send messages in this plaza until ${_fmt(until)}',
  );

  static final french = PublicPlazaStrings(
    browseTitle: (plaza) => 'Trouver une $plaza',
    searchHint: 'Rechercher par nom ou description',
    sortPopular: 'Plus de membres',
    sortNewest: 'Plus récentes',
    languageLabel: 'Langue',
    languageAll: 'Toutes',
    languageJa: '日本語',
    languageEn: 'English',
    languageFr: 'Français',
    memberCount: (count) => count <= 1 ? '$count membre' : '$count membres',
    approvalRequired: 'Approbation requise',
    joinFreely: 'Rejoindre aussitôt',
    empty: (plaza) => 'Aucune $plaza ne correspond pour l’instant',
    loadFailed: 'Chargement impossible',
    retry: 'Réessayer',
    report: 'Signaler',
    browseMenuSubtitle: 'Chercher par nom ou mot-clé',
    createDescriptionLabel: 'Description (visible dans la liste)',
    createDescriptionRequired:
        'Saisissez une description pour la rendre publique',
    createPublishFailed:
        'La place a été créée, mais n’a pas pu être rendue publique. Réessayez depuis ses réglages',
    searchPublicRow: (plaza, query) =>
        'Chercher « $query » dans les $plaza publiques',
    browseSettingTitle: (plaza) => 'Explorer les $plaza publiques',
    browseSettingSubtitle:
        'Ajoute une ligne sous les résultats de recherche et dans la fenêtre « + » pour ouvrir la liste des places publiques. Désactivé, aucune entrée n’est affichée et la liste n’est jamais demandée. Enregistré sur cet appareil uniquement',
    settingsTitle: (plaza) => 'Rendre cette $plaza publique',
    settingsSubtitle:
        'Elle apparaît dans la liste, et chacun peut la trouver et demander à la rejoindre. Avant d’y entrer, on ne voit que le nom, la description, l’icône et le nombre de membres',
    confirmPublicTitle: (plaza) => 'Rendre cette $plaza publique ?',
    confirmPublicBody:
        'Le nom, la description, l’icône et le nombre de membres seront visibles de tous dans la liste. Les messages et la liste des membres ne sont visibles que de ceux qui ont rejoint. Vous pouvez la rendre privée à tout moment dans les réglages',
    confirmPublicButton: 'Rendre publique',
    confirmPrivateTitle: (plaza) => 'Retirer cette $plaza de la liste ?',
    confirmPrivateBody:
        'Elle disparaîtra de la liste. Les membres actuels restent',
    confirmPrivateButton: 'Retirer de la liste',
    chooseLanguage: 'Langue utilisée ici',
    cancel: 'Annuler',
    failed: 'Modification impossible',
    removeMember: 'Retirer de la place',
    banMember: 'Retirer et interdire le retour',
    removeMemberConfirm: (name) =>
        'Retirer $name ? Cette personne pourra revenir par invitation ou demande',
    banMemberConfirm: (name) => 'Retirer $name et interdire son retour ?',
    bannedList: 'Retour interdit',
    unban: 'Lever',
    noBanned: 'Aucun retour interdit',
    timeoutMember: 'Mettre en sourdine temporaire',
    timeoutTenMinutes: '10 minutes',
    timeoutOneHour: '1 heure',
    timeoutOneDay: '1 jour',
    timeoutOneWeek: '1 semaine',
    clearTimeout: 'Lever la sourdine temporaire',
    timedOutUntil: (until) =>
        'Vous ne pouvez pas envoyer de messages sur cette place avant ${_fmt(until)}',
  );
}

final publicPlazaStringsProvider = Provider<PublicPlazaStrings>((ref) {
  return switch (ref.watch(appLocaleProvider)) {
    AppLocale.japanese => PublicPlazaStrings.japanese,
    AppLocale.britishEnglish => PublicPlazaStrings.english,
    AppLocale.french => PublicPlazaStrings.french,
  };
});

/// 期限の表示。「12/22 14:30」の形。
String _fmt(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.month}/${t.day} ${two(t.hour)}:${two(t.minute)}';
}
