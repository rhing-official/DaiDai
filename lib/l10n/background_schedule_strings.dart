import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_locale_provider.dart';
import 'app_locale.dart';

/// 背景色の時間割の文言（2026-12-05）。日本語・英語（en-GB）・フランス語。
class BackgroundScheduleStrings {
  const BackgroundScheduleStrings({
    required this.title,
    required this.subtitle,
    required this.addEntry,
    required this.limitReached,
    required this.invalidColor,
    required this.hint,
    required this.pickColor,
    required this.delete,
    required this.kiwamiOnlyBody,
  });

  final String title;
  final String subtitle;
  final String addEntry;
  final String limitReached;
  final String invalidColor;
  final String hint;
  final String pickColor;
  final String delete;

  /// プリセット以外の背景色を自作するのは、極みの機能（2026-12-05）。
  final String kiwamiOnlyBody;

  static const japanese = BackgroundScheduleStrings(
    title: '時間割',
    subtitle: '時刻ごとに、背景色を自動で切り替えます。オンの間は、上のカラーコードより優先されます。',
    addEntry: '時刻と色を足す',
    limitReached: 'これ以上は足せません。',
    invalidColor: '6桁のカラーコードで入力してください。',
    hint: '各項目は、次の項目の開始時刻まで続きます。',
    pickColor: '色を選択',
    delete: '削除',
    kiwamiOnlyBody: '背景色を自分で作るのは、極みの機能です。プリセットの色は、誰でも使えます。',
  );

  static const english = BackgroundScheduleStrings(
    title: 'Schedule',
    subtitle:
        'Changes the background colour automatically by time of day. While on, it takes priority over the colour code above.',
    addEntry: 'Add a time and colour',
    limitReached: 'No more can be added.',
    invalidColor: 'Enter a 6-digit colour code.',
    hint: 'Each entry lasts until the next one starts.',
    pickColor: 'Choose a colour',
    delete: 'Delete',
    kiwamiOnlyBody:
        'Creating your own background colour is a Premium feature. The preset colours are free for everyone.',
  );

  static const french = BackgroundScheduleStrings(
    title: 'Horaire',
    subtitle:
        'Change automatiquement la couleur de fond selon l’heure. Tant qu’il est activé, il prime sur le code couleur ci-dessus.',
    addEntry: 'Ajouter une heure et une couleur',
    limitReached: 'Impossible d’en ajouter davantage.',
    invalidColor: 'Saisissez un code couleur à 6 chiffres.',
    hint: 'Chaque entrée dure jusqu’au début de la suivante.',
    pickColor: 'Choisir une couleur',
    delete: 'Supprimer',
    kiwamiOnlyBody:
        'Créer votre propre couleur de fond est réservé à Premium. Les couleurs prédéfinies sont ouvertes à tous.',
  );
}

final backgroundScheduleStringsProvider = Provider<BackgroundScheduleStrings>((
  ref,
) {
  return switch (ref.watch(appLocaleProvider)) {
    AppLocale.japanese => BackgroundScheduleStrings.japanese,
    AppLocale.britishEnglish => BackgroundScheduleStrings.english,
    AppLocale.french => BackgroundScheduleStrings.french,
  };
});
