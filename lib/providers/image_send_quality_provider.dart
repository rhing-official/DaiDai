import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/image_send_quality.dart';

const _prefsKey = 'imageSendQuality';

/// 画像の送信品質の既定値（2026-12-04）。端末ごとに`SharedPreferences`へ保存する。無料の人が
/// 値を持っていても、送る時は[effectiveImageSendQuality]で標準に戻る。
class ImageSendQualityNotifier extends Notifier<ImageSendQuality> {
  @override
  ImageSendQuality build() {
    _load();
    // 極みに登録した人は、選ぶまで原本。極みでない人は、送る時に標準へ戻る。
    return ImageSendQuality.original;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefsKey);
    if (saved != null) state = ImageSendQuality.fromName(saved);
  }

  Future<void> set(ImageSendQuality value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, value.name);
  }
}

final imageSendQualityProvider =
    NotifierProvider<ImageSendQualityNotifier, ImageSendQuality>(
      ImageSendQualityNotifier.new,
    );

/// 実際に使う品質。極みでなければ、設定の値に関わらず標準。
ImageSendQuality effectiveImageSendQuality(
  ImageSendQuality chosen, {
  required bool isKiwami,
}) => isKiwami ? chosen : ImageSendQuality.standard;
