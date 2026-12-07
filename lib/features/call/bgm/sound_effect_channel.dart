import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Androidの効果音のネイティブ（`SoundEffectMixer.java`）の窓口（2026-12-07）。Android以外と
/// Webでは何もしない。
class SoundEffectChannel {
  static const _channel = MethodChannel('jp.rhing.daidai/soundboard');

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// 鳴らした音の長さ。鳴らせなければnull。
  static Future<Duration?> play(
    String key,
    Uint8List bytes,
    double gain,
  ) async {
    if (!isSupported) return null;
    final ms = await _channel.invokeMethod<int>('play', {
      'key': key,
      'bytes': bytes,
      'gain': gain,
    });
    return ms == null || ms < 0 ? null : Duration(milliseconds: ms);
  }

  static Future<void> setVolume(double value) =>
      _invoke('setVolume', {'value': value});

  /// 送信する声だけを無音にする（効果音は送る）。成功したらtrue。
  static Future<bool> setMicMuted(bool muted) async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('setMicMuted', {
            'muted': muted,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// 通話の終わり。音を止め、声の無音化を解く。
  static Future<void> release() async {
    await _invoke('stopAll');
    await setMicMuted(false);
  }

  static Future<void> _invoke(String method, [Object? arguments]) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } catch (_) {
      // 通話の部品が既に無い等。
    }
  }
}
