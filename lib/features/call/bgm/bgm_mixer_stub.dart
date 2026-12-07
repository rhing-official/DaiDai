import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import 'sound_effect_channel.dart';

/// Web以外。BGMは未対応（ボタンを出さない）。効果音（サウンドボード）は、Androidだけ
/// ネイティブで送信音声へ足す（2026-12-07）。
class BgmMixer {
  static bool get isSupported => false;

  static bool get isEffectSupported => SoundEffectChannel.isSupported;

  /// 送る音声を別のトラックへ差し替える方式か。ネイティブは、マイクの音声へ直接足す。
  bool get replacesTrack => false;

  final Set<Timer> _effectTimers = {};

  void attach(MediaStreamTrack mic) {}
  MediaStreamTrack? outputFor(String peerId) => null;
  void setSendVolume(String peerId, double value) {}
  void removePeer(String peerId) {}
  Future<void> play(
    Uint8List bytes,
    String mimeType, {
    void Function()? onEnded,
  }) async {}
  Future<void> stop({bool fade = true}) async {}
  Duration get position => Duration.zero;
  Duration? get duration => null;
  void seek(Duration to) {}
  bool get paused => true;
  Future<void> pause() async {}
  Future<void> resume() async {}
  set volume(double value) {}
  set effectVolume(double value) {
    if (isEffectSupported) unawaited(SoundEffectChannel.setVolume(value));
  }

  /// 効果音を1回鳴らす。鳴り終わる頃に[onEnded]。鳴らせなければ例外。
  Future<void> playEffect(
    String key,
    Uint8List bytes, {
    double gain = 1.0,
    void Function()? onEnded,
  }) async {
    if (!isEffectSupported) return;
    final length = await SoundEffectChannel.play(key, bytes, gain);
    if (length == null) throw StateError('sound effect failed');
    late final Timer timer;
    timer = Timer(length, () {
      _effectTimers.remove(timer);
      onEnded?.call();
    });
    _effectTimers.add(timer);
  }

  void dispose() {
    for (final timer in _effectTimers) {
      timer.cancel();
    }
    _effectTimers.clear();
    if (isEffectSupported) unawaited(SoundEffectChannel.release());
  }
}
