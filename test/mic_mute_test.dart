import 'package:daidai/features/call/mic_mute.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> log;
  late bool muted;
  late bool screen;
  late bool silenceSucceeds;
  late MicMuteApplier applier;

  setUp(() {
    log = [];
    muted = false;
    screen = false;
    silenceSucceeds = true;
    applier = MicMuteApplier(
      muted: () => muted,
      screenAudioOn: () => screen,
      setTrackEnabled: (v) => log.add('track:$v'),
      setScreenMicMuted: (v) async => log.add('screenMute:$v'),
      setEffectMicMuted: (v) async {
        log.add('effectMute:$v');
        return silenceSucceeds;
      },
    );
  });

  test('ミュート中の効果音は、声を無音にしてからトラックを有効にする', () async {
    muted = true;
    await applier.setEffectsPlaying(true);
    expect(log, [
      'track:false',
      'screenMute:false',
      'effectMute:true',
      'track:true',
    ]);
  });

  test('鳴り終わりは、トラックを止めてから無音化を解く', () async {
    muted = true;
    await applier.setEffectsPlaying(true);
    log.clear();
    await applier.setEffectsPlaying(false);
    expect(log, ['track:false', 'screenMute:false', 'effectMute:false']);
  });

  test('声を無音にできなければ、トラックを有効にしない', () async {
    muted = true;
    silenceSucceeds = false;
    await applier.setEffectsPlaying(true);
    expect(log, isNot(contains('track:true')));
  });

  test('ミュートしていなければ、声は無音にしない', () async {
    await applier.setEffectsPlaying(true);
    expect(log, ['track:true', 'screenMute:false', 'effectMute:false']);
  });

  test('無音化を待つ間にミュートの状態が変われば、古い操作は効かない', () async {
    muted = true;
    final first = applier.setEffectsPlaying(true);
    muted = false;
    final second = applier.apply();
    await Future.wait([first, second]);
    expect(log.last, 'effectMute:false');
  });

  test('画面共有の再生音を送っている間は、トラックを有効のままにする', () async {
    muted = true;
    screen = true;
    await applier.setEffectsPlaying(true);
    expect(log, ['track:true', 'screenMute:true', 'effectMute:false']);
  });
}
