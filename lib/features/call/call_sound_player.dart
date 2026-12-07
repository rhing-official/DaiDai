import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import 'call_sounds.dart';

/// 通話中の効果音（着信音・呼出音・入退室ブリップ）再生をまとめる。
/// 用途毎に専用の`AudioPlayer`を持つことで、同時に発生しても
/// （例: 入室直後に別の人が退室）互いの再生を打ち切らないようにする。
class CallSoundPlayer {
  /// [createPlayer]は、テストで再生器を差し替える為のもの。
  CallSoundPlayer({AudioPlayer Function() createPlayer = AudioPlayer.new})
    : _ringtonePlayer = createPlayer(),
      _callingPlayer = createPlayer(),
      _joinPlayer = createPlayer(),
      _leavePlayer = createPlayer(),
      _previewPlayer = createPlayer();

  final AudioPlayer _ringtonePlayer;
  final AudioPlayer _callingPlayer;
  final AudioPlayer _joinPlayer;
  final AudioPlayer _leavePlayer;
  final AudioPlayer _previewPlayer;

  /// 着信音・呼出音を止めた回数。再生の開始は準備を待つので、待つ間に[stopRingtone]が
  /// 呼ばれたかを、この値の変化で知る。知らずに再生すると、応答した後も鳴り続ける（2026-12-07）。
  int _stopCount = 0;

  /// 着信音・呼出音を鳴らしてよい状態か。止めた後に、次の再生を始めていれば真。
  bool _ringing = false;

  /// [source]は`sound_preset.dart`の`SoundCategoryPresets.resolveSource`で
  /// 解決した値（`http`で始まればカスタムアップロード音源のURL、それ以外は
  /// `AssetSource`用の相対パス）。着信側（発信者ではない方）が呼ぶ
  /// （2026-09-06、ユーザー毎のカスタム着信音対応で`source`引数を追加）。
  Future<void> startRingtoneLoop(String source) =>
      _startLoop(_ringtonePlayer, source);

  /// 呼出音（発信者が相手の応答を待つ間に聞く音、2026-09-06新設）。
  Future<void> startCallingLoop(String source) =>
      _startLoop(_callingPlayer, source);

  Future<void> _startLoop(AudioPlayer player, String source) async {
    final stopCount = _stopCount;
    _ringing = true;
    try {
      await player.setReleaseMode(ReleaseMode.loop);
      if (stopCount != _stopCount) return;
      await player.play(_sourceFor(source));
      await _stopIfStopped(player, stopCount);
    } catch (_) {
      // Web等、ユーザー操作前の自動再生がブロックされる環境がある。無視して継続。
    }
  }

  /// 再生の開始を待つ間に止められていたら、止め直す。止めた後に次の再生が始まっていれば、
  /// その音は止めない。
  Future<void> _stopIfStopped(AudioPlayer player, int stopCount) async {
    if (stopCount != _stopCount && !_ringing) await player.stop();
  }

  /// 通話終了時に呼ぶ。発信者/着信者どちらの終了時も一律で呼ばれるため
  /// （`ActiveCallSessionNotifier._teardown`参照）、着信音・呼出音の両方の
  /// ループをまとめて止める。
  Future<void> stopRingtone() async {
    _stopCount++;
    _ringing = false;
    // `playRingtoneTimes`の回数カウント用の購読も止める（停止後に残さない）。
    // 購読の取り消しを待たずに、再生もすぐ止める。
    final sub = _ringtoneTimesSub;
    _ringtoneTimesSub = null;
    await Future.wait([
      ?sub?.cancel(),
      _ringtonePlayer.stop(),
      _callingPlayer.stop(),
    ]);
  }

  StreamSubscription<void>? _ringtoneTimesSub;

  /// 広場（グループ）通話の着信バナー用: ループ再生ではなく、指定回数
  /// （3コール）だけ鳴らして自動的に止める。
  Future<void> playRingtoneTimes(int times, String source) async {
    if (times <= 0) return;
    final stopCount = _stopCount;
    _ringing = true;
    try {
      await _ringtoneTimesSub?.cancel();
      await _ringtonePlayer.setReleaseMode(ReleaseMode.stop);
      if (stopCount != _stopCount) return;
      var remaining = times - 1;
      _ringtoneTimesSub = _ringtonePlayer.onPlayerComplete.listen((_) async {
        if (remaining <= 0 || stopCount != _stopCount) {
          await _ringtoneTimesSub?.cancel();
          _ringtoneTimesSub = null;
          return;
        }
        remaining--;
        await _ringtonePlayer.play(_sourceFor(source));
      });
      await _ringtonePlayer.play(_sourceFor(source));
      await _stopIfStopped(_ringtonePlayer, stopCount);
    } catch (_) {
      // Web等、ユーザー操作前の自動再生がブロックされる環境がある。無視して継続。
    }
  }

  Future<void> playJoinBlip() async {
    try {
      await _joinPlayer.play(
        AssetSource(CallSound.participantJoined.assetPath),
      );
    } catch (_) {
      // 再生出来ない環境でも通話自体は継続させる。
    }
  }

  Future<void> playLeaveBlip() async {
    try {
      await _leavePlayer.play(AssetSource(CallSound.participantLeft.assetPath));
    } catch (_) {
      // 再生出来ない環境でも通話自体は継続させる。
    }
  }

  /// 設定画面での試聴用（ワンショット再生、2026-09-06追加）。
  Future<void> playPreview(String source) async {
    try {
      await _previewPlayer.stop();
      await _previewPlayer.setReleaseMode(ReleaseMode.stop);
      await _previewPlayer.play(_sourceFor(source));
    } catch (_) {
      // 試聴出来ない環境でも設定変更自体はブロックしない。
    }
  }

  Source _sourceFor(String source) =>
      source.startsWith('http') ? UrlSource(source) : AssetSource(source);

  Future<void> dispose() async {
    // 開始を待っている再生が、破棄の後に鳴り出さないようにする。
    _stopCount++;
    _ringing = false;
    await _ringtoneTimesSub?.cancel();
    await _ringtonePlayer.dispose();
    await _callingPlayer.dispose();
    await _joinPlayer.dispose();
    await _leavePlayer.dispose();
    await _previewPlayer.dispose();
  }
}
