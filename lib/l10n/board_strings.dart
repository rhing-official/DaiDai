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
    required this.privateRoomSwitch,
    required this.noticeReadOnly,
    required this.noticeReadOnlyDm,
    required this.noticeFailed,
    required this.deleteNoticeConfirm,
    required this.noticeName,
    required this.privateNoticeSwitch,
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
    required this.dueTitle,
    required this.assigneesTitle,
    required this.dueClear,
    required this.dueLabel,
  });

  final String empty;
  final String createButton;
  final String nameHint;
  final String privateSwitch;
  final String privateHint;

  /// 名前が空のまま「作る」を押した時に、入力欄の下へ出す案内。
  final String nameRequired;

  /// 内寄合にするスイッチ（2026-12-02）。
  final String privateRoomSwitch;

  /// お触れ（2026-12-02）。
  final String noticeReadOnly;

  /// 一対のお触れで、作っていない側に出す案内。
  final String noticeReadOnlyDm;

  /// お触れの作成・変更・削除に失敗した時のバナー。
  final String noticeFailed;
  final String Function(String name) deleteNoticeConfirm;

  /// 「＋」のプルダウンに出す、お触れの名前。
  final String noticeName;
  final String privateNoticeSwitch;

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

  /// 新しい談論に最初から付ける状態の名前（左から）。
  final List<String> defaultColumns;
  final String columnLabel;
  final String editBoard;
  final String replyLabel;
  final String lastColumnCannotDelete;

  /// 期限を選ぶポップアップの題（2026-12-22）。
  final String dueTitle;

  /// 担当者を選ぶポップアップの題（2026-12-22）。
  final String assigneesTitle;

  /// 付けた期限を外す操作の文言。
  final String dueClear;

  /// 期限の表示。日付と時刻を、その言語の並びで整える。
  final String Function(DateTime due) dueLabel;

  static const japanese = BoardStrings(
    empty: 'まだ有りません。「＋」から作れます',
    createButton: '作る',
    nameHint: '名前',
    privateSwitch: '内談論にする',
    privateHint: '選んだ人だけが見られます',
    nameRequired: '名前を入力してください',
    privateRoomSwitch: '内寄合にする',
    noticeReadOnly: 'このお触れは、投稿できる人が限られています',
    noticeReadOnlyDm: 'お触れを作った人だけが投稿できます',
    noticeFailed: '操作に失敗しました。権限や通信を確かめて、もう一度お試しください',
    deleteNoticeConfirm: _jaDeleteNotice,
    noticeName: 'お触れ',
    privateNoticeSwitch: '内お触れにする',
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
    addColumn: '状態を足す',
    columnNameHint: '状態の名前',
    addCard: '話題を足す',
    cardTitleHint: '話題の題名',
    repliesCount: _jaReplies,
    noCards: '話題が有りません',
    back: '戻る',
    defaultColumns: ['未着手', '進行中', '完了'],
    columnLabel: '状態',
    editBoard: '設定',
    replyLabel: '返信',
    lastColumnCannotDelete: '最後の状態は削除できません',
    dueTitle: '期限',
    assigneesTitle: '担当者',
    dueClear: '期限を外す',
    dueLabel: _jaDue,
  );

  static const english = BoardStrings(
    empty: 'Nothing here yet. Use + to create one',
    createButton: 'Create',
    nameHint: 'Name',
    privateSwitch: 'Make it a Private Project Board',
    privateHint: 'Only the people you choose can see it',
    nameRequired: 'Please enter a name',
    privateRoomSwitch: 'Make it a Private Room',
    noticeReadOnly: 'Only people with permission can post in this Notice Room',
    noticeReadOnlyDm:
        'Only the person who created this Notice Room can post in it',
    noticeFailed:
        'That did not work. Check your permissions and connection, then try again',
    deleteNoticeConfirm: _enDeleteNotice,
    noticeName: 'Notice Room',
    privateNoticeSwitch: 'Make it a Private Notice Room',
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
    addColumn: 'Add a status',
    columnNameHint: 'Status name',
    addCard: 'Add a topic',
    cardTitleHint: 'Topic title',
    repliesCount: _enReplies,
    noCards: 'No topics',
    back: 'Back',
    defaultColumns: ['To do', 'In progress', 'Done'],
    columnLabel: 'Status',
    editBoard: 'Settings',
    replyLabel: 'Replies',
    lastColumnCannotDelete: 'The last status cannot be deleted',
    dueTitle: 'Due date',
    assigneesTitle: 'Assignees',
    dueClear: 'Remove the due date',
    dueLabel: _enDue,
  );

  static const french = BoardStrings(
    empty: 'Rien pour le moment. Utilisez + pour en créer',
    createButton: 'Créer',
    nameHint: 'Nom',
    privateSwitch: 'En faire un tableau de projet privé',
    privateHint: 'Seules les personnes choisies peuvent le voir',
    nameRequired: 'Veuillez saisir un nom',
    privateRoomSwitch: 'En faire un salon privé',
    noticeReadOnly:
        'Seules les personnes autorisées peuvent publier dans ce salon d’avis',
    noticeReadOnlyDm:
        'Seule la personne qui a créé ce salon d’avis peut y publier',
    deleteNoticeConfirm: _frDeleteNotice,
    noticeFailed:
        'Échec de l’opération. Vérifiez vos droits et votre connexion, puis réessayez',
    noticeName: 'Salon d’avis',
    privateNoticeSwitch: 'En faire un salon d’avis privé',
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
    addColumn: 'Ajouter un statut',
    columnNameHint: 'Nom du statut',
    addCard: 'Ajouter un sujet',
    cardTitleHint: 'Titre du sujet',
    repliesCount: _frReplies,
    noCards: 'Aucun sujet',
    back: 'Retour',
    defaultColumns: ['À faire', 'En cours', 'Terminé'],
    columnLabel: 'Statut',
    editBoard: 'Réglages',
    replyLabel: 'Réponses',
    lastColumnCannotDelete: 'Le dernier statut ne peut pas être supprimé',
    dueTitle: 'Échéance',
    assigneesTitle: 'Responsables',
    dueClear: "Retirer l'échéance",
    dueLabel: _frDue,
  );
}

