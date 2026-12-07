/// マイクのミュートを送信へ反映する（2026-12-07、一対と広場で共通にした）。
///
/// 普通のミュートは、音声トラックを無効にする。ただし、Androidでトラックの音声へ別の音を足して
/// いる間は、無効にするとその音まで止まるので、トラックは有効のまま、ネイティブ側で声だけを
/// 無音にする。対象は、画面共有の端末の再生音と、サウンドボードの効果音。
///
/// 声が漏れないように、ミュート中は、先にトラックを無効にしてから、ネイティブの無音化が済んだ時
/// だけ有効に戻す。無音化に失敗したら、無効のままにする。
class MicMuteApplier {
  MicMuteApplier({
    required this.muted,
    required this.screenAudioOn,
    required this.setTrackEnabled,
    required this.setScreenMicMuted,
    required this.setEffectMicMuted,
  });

  final bool Function() muted;
  final bool Function() screenAudioOn;
  final void Function(bool enabled) setTrackEnabled;
  final Future<void> Function(bool muted) setScreenMicMuted;
  final Future<bool> Function(bool muted) setEffectMicMuted;

  bool _effectsPlaying = false;
  int _generation = 0;
  Future<void> _queue = Future.value();

  Future<void> setEffectsPlaying(bool playing) {
    _effectsPlaying = playing;
    return apply();
  }

  Future<void> apply() {
    final generation = ++_generation;
    // 画面共有の再生音を送っている間は、そちらの仕組みが声を無音にする。
    final screen = screenAudioOn();
    setTrackEnabled(screen || !muted());
    return _queue = _queue.then((_) async {
      if (generation != _generation) return;
      await setScreenMicMuted(screen && muted());
      if (!screen && muted() && _effectsPlaying) {
        final silenced = await setEffectMicMuted(true);
        if (silenced && generation == _generation) setTrackEnabled(true);
      } else {
        await setEffectMicMuted(false);
      }
    });
  }
}
