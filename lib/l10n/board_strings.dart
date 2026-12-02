import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_locale_provider.dart';
import 'app_locale.dart';

/// 談論（プロジェクトボード）の画面の文言（2026-12-02）。日本語・英語（en-GB）・フランス語。
/// 談論・内談論という語そのものは`Vocabulary.projectBoard`・`privateProjectBoard`を使う。
/// 画面の文言は「カード」「話題」で統一し、タスクとは呼ばない。
class BoardStrings {
  const BoardStrings({
    required this.empty,
    required this.createButton,
    required this.nameHint,
    required this.privateSwitch,
    required this.privateHint,
    required this.nameRequired,
    required this.backToBoard,
    required this.privateRoomSwitch,
    required this.announceSwitch,
    required this.announceHint,
    required this.announceBanner,
    required this.announceOff,
    required this.noticeName,
    required this.rolesTitle,
    required this.membersSection,
    required this.membersTitle,
    required this.membersEdit,
    required this.cancel,
    required this.save,
    required this.delete,
    required this.rename,
    required this.deleteBoardConfirm,
    required this.deleteCardConfirm,
    required this.deleteColumnConfirm,
    required this.addColumn,
    required this.columnNameHint,
    required this.addCard,
    required this.cardTitleHint,
    required this.repliesCount,
    required this.noCards,
    required this.back,
    required this.defaultColumns,
    required this.columnLabel,
    required this.editBoard,
    required this.replyLabel,
    required this.lastColumnCannotDelete,
  });

  final String empty;
  final String createButton;
  final String nameHint;
  final String privateSwitch;
  final String privateHint;

  /// 名前が空のまま「作る」を押した時に、入力欄の下へ出す案内。
  final String nameRequired;

  /// カードを開いている時の、左のパネルの「看板へ戻る」。
  final String backToBoard;

  /// 内寄合にするスイッチ（2026-12-02）。
  final String privateRoomSwitch;

  /// お触れ（2026-12-02）。
  final String announceSwitch;
  final String announceHint;
  final String announceBanner;
  final String announceOff;

  /// 「＋」のプルダウンに出す、お触れの名前。
  final String noticeName;

  /// 見られる人を選ぶ一覧の見出し（ロール・メンバー）。
  final String rolesTitle;
  final String membersSection;
  final String membersTitle;
  final String membersEdit;
  final String cancel;
  final String save;
  final String delete;
  final String rename;
  final String Function(String name) deleteBoardConfirm;
  final String deleteCardConfirm;
  final String Function(String name) deleteColumnConfirm;
  final String addColumn;
  final String columnNameHint;
  final String addCard;
  final String cardTitleHint;
  final String Function(int n) repliesCount;
  final String noCards;
  final String back;

  /// 新しい談論に最初から付ける看板の名前（左から）。
  final List<String> defaultColumns;
  final String columnLabel;
  final String editBoard;
  final String replyLabel;
  final String lastColumnCannotDelete;

  static const japanese = BoardStrings(
    empty: 'まだ有りません。「＋」から作れます',
    createButton: '作る',
    nameHint: '名前',
    privateSwitch: '内談論にする',
    privateHint: '選んだ人だけが見られます',
    nameRequired: '名前を入力してください',
    backToBoard: '看板へ戻る',
    privateRoomSwitch: '内寄合にする',
    announceSwitch: 'お触れにする',
    announceHint: '投稿できる人を限ります。他の人は読むことと、リアクションだけ出来ます',
    announceBanner: 'この寄合は、投稿できる人が限られています',
    announceOff: '通常の寄合に戻す',
    noticeName: 'お触れ',
    rolesTitle: 'ロール',
    membersSection: 'メンバー',
    membersTitle: '見られる人',
    membersEdit: '見られる人を変える',
    cancel: 'キャンセル',
    save: '保存',
    delete: '削除',
    rename: '名前を変える',
    deleteBoardConfirm: _jaDeleteBoard,
    deleteCardConfirm: 'この話題と返信を削除しますか？',
    deleteColumnConfirm: _jaDeleteColumn,
    addColumn: '看板を足す',
    columnNameHint: '看板の名前',
    addCard: '話題を足す',
    cardTitleHint: '話題の題名',
    repliesCount: _jaReplies,
    noCards: '話題が有りません',
    back: '戻る',
    defaultColumns: ['未着手', '進行中', '完了'],
    columnLabel: '看板',
    editBoard: '設定',
    replyLabel: '返信',
    lastColumnCannotDelete: '最後の看板は削除できません',
  );

