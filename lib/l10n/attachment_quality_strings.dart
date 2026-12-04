import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/image_send_quality.dart';
import '../providers/app_locale_provider.dart';
import 'app_locale.dart';

/// 添付の画像の送信品質と、スマホの「写真・動画」の文言（2026-12-04）。日本語・英語（en-GB）・
/// フランス語。
class AttachmentQualityStrings {
  const AttachmentQualityStrings({
    required this.photosAndVideos,
    required this.settingsTitle,
    required this.standard,
    required this.lossless,
    required this.original,
    required this.standardHint,
    required this.losslessHint,
    required this.originalHint,
    required this.kiwamiOnlyBody,
    required this.trayLabel,
  });

  final String photosAndVideos;
  final String settingsTitle;
  final String standard;
  final String lossless;
  final String original;
  final String standardHint;
  final String losslessHint;
  final String originalHint;
  final String kiwamiOnlyBody;
  final String trayLabel;

  String nameOf(ImageSendQuality q) => switch (q) {
    ImageSendQuality.standard => standard,
    ImageSendQuality.lossless => lossless,
    ImageSendQuality.original => original,
  };

  String hintOf(ImageSendQuality q) => switch (q) {
    ImageSendQuality.standard => standardHint,
    ImageSendQuality.lossless => losslessHint,
    ImageSendQuality.original => originalHint,
  };

  static const japanese = AttachmentQualityStrings(
    photosAndVideos: '写真・動画',
    settingsTitle: '画像の送信品質',
    standard: '標準',
    lossless: '可逆圧縮',
    original: '原本',
    standardHint: '長辺1600px以内のWebPに圧縮して送ります。容量が小さく、速く届きます。',
    losslessHint: 'PNGに変換して送ります。画素は1つも変わりません。写真は、元より容量が大きくなります。',
    originalHint: '元のファイルのまま送ります。容量が最も大きくなります。',
    kiwamiOnlyBody: '可逆圧縮と原本での送信は、極みの機能です。',
    trayLabel: '画質',
  );

  static const english = AttachmentQualityStrings(
    photosAndVideos: 'Photos & videos',
    settingsTitle: 'Image quality when sending',
    standard: 'Standard',
    lossless: 'Lossless',
    original: 'Original',
    standardHint:
        'Compressed to WebP, up to 1600 px on the long side. Small and quick to send.',
    losslessHint:
        'Converted to PNG. Not a single pixel changes. Photos become larger than the original.',
    originalHint: 'Sent as the original file. The largest size.',
    kiwamiOnlyBody: 'Lossless and original sending are Premium features.',
    trayLabel: 'Quality',
  );

  static const french = AttachmentQualityStrings(
    photosAndVideos: 'Photos et vidéos',
    settingsTitle: 'Qualité des images envoyées',
    standard: 'Standard',
    lossless: 'Sans perte',
    original: 'Original',
    standardHint:
        'Compressée en WebP, jusqu’à 1600 px sur le grand côté. Légère et rapide à envoyer.',
    losslessHint:
        'Convertie en PNG. Aucun pixel ne change. Les photos deviennent plus lourdes que l’original.',
    originalHint: 'Envoyée telle quelle. La taille la plus grande.',
    kiwamiOnlyBody: 'L’envoi sans perte et en original est réservé à Premium.',
    trayLabel: 'Qualité',
  );
}

final attachmentQualityStringsProvider = Provider<AttachmentQualityStrings>((
  ref,
) {
  return switch (ref.watch(appLocaleProvider)) {
    AppLocale.japanese => AttachmentQualityStrings.japanese,
    AppLocale.britishEnglish => AttachmentQualityStrings.english,
    AppLocale.french => AttachmentQualityStrings.french,
  };
});
