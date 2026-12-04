import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

/// Web以外のノイズ除去（RNNoise）。Androidだけ、`flutter_webrtc`のパッチ版（`third_party/`）の
/// 録音バッファへ、ネイティブ（NDK）のRNNoiseをかける（2026-12-04）。マイクのトラック自体は
/// 差し替えず、ネイティブ側で、BGMや画面共有を足す前の音へ適用するだけ。
/// それ以外のOSは使えず、何もしない。
class MicDenoiser {
  MicDenoiser._();

  static const _channel = MethodChannel('jp.rhing.daidai/denoise');

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// ネイティブのノイズ除去を入れる。入れられなければnull（生の音のまま使う）。
  static Future<MicDenoiser?> attach(MediaStream stream) async {
    if (!isSupported) return null;
    try {
      final ok = await _channel.invokeMethod<bool>('setEnabled', {'on': true});
      return ok == true ? MicDenoiser._() : null;
    } catch (e) {
      debugPrint('Call: ノイズ除去を入れられない $e');
      return null;
    }
  }

  Future<void> dispose() async {
    try {
      await _channel.invokeMethod<bool>('setEnabled', {'on': false});
    } catch (_) {}
  }
}