String _jaDeleteNotice(String name) => '「$name」を、投稿ごと削除しますか？';
String _enDeleteNotice(String name) => 'Delete “$name” and all its posts?';
String _frDeleteNotice(String name) =>
    'Supprimer « $name » et toutes ses publications ?';
String _jaDeleteBoard(String name) => '「$name」を、話題と返信ごと削除しますか？';
String _jaDeleteColumn(String name) => '状態「$name」を削除しますか？ 中の話題は、先頭の状態に移ります';
String _two(int n) => n.toString().padLeft(2, '0');

String _jaDue(DateTime d) =>
    '期限 ${d.month}/${d.day} ${_two(d.hour)}:${_two(d.minute)}';

String _enDue(DateTime d) =>
    'Due ${d.day}/${d.month} ${_two(d.hour)}:${_two(d.minute)}';

String _frDue(DateTime d) =>
    'Échéance ${d.day}/${d.month} ${_two(d.hour)}:${_two(d.minute)}';

String _jaReplies(int n) => '返信$n件';
String _enDeleteBoard(String name) =>
    'Delete "$name" with all its topics and replies?';
String _enDeleteColumn(String name) =>
    'Delete the status "$name"? Its topics move to the first status';
String _enReplies(int n) => n == 1 ? '1 reply' : '$n replies';
String _frDeleteBoard(String name) =>
    'Supprimer « $name » avec tous ses sujets et réponses ?';
String _frDeleteColumn(String name) =>
    'Supprimer le statut « $name » ? Ses sujets passent dans le premier statut';
String _frReplies(int n) => n <= 1 ? '$n réponse' : '$n réponses';

final boardStringsProvider = Provider<BoardStrings>((ref) {
  return switch (ref.watch(appLocaleProvider)) {
    AppLocale.japanese => BoardStrings.japanese,
    AppLocale.britishEnglish => BoardStrings.english,
    AppLocale.french => BoardStrings.french,
  };
});