  static const english = BoardStrings(
    empty: 'Nothing here yet. Use + to create one',
    createButton: 'Create',
    nameHint: 'Name',
    privateSwitch: 'Make it a Private Project Board',
    privateHint: 'Only the people you choose can see it',
    nameRequired: 'Please enter a name',
    backToBoard: 'Back to board',
    privateRoomSwitch: 'Make it a Private Room',
    announceSwitch: 'Make it a Notice Room',
    announceHint:
        'Only people with permission can post. Everyone else can read and react',
    announceBanner: 'Only people with permission can post in this room',
    announceOff: 'Make it a regular Room',
    noticeName: 'Notice Room',
    rolesTitle: 'Roles',
    membersSection: 'Members',
    membersTitle: 'Who can see it',
    membersEdit: 'Change who can see it',
    cancel: 'Cancel',
    save: 'Save',
    delete: 'Delete',
    rename: 'Rename',
    deleteBoardConfirm: _enDeleteBoard,
    deleteCardConfirm: 'Delete this topic and its replies?',
    deleteColumnConfirm: _enDeleteColumn,
    addColumn: 'Add a kanban',
    columnNameHint: 'Kanban name',
    addCard: 'Add a topic',
    cardTitleHint: 'Topic title',
    repliesCount: _enReplies,
    noCards: 'No topics',
    back: 'Back',
    defaultColumns: ['To do', 'In progress', 'Done'],
    columnLabel: 'Kanban',
    editBoard: 'Settings',
    replyLabel: 'Replies',
    lastColumnCannotDelete: 'The last kanban cannot be deleted',
  );

  static const french = BoardStrings(
    empty: 'Rien pour le moment. Utilisez + pour en créer',
    createButton: 'Créer',
    nameHint: 'Nom',
    privateSwitch: 'En faire un tableau de projet privé',
    privateHint: 'Seules les personnes choisies peuvent le voir',
    nameRequired: 'Veuillez saisir un nom',
    backToBoard: 'Retour au tableau',
    privateRoomSwitch: 'En faire un salon privé',
    announceSwitch: 'En faire un salon d’avis',
    announceHint:
        'Seules les personnes autorisées peuvent publier. Les autres peuvent lire et réagir',
    announceBanner:
        'Seules les personnes autorisées peuvent publier dans ce salon',
    announceOff: 'Revenir à un salon ordinaire',
    noticeName: 'Salon d’avis',
    rolesTitle: 'Rôles',
    membersSection: 'Membres',
    membersTitle: 'Qui peut le voir',
    membersEdit: 'Changer qui peut le voir',
    cancel: 'Annuler',
    save: 'Enregistrer',
    delete: 'Supprimer',
    rename: 'Renommer',
    deleteBoardConfirm: _frDeleteBoard,
    deleteCardConfirm: 'Supprimer ce sujet et ses réponses ?',
    deleteColumnConfirm: _frDeleteColumn,
    addColumn: 'Ajouter un kanban',
    columnNameHint: 'Nom du kanban',
    addCard: 'Ajouter un sujet',
    cardTitleHint: 'Titre du sujet',
    repliesCount: _frReplies,
    noCards: 'Aucun sujet',
    back: 'Retour',
    defaultColumns: ['À faire', 'En cours', 'Terminé'],
    columnLabel: 'Kanban',
    editBoard: 'Réglages',
    replyLabel: 'Réponses',
    lastColumnCannotDelete: 'Le dernier kanban ne peut pas être supprimé',
  );
}

String _jaDeleteBoard(String name) => '「$name」を、話題と返信ごと削除しますか？';
String _jaDeleteColumn(String name) => '看板「$name」を削除しますか？ 中の話題は、先頭の看板に移ります';
String _jaReplies(int n) => '返信$n件';
String _enDeleteBoard(String name) =>
    'Delete "$name" with all its topics and replies?';
String _enDeleteColumn(String name) =>
    'Delete the kanban "$name"? Its topics move to the first kanban';
String _enReplies(int n) => n == 1 ? '1 reply' : '$n replies';
String _frDeleteBoard(String name) =>
    'Supprimer « $name » avec tous ses sujets et réponses ?';
String _frDeleteColumn(String name) =>
    'Supprimer le kanban « $name » ? Ses sujets passent dans le premier kanban';
String _frReplies(int n) => n <= 1 ? '$n réponse' : '$n réponses';

final boardStringsProvider = Provider<BoardStrings>((ref) {
  return switch (ref.watch(appLocaleProvider)) {
    AppLocale.japanese => BoardStrings.japanese,
    AppLocale.britishEnglish => BoardStrings.english,
    AppLocale.french => BoardStrings.french,
  };
});
