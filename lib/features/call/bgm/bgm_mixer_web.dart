import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:dart_webrtc/dart_webrtc.dart';
import 'package:web/web.dart' as web;

/// 再生・一時停止・再開・停止の音の立ち上がり／消え入りの長さ（2026-11-16）。ぷつっと
/// 始まる・切れるのを避けつつ、待たされないよう一瞬にする。
const kBgmFadeIn = Duration(milliseconds: 200);
const kBgmFadeOut = Duration(milliseconds: 200);

/// 曲を切り替える時の、前の曲の消え入り。
const kBgmSwitchFadeOut = Duration(milliseconds: 120);

/// 相手1人ぶんの送信先と、その相手へ送る曲のゲイン。
class _PeerOutput {
  _PeerOutput(this.destination, this.send);

  final web.MediaStreamAudioDestinationNode destination;
  final web.GainNode send;
}

/// マイク（元のトラック）と曲を`AudioContext`で混ぜ、相手ごとのトラックにする。
/// マイクのミュートは元のトラックの`enabled`で行う（入力が無音になるだけでBGMは続く）。
class BgmMixer {
  static bool get isSupported => true;

  static bool get isEffectSupported => true;

  /// 送る音声を、混ぜた別のトラックへ差し替える方式。
  bool get replacesTrack => true;

  web.AudioContext? _context;

  /// 本人の耳に出す曲のゲイン。相手へ届く大きさとは別（2026-12-07）。
  web.GainNode? _bgmGain;

  /// サウンドボードの効果音用のゲイン（曲とは独立。2026-11-16）。
  web.GainNode? _effectGain;
  web.MediaStreamAudioSourceNode? _micSource;
  final Map<String, web.AudioBuffer> _effectBuffers = {};
  double _effectVolume = 0.5;

  /// 相手ごとの送信先。聞く人が選んだ音量で曲を混ぜ分ける（2026-12-07）。
  final Map<String, _PeerOutput> _outputs = {};
  final Map<String, double> _sendVolumes = {};

  /// フェード専用のゲイン（音量用のゲインと直列。音量の操作とぶつからない）。
  web.GainNode? _fadeGain;

  /// 再生・停止・一時停止のたびに増やす世代。フェードを待っている間に別の操作が来たら、
  /// 古い方の後処理は行わない。
  int _gen = 0;
  web.HTMLAudioElement? _audio;
  String? _objectUrl;
  double _volume = 0.5;
  JSFunction? _endedListener;

  /// 元のマイクトラックを入力にした混合の経路を用意する。送るトラックは[outputFor]で
  /// 相手ごとに作る。ユーザー操作の中で呼ぶ
  /// （ブラウザの自動再生の制限で、`AudioContext`の開始に操作が要る為）。
  void attach(MediaStreamTrack mic) {
    final context = _context ??= web.AudioContext();
    unawaited(context.resume().toDart);
    final micJs = (mic as MediaStreamTrackWeb).jsTrack;
    final micStream = web.MediaStream([micJs].toJS);
    // 作り直して繋ぎ直す時に、前のマイク入力が残って声が二重にならないよう外す。
    _micSource?.disconnect();
    final micSource = context.createMediaStreamSource(micStream);
    _micSource = micSource;
    for (final output in _outputs.values) {
      micSource.connect(output.destination);
    }
    // マイクの方は自分へ戻さない（自分の声が返ってくる為）。
    _effectGain ??= (context.createGain()
      ..gain.value = _effectVolume
      ..connect(context.destination));
    if (_audio == null) {
      final bgmGain = context.createGain()
        ..gain.value = _volume
        ..connect(context.destination);
      final fadeGain = context.createGain()..connect(bgmGain);
      final audio = web.HTMLAudioElement();
      context.createMediaElementSource(audio).connect(fadeGain);
      _bgmGain = bgmGain;
      _fadeGain = fadeGain;
      _audio = audio;
    }
  }

