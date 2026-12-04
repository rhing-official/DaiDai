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
    standardHint: '軽く圧縮して送ります。速く届きます。',
    losslessHint: '画質を落とさず、PNGで送ります。標準より容量が大きくなります。',
    originalHint: '元のファイルのまま送ります。',
    kiwamiOnlyBody: '可逆圧縮と原本での送信は、極みの機能です。',
  );

  static const english = AttachmentQualityStrings(
    photosAndVideos: 'Photos & videos',
    settingsTitle: 'Image quality when sending',
    standard: 'Standard',
    lossless: 'Lossless',
    original: 'Original',
    standardHint: 'Lightly compressed. Arrives quickly.',
    losslessHint: 'Sent as PNG with no loss of quality. Larger than Standard.',
    originalHint: 'Sent as the original file.',
    kiwamiOnlyBody: 'Lossless and original sending are Premium features.',
  );

  static const french = AttachmentQualityStrings(
    photosAndVideos: 'Photos et vidéos',
    settingsTitle: 'Qualité des images envoyées',
    standard: 'Standard',
    lossless: 'Sans perte',
    original: 'Original',
    standardHint: 'Légèrement compressée. Arrive vite.',
    losslessHint:
        'Envoyée en PNG, sans perte de qualité. Plus lourde que Standard.',
    originalHint: 'Envoyée telle quelle.',
    kiwamiOnlyBody: 'L’envoi sans perte et en original est réservé à Premium.',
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
