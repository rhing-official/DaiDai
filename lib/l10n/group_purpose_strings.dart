import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/group_purpose.dart';
import '../providers/app_locale_provider.dart';
import 'app_locale.dart';

/// 広場を作る時の用途の選択の文言（2026-12-04）。日本語・英語（en-GB）・フランス語。
class GroupPurposeStrings {
  const GroupPurposeStrings({
    required this.label,
    required this.none,
    required this.friends,
    required this.family,
    required this.school,
    required this.work,
    required this.noneHint,
    required this.friendsHint,
    required this.familyHint,
    required this.schoolHint,
    required this.workHint,
  });

  final String label;
  final String none;
  final String friends;
  final String family;
  final String school;
  final String work;
  final String noneHint;
  final String friendsHint;
  final String familyHint;
  final String schoolHint;
  final String workHint;

  String nameOf(GroupPurpose purpose) => switch (purpose) {
    GroupPurpose.none => none,
    GroupPurpose.friends => friends,
    GroupPurpose.family => family,
    GroupPurpose.school => school,
    GroupPurpose.work => work,
  };

  String hintOf(GroupPurpose purpose) => switch (purpose) {
    GroupPurpose.none => noneHint,
    GroupPurpose.friends => friendsHint,
    GroupPurpose.family => familyHint,
    GroupPurpose.school => schoolHint,
    GroupPurpose.work => workHint,
  };

  static const japanese = GroupPurposeStrings(
    label: '用途',
    none: '指定しない',
    friends: '友達',
    family: '家族',
    school: '学校',
    work: '会社',
    noneHint: '全員に、招待リンクの作成・BGM・カードの編集・談論の管理を許します。',
    friendsHint: '全員が対等です。招待リンク・寄合・談論・カード・絵文字の管理と、お触れへの投稿を、全員に許します。',
    familyHint: '全員が対等です。招待リンク・寄合・談論・カード・絵文字の管理と、お触れへの投稿を、全員に許します。',
    schoolHint: '管理は長が行います。全員には、談論の管理とBGMだけを許します。',
    workHint: '管理は長が行います。全員には、談論の管理だけを許します。',
  );

  static const english = GroupPurposeStrings(
    label: 'Purpose',
    none: 'Not specified',
    friends: 'Friends',
    family: 'Family',
    school: 'School',
    work: 'Work',
    noneHint:
        'Everyone can create invitation links, play BGM, edit the card and manage boards.',
    friendsHint:
        'Everyone is equal. Everyone can create invitation links and manage rooms, boards, the card and emoji, and can post notices.',
    familyHint:
        'Everyone is equal. Everyone can create invitation links and manage rooms, boards, the card and emoji, and can post notices.',
    schoolHint:
        'The owner manages the plaza. Everyone can only manage boards and play BGM.',
    workHint: 'The owner manages the plaza. Everyone can only manage boards.',
  );

  static const french = GroupPurposeStrings(
    label: 'Usage',
    none: 'Non précisé',
    friends: 'Amis',
    family: 'Famille',
    school: 'École',
    work: 'Travail',
    noneHint:
        'Tout le monde peut créer des liens d’invitation, lancer la musique, modifier la carte et gérer les tableaux.',
    friendsHint:
        'Tout le monde est à égalité. Chacun peut créer des liens d’invitation, gérer les salons, les tableaux, la carte et les émojis, et publier des avis.',
    familyHint:
        'Tout le monde est à égalité. Chacun peut créer des liens d’invitation, gérer les salons, les tableaux, la carte et les émojis, et publier des avis.',
    schoolHint:
        'Le propriétaire gère la place. Chacun peut seulement gérer les tableaux et lancer la musique.',
    workHint:
        'Le propriétaire gère la place. Chacun peut seulement gérer les tableaux.',
  );
}

final groupPurposeStringsProvider = Provider<GroupPurposeStrings>((ref) {
  return switch (ref.watch(appLocaleProvider)) {
    AppLocale.japanese => GroupPurposeStrings.japanese,
    AppLocale.britishEnglish => GroupPurposeStrings.english,
    AppLocale.french => GroupPurposeStrings.french,
  };
});