  /// [peerId]へ送る、マイク・効果音・曲を混ぜたトラック。[attach]の前はnull。
  MediaStreamTrack? outputFor(String peerId) {
    final context = _context;
    final micSource = _micSource;
    final effectGain = _effectGain;
    final fadeGain = _fadeGain;
    if (context == null ||
        micSource == null ||
        effectGain == null ||
        fadeGain == null) {
      return null;
    }
    final output = _outputs[peerId] ??= () {
      final destination = context.createMediaStreamDestination();
      final send = context.createGain()
        ..gain.value = _sendVolumes[peerId] ?? 0
        ..connect(destination);
      micSource.connect(destination);
      effectGain.connect(destination);
      fadeGain.connect(send);
      return _PeerOutput(destination, send);
    }();
    return MediaStreamTrackWeb(
      output.destination.stream.getAudioTracks().toDart.first,
    );
  }

  /// [peerId]へ送る曲の大きさ（0〜1）。送信先を作る前に呼んでもよい。
  void setSendVolume(String peerId, double value) {
    final gain = value.clamp(0.0, 1.0);
    _sendVolumes[peerId] = gain;
    _outputs[peerId]?.send.gain.value = gain;
  }

  /// 抜けた相手の送信先を外す。
  void removePeer(String peerId) {
    final output = _outputs.remove(peerId);
    if (output == null) return;
    try {
      _micSource?.disconnect(output.destination);
      _effectGain?.disconnect(output.destination);
      _fadeGain?.disconnect(output.send);
      output.send.disconnect();
      for (final track in output.destination.stream.getTracks().toDart) {
        track.stop();
      }
    } catch (_) {
      // 既に外れている。
    }
  }

  /// フェード用のゲインを、今の値から[target]へ[duration]かけて直線で動かす。動きが終わる頃に
  /// 完了する。
  Future<void> _fadeTo(double target, Duration duration) {
    final param = _fadeGain?.gain;
    final context = _context;
    if (param == null || context == null) return Future.value();
    final now = context.currentTime;
    param
      ..cancelScheduledValues(now)
      ..setValueAtTime(param.value, now)
      ..linearRampToValueAtTime(target, now + duration.inMilliseconds / 1000);
    return Future<void>.delayed(duration);
  }

  /// 実際に音が出ているか（曲が読み込まれ、止まっても終わってもいない）。
  bool get _audible {
    final audio = _audio;
    return audio != null &&
        !audio.paused &&
        !audio.ended &&
        audio.src.isNotEmpty;
  }

