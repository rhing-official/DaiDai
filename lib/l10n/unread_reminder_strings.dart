import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_locale_provider.dart';
import 'app_locale.dart';

/// 未読の再通知の文言（2026-12-22）。日本語・英語（en-GB）・フランス語。
class UnreadReminderStrings {
  const UnreadReminderStrings({
    required this.groupTitle,
    required this.hoursLabel,
    required this.hoursOff,
    required this.hoursOption,
    required this.hoursHint,
    required this.quietTitle,
    required this.quietSubtitle,
    required this.quietStart,
    required this.quietEnd,
    required this.needsPush,
  });

  final String groupTitle;
  final String hoursLabel;
  final String hoursOff;

  /// 「3時間後」のような、選択肢の文言。
  final String Function(int hours) hoursOption;
  final String hoursHint;
  final String quietTitle;
  final String quietSubtitle;
  final String quietStart;
  final String quietEnd;
  final String needsPush;

  static final japanese = UnreadReminderStrings(
    groupTitle: '未読の再通知',
    hoursLabel: '再通知までの時間',
    hoursOff: '再通知しない',
    hoursOption: (h) => '$h時間後',
    hoursHint: '読まないまま時間が過ぎたメッセージを、1回だけ、もう一度通知します。ミュートした語らいは対象外です。',
    quietTitle: '再通知を拒む時間帯',
    quietSubtitle: 'この時間帯の間は、再通知を送りません。時間帯が終わった後に、まだ読んでいなければ送ります。',
    quietStart: '始まり',
    quietEnd: '終わり',
    needsPush: 'プッシュ通知がオフの間は、再通知も届きません。',
  );

  static final english = UnreadReminderStrings(
    groupTitle: 'Unread reminders',
    hoursLabel: 'Remind me after',
    hoursOff: 'Do not remind',
    hoursOption: (h) => h == 1 ? '1 hour' : '$h hours',
    hoursHint:
        'Notifies you once more about messages you have not read after this time. Muted conversations are not included.',
    quietTitle: 'Quiet hours for reminders',
    quietSubtitle:
        'No reminders are sent during this time. If a message is still unread when it ends, the reminder is sent then.',
    quietStart: 'From',
    quietEnd: 'Until',
    needsPush: 'Reminders do not arrive while push notifications are off.',
  );

  static final french = UnreadReminderStrings(
    groupTitle: 'Rappels de messages non lus',
    hoursLabel: 'Me rappeler après',
    hoursOff: 'Ne pas me rappeler',
    hoursOption: (h) => h == 1 ? '1 heure' : '$h heures',
    hoursHint:
        'Vous prévient une seule fois de plus pour les messages non lus après ce délai. Les conversations en sourdine sont exclues.',
    quietTitle: 'Plage de silence des rappels',
    quietSubtitle:
        'Aucun rappel n’est envoyé pendant cette plage. Si un message est encore non lu à la fin, le rappel est envoyé à ce moment.',
    quietStart: 'De',
    quietEnd: 'Jusqu’à',
    needsPush:
        'Les rappels n’arrivent pas tant que les notifications push sont désactivées.',
  );
}

final unreadReminderStringsProvider = Provider<UnreadReminderStrings>((ref) {
  return switch (ref.watch(appLocaleProvider)) {
    AppLocale.japanese => UnreadReminderStrings.japanese,
    AppLocale.britishEnglish => UnreadReminderStrings.english,
    AppLocale.french => UnreadReminderStrings.french,
  };
});
