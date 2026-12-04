import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_locale_provider.dart';
import 'app_locale.dart';

/// 広場の招待リンクの管理と、リンクから開いた時の案内の文言（2026-12-04）。
/// 日本語・英語（en-GB）・フランス語。
class InviteLinkStrings {
  const InviteLinkStrings({
    required this.descriptionFree,
    required this.newLinkHeading,
    required this.expiryLabel,
    required this.maxUsesLabel,
    required this.expiryOption,
    required this.maxUsesOption,
    required this.createButton,
    required this.listHeading,
    required this.empty,
    required this.expiresOn,
    required this.noExpiry,
    required this.usesLeft,
    required this.usesUnlimited,
    required this.statusRevoked,
    required this.statusExpired,
    required this.statusExhausted,
    required this.revoke,
    required this.revokeConfirmTitle,
    required this.revokeConfirmBody,
    required this.createFailed,
    required this.revokeFailed,
    required this.joinRevoked,
    required this.joinExpired,
    required this.joinExhausted,
    required this.legacyLink,
  });

  /// 承認が要らない広場での、ダイアログの説明。
  final String descriptionFree;
  final String newLinkHeading;
  final String expiryLabel;
  final String maxUsesLabel;

  /// 引数は日数。nullは無期限。
  final String Function(int? days) expiryOption;

  /// 引数は回数。nullは無制限。
  final String Function(int? uses) maxUsesOption;
  final String createButton;
  final String listHeading;
  final String empty;

  /// 引数は、地域の書式に直した日付。
  final String Function(String date) expiresOn;
  final String noExpiry;
  final String Function(int left) usesLeft;
  final String usesUnlimited;
  final String statusRevoked;
  final String statusExpired;
  final String statusExhausted;
  final String revoke;
  final String revokeConfirmTitle;
  final String revokeConfirmBody;
  final String createFailed;
  final String revokeFailed;
  final String joinRevoked;
  final String joinExpired;
  final String joinExhausted;

  /// 廃止した固定のリンクを開いた時の案内。
  final String legacyLink;

  static final japanese = InviteLinkStrings(
    descriptionFree: 'このリンクを知っている人が開くと、承認なしでこの広場に参加出来ます。',
    newLinkHeading: '新しいリンクを作る',
    expiryLabel: '期限',
    maxUsesLabel: '使える回数',
    expiryOption: (days) => days == null ? '無期限' : '$days日',
    maxUsesOption: (uses) => uses == null ? '無制限' : '$uses回',
    createButton: 'リンクを作る',
    listHeading: '発行したリンク',
    empty: 'まだリンクが有りません。上から作ってください。',
    expiresOn: (date) => '$dateまで',
    noExpiry: '期限なし',
    usesLeft: (left) => '残り$left回',
    usesUnlimited: '回数の上限なし',
    statusRevoked: '無効化済み',
    statusExpired: '期限切れ',
    statusExhausted: '上限に達しました',
    revoke: '無効化',
    revokeConfirmTitle: 'このリンクを無効化しますか',
    revokeConfirmBody: '無効化すると、このリンクとQRコードからは参加出来なくなります。元には戻せません。',
    createFailed: 'リンクを作れませんでした',
    revokeFailed: 'リンクを無効化出来ませんでした',
    joinRevoked: 'この招待リンクは無効化されています。広場の人に、新しいリンクを頼んでください。',
    joinExpired: 'この招待リンクは期限が切れています。広場の人に、新しいリンクを頼んでください。',
    joinExhausted: 'この招待リンクは、使える回数に達しました。広場の人に、新しいリンクを頼んでください。',
    legacyLink: 'この招待リンクは、古い形式なので使えなくなりました。広場の人に、新しいリンクを頼んでください。',
  );

  static final english = InviteLinkStrings(
    descriptionFree:
        'Anyone who opens this link can join this plaza without approval.',
    newLinkHeading: 'Create a new link',
    expiryLabel: 'Expiry',
    maxUsesLabel: 'Uses',
    expiryOption: (days) => days == null
        ? 'Never'
        : days == 1
        ? '1 day'
        : '$days days',
    maxUsesOption: (uses) => uses == null ? 'Unlimited' : '$uses uses',
    createButton: 'Create link',
    listHeading: 'Links you have made',
    empty: 'There are no links yet. Create one above.',
    expiresOn: (date) => 'Until $date',
    noExpiry: 'No expiry',
    usesLeft: (left) => '$left left',
    usesUnlimited: 'No limit on uses',
    statusRevoked: 'Revoked',
    statusExpired: 'Expired',
    statusExhausted: 'Limit reached',
    revoke: 'Revoke',
    revokeConfirmTitle: 'Revoke this link?',
    revokeConfirmBody:
        'Nobody will be able to join with this link or its QR code any more. This cannot be undone.',
    createFailed: 'Could not create the link',
    revokeFailed: 'Could not revoke the link',
    joinRevoked:
        'This invitation link has been revoked. Ask someone in the plaza for a new one.',
    joinExpired:
        'This invitation link has expired. Ask someone in the plaza for a new one.',
    joinExhausted:
        'This invitation link has reached its limit. Ask someone in the plaza for a new one.',
    legacyLink:
        'This invitation link uses an old format and no longer works. Ask someone in the plaza for a new one.',
  );

  static final french = InviteLinkStrings(
    descriptionFree:
        'Toute personne qui ouvre ce lien peut rejoindre cette place sans approbation.',
    newLinkHeading: 'Créer un nouveau lien',
    expiryLabel: 'Expiration',
    maxUsesLabel: 'Utilisations',
    expiryOption: (days) => days == null
        ? 'Jamais'
        : days == 1
        ? '1 jour'
        : '$days jours',
    maxUsesOption: (uses) => uses == null ? 'Illimitées' : '$uses utilisations',
    createButton: 'Créer le lien',
    listHeading: 'Liens créés',
    empty: 'Aucun lien pour le moment. Créez-en un ci-dessus.',
    expiresOn: (date) => 'Jusqu’au $date',
    noExpiry: 'Sans expiration',
    usesLeft: (left) => '$left restantes',
    usesUnlimited: 'Utilisations illimitées',
    statusRevoked: 'Révoqué',
    statusExpired: 'Expiré',
    statusExhausted: 'Limite atteinte',
    revoke: 'Révoquer',
    revokeConfirmTitle: 'Révoquer ce lien ?',
    revokeConfirmBody:
        'Plus personne ne pourra rejoindre la place avec ce lien ou son code QR. Cette action est irréversible.',
    createFailed: 'Impossible de créer le lien',
    revokeFailed: 'Impossible de révoquer le lien',
    joinRevoked:
        'Ce lien d’invitation a été révoqué. Demandez-en un nouveau à quelqu’un de la place.',
    joinExpired:
        'Ce lien d’invitation a expiré. Demandez-en un nouveau à quelqu’un de la place.',
    joinExhausted:
        'Ce lien d’invitation a atteint sa limite. Demandez-en un nouveau à quelqu’un de la place.',
    legacyLink:
        'Ce lien d’invitation utilise un ancien format et ne fonctionne plus. Demandez-en un nouveau à quelqu’un de la place.',
  );
}

final inviteLinkStringsProvider = Provider<InviteLinkStrings>((ref) {
  return switch (ref.watch(appLocaleProvider)) {
    AppLocale.japanese => InviteLinkStrings.japanese,
    AppLocale.britishEnglish => InviteLinkStrings.english,
    AppLocale.french => InviteLinkStrings.french,
  };
});