  /// 曲を最初から再生する。終わったら[onEnded]。前の曲が鳴っていれば、一瞬で消え入ってから
  /// 切り替え、新しい曲は消えた状態から立ち上がる。
  Future<void> play(
    Uint8List bytes,
    String mimeType, {
    void Function()? onEnded,
  }) async {
    final audio = _audio;
    if (audio == null) return;
    final gen = ++_gen;
    if (_audible) {
      await _fadeTo(0, kBgmSwitchFadeOut);
      if (gen != _gen) return;
    }
    _release();
    final blob = web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: mimeType),
    );
    _objectUrl = web.URL.createObjectURL(blob);
    audio.src = _objectUrl!;
    if (onEnded != null) {
      _endedListener = ((web.Event _) => onEnded()).toJS;
      audio.addEventListener('ended', _endedListener);
    }
    _fadeGain?.gain
      ?..cancelScheduledValues(_context?.currentTime ?? 0)
      ..value = 0;
    await audio.play().toDart;
    if (gen != _gen) return;
    unawaited(_fadeTo(1, kBgmFadeIn));
  }

  /// 再生を止めて曲を手放す（混合の経路は残す）。[fade]なら、一瞬で消え入ってから止める
  /// （消え入りが終わると完了する）。通話の終了などは[fade]なしで即時。
  Future<void> stop({bool fade = true}) async {
    final gen = ++_gen;
    if (fade && _audible) {
      await _fadeTo(0, kBgmFadeOut);
      if (gen != _gen) return;
    }
    _release();
  }

  void _release() {
    final audio = _audio;
    if (audio != null) {
      final listener = _endedListener;
      if (listener != null) audio.removeEventListener('ended', listener);
      audio.pause();
      audio.removeAttribute('src');
      audio.load();
    }
    _endedListener = null;
    final url = _objectUrl;
    if (url != null) web.URL.revokeObjectURL(url);
    _objectUrl = null;
  }

  /// 今の再生位置と、曲の長さ（読み込み前・長さ不明はnull）。
  Duration get position {
    final t = _audio?.currentTime ?? 0;
    return Duration(milliseconds: ((t.isFinite ? t : 0) * 1000).round());
  }

  Duration? get duration {
    final d = _audio?.duration;
    if (d == null || !d.isFinite || d <= 0) return null;
    return Duration(milliseconds: (d * 1000).round());
  }

  /// 再生位置を動かす（曲が読み込まれていない間は何もしない）。
  void seek(Duration to) {
    final audio = _audio;
    if (audio == null || duration == null) return;
    audio.currentTime = to.inMilliseconds / 1000;
  }

  bool get paused => _audio?.paused ?? true;

  /// 一時停止。一瞬で消え入ってから止める。混合の経路・曲は残す（[resume]で続きから）。
  Future<void> pause() async {
    final gen = ++_gen;
    await _fadeTo(0, kBgmFadeOut);
    if (gen != _gen) return;
    _audio?.pause();
  }

  /// 続きから再開する。消えた状態から一瞬で立ち上がる。
  Future<void> resume() async {
    final audio = _audio;
    if (audio == null) return;
    final gen = ++_gen;
    await audio.play().toDart;
    if (gen != _gen) return;
    unawaited(_fadeTo(1, kBgmFadeIn));
  }

  set volume(double value) {
    _volume = value.clamp(0.0, 1.0);
    _bgmGain?.gain.value = _volume;
  }

  set effectVolume(double value) {
    _effectVolume = value.clamp(0.0, 1.0);
    _effectGain?.gain.value = _effectVolume;
  }

  /// 効果音を1回鳴らす（BGMとは独立で、同時に何個でも重ねられる）。[key]はデコード結果の
  /// キャッシュ用。[gain]はその効果音だけの音量（0〜1）。鳴り終わったら[onEnded]。[attach]の後に呼ぶ。
  Future<void> playEffect(
    String key,
    Uint8List bytes, {
    double gain = 1.0,
    void Function()? onEnded,
  }) async {
    final context = _context;
    final master = _effectGain;
    if (context == null || master == null) return;
    unawaited(context.resume().toDart);
    var buffer = _effectBuffers[key];
    if (buffer == null) {
      // decodeAudioDataは渡した配列を使い切る（detachする）為、コピーを渡す。
      final copy = Uint8List.fromList(bytes);
      buffer = await context.decodeAudioData(copy.buffer.toJS).toDart;
      _effectBuffers[key] = buffer;
    }
    final source = context.createBufferSource()..buffer = buffer;
    // 効果音ごとの音量（サウンドごとに保存した値）。全体の音量[_effectGain]の手前で掛ける。
    final own = context.createGain()..gain.value = gain.clamp(0.0, 1.0);
    source.connect(own);
    own.connect(master);
    if (onEnded != null) {
      source.addEventListener('ended', ((web.Event _) => onEnded()).toJS);
    }
    source.start();
  }

  void dispose() {
    unawaited(stop(fade: false));
    unawaited(_context?.close().toDart);
    _context = null;
    _outputs.clear();
    _sendVolumes.clear();
    _bgmGain = null;
    _fadeGain = null;
    _effectGain = null;
    _micSource = null;
    _effectBuffers.clear();
    _audio = null;
  }
}
