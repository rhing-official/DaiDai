import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:daidai/features/call/call_sound_player.dart';
import 'package:flutter_test/flutter_test.dart';

/// 再生の準備に時間が掛かる再生器の代わり。
class _FakePlayer implements AudioPlayer {
  bool playing = false;
  Completer<void>? releaseModeGate;
  Completer<void>? playGate;

  @override
  Future<void> setReleaseMode(ReleaseMode releaseMode) async =>
      releaseModeGate?.future;

  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    await playGate?.future;
    playing = true;
  }

  @override
  Future<void> stop() async => playing = false;

  @override
  Stream<void> get onPlayerComplete => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  late List<_FakePlayer> players;
  late CallSoundPlayer sound;

  setUp(() {
    players = [];
    sound = CallSoundPlayer(
      createPlayer: () {
        final player = _FakePlayer();
        players.add(player);
        return player;
      },
    );
  });

  final starts = <String, Future<void> Function()>{
    '着信音': () => sound.startRingtoneLoop('a.mp3'),
    '呼出音': () => sound.startCallingLoop('a.mp3'),
    '広場の着信音': () => sound.playRingtoneTimes(3, 'a.mp3'),
  };
  for (final MapEntry(key: name, value: start) in starts.entries) {
    for (final waitingAt in ['再生の設定', '再生の開始']) {
      test('$name: $waitingAtを待つ間に止めたら、鳴らない', () async {
        final gate = Completer<void>();
        for (final p in players) {
          if (waitingAt == '再生の設定') {
            p.releaseModeGate = gate;
          } else {
            p.playGate = gate;
          }
        }
        final started = start();
        await pumpEventQueue();
        await sound.stopRingtone();
        gate.complete();
        await started;
        expect(players.any((p) => p.playing), isFalse);
      });
    }
  }

  test('止めた後に次の着信音を始めたら、前の開始の遅れで止めない', () async {
    final ringtone = players.first;
    final gate = Completer<void>();
    ringtone.playGate = gate;
    final first = sound.startRingtoneLoop('a.mp3');
    await pumpEventQueue();
    await sound.stopRingtone();
    ringtone.playGate = null;
    await sound.startRingtoneLoop('b.mp3');
    gate.complete();
    await first;
    expect(ringtone.playing, isTrue);
  });
}
