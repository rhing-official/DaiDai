import 'package:daidai/features/call/bgm/bgm_mixer.dart';
import 'package:daidai/features/call/bgm/bgm_now_playing.dart';
import 'package:daidai/features/call/bgm/bgm_player_widgets.dart';
import 'package:daidai/features/call/bgm/bgm_storage.dart';
import 'package:daidai/features/call/bgm/call_bgm.dart';
import 'package:daidai/features/call/bgm/call_bgm_sheet.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/l10n/strings.dart';
import 'package:daidai/models/group_call.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/models/group_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 相手ごとに送る大きさと、本人の耳の大きさを覚えるだけの代役。
class _RecordingMixer implements BgmMixer {
  final Map<String, double> sends = {};
  double? monitor;

  @override
  void setSendVolume(String peerId, double value) => sends[peerId] = value;

  @override
  set volume(double value) => monitor = value;

  @override
  void dispose() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CallBgm _bgm({BgmMixer? mixer}) => CallBgm(
  storage: createBgmStorage(),
  mixer: mixer,
  micTrack: () => null,
  replaceOutgoingAudio: (_) async {},
  onPlayingChanged: (_) {},
);

void main() {
  test('聞く音量は相手ごとに送り、本人の音量は送る大きさを変えない', () {
    final mixer = _RecordingMixer();
    final bgm = _bgm(mixer: mixer);
    bgm.setSendVolume('a', 1);
    bgm.setSendVolume('b', 0.2);
    bgm.setVolume(0);
    expect(mixer.sends, {'a': kBgmMaxGain, 'b': 0.2 * kBgmMaxGain});
    expect(mixer.monitor, 0);
    bgm.dispose();
  });

  test('音量に対応した印は、往復で残る（古い版の情報には無い）', () {
    const now = BgmNowPlaying(title: '曲', adjustable: true);
    expect(BgmNowPlaying.decode(now.encode())!.adjustable, isTrue);
    expect(now.copyWith(paused: true).adjustable, isTrue);
    expect(BgmNowPlaying.decode('{"t":"曲"}')!.adjustable, isFalse);
    final p = CallParticipant.fromJson('u', {
      'rhingSeed': 'a',
      'bgmAdjustable': true,
      'bgmListenVolume': 1,
    });
    expect(p.bgmAdjustable, isTrue);
    expect(p.bgmListenVolume, 1.0);
  });

  testWidgets('相手の曲のプレーヤーは、狭い画面でも音量を開けて変えられる', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bgm = _bgm();
    var ended = 0;
    Widget player(bool adjustable) => ProviderScope(
      overrides: [initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat)],
      child: MaterialApp(
        home: Scaffold(
          body: Center(
            child: BgmRemoteMiniPlayer(
              nowPlaying: BgmNowPlaying(
                title: 'とても長い曲名' * 5,
                adjustable: adjustable,
              ),
              bgm: bgm,
              strings: Strings.of(AppLocale.japanese),
              onVolumeChangeEnd: () => ended++,
            ),
          ),
        ),
      ),
    );
    const button = ValueKey('remote-bgm-volume');
    await tester.pumpWidget(player(false));
    expect(find.byKey(button), findsNothing);
    await tester.pumpWidget(player(true));
    await tester.tap(find.byKey(button));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(bgm.volume, closeTo(0.51, 1e-9));
    expect(ended, 1);
    expect(tester.takeException(), isNull);
    bgm.dispose();
  });

  test('CallParticipant: bgmTitleを読み書き出来る（無ければnull）', () {
    final withBgm = CallParticipant.fromJson('u1', {
      'rhingSeed': 'a',
      'bgmTitle': '曲A',
    });
    expect(withBgm.bgmTitle, '曲A');
    expect(withBgm.toJson()['bgmTitle'], '曲A');

    final without = CallParticipant.fromJson('u2', {'rhingSeed': 'b'});
    expect(without.bgmTitle, isNull);
    expect(without.toJson().containsKey('bgmTitle'), isFalse);
  });

  test('GroupPermission.playBgm: 権限一覧に含まれ、日英のラベルがある', () {
    expect(GroupPermission.all, contains(GroupPermission.playBgm));
    expect(
      Strings.of(
        AppLocale.japanese,
      ).groupPermissionLabel(GroupPermission.playBgm),
      isNot(GroupPermission.playBgm),
    );
    expect(
      Strings.of(
        AppLocale.britishEnglish,
      ).groupPermissionLabel(GroupPermission.playBgm),
      isNot(GroupPermission.playBgm),
    );
  });

  test('bgmMimeTypeFor・bgmDisplayName', () {
    expect(bgmMimeTypeFor('a.MP3'), 'audio/mpeg');
    expect(bgmMimeTypeFor('a.flac'), 'audio/flac');
    expect(bgmMimeTypeFor('noext'), 'audio/mpeg');
    expect(bgmDisplayName('my.song.mp3'), 'my.song');
    expect(bgmDisplayName('noext'), 'noext');
  });

  testWidgets('Navigatorの無い通話画面（Overlayだけ）でも、BGMのパネルが開く', (tester) async {
    final bgm = CallBgm(
      storage: createBgmStorage(),
      micTrack: () => null,
      replaceOutgoingAudio: (_) async {},
      onPlayingChanged: (_) {},
    );
    final binding = CallBgmBinding(
      bgm: bgm,
      controller: ChangeNotifier(),
      otherPlayingTitle: () => null,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
        ],
        child: MaterialApp(
          home: const SizedBox.shrink(),
          // `MaterialApp.builder`の位置（Navigatorの外）に、専用のOverlayで置く。
          builder: (context, child) => Stack(
            children: [
              Positioned.fill(child: child!),
              Positioned.fill(
                child: Overlay(
                  initialEntries: [
                    OverlayEntry(
                      builder: (context) => Center(
                        child: TextButton(
                          onPressed: () => showCallBgmSheet(context, binding),
                          child: const Text('open'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(Slider), findsOneWidget);
  });
}
