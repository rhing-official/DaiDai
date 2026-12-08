import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daidai/features/call/active_call_session.dart';
import 'package:daidai/features/call/call_overlay.dart';
import 'package:daidai/features/call/pinned_call_mini.dart';
import 'package:daidai/features/call/pinned_call_overlay.dart';
import 'package:daidai/features/call/webrtc_group_call_controller.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/app_user.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/call_display_provider.dart';
import 'package:daidai/repositories/group_call_repository.dart';

class _NoRepo implements GroupCallRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeSessionNotifier extends ActiveCallSessionNotifier {
  void set(ActiveCallSession? session) => state = session;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final name in [
    'xyz.luan/audioplayers.global',
    'xyz.luan/audioplayers',
    'FlutterWebRTC.Method',
  ]) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(MethodChannel(name), (_) async => null);
  }

  testWidgets('閉じる途中はミニ表示を隠し、枠はミニ表示と同じ位置と大きさに着く', (tester) async {
    SharedPreferences.setMockInitialValues({});
    pinnedCallMiniShape.value = null;
    pinnedCallMiniReveal.value = 1;
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final notifier = _FakeSessionNotifier();
    final container = ProviderContainer(
      overrides: [
        activeCallSessionProvider.overrideWith(() => notifier),
        initialCallMiniStyleProvider.overrideWithValue(CallMiniStyle.bar),
        initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
        initialAppUiStyleProvider.overrideWithValue(AppUiStyle.block),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: Stack(children: [PinnedCallOverlay(), CallOverlay()]),
          ),
        ),
      ),
    );
    notifier.set(
      GroupCallSession(
        controller: WebrtcGroupCallController(
          groupCallId: 'c',
          currentUser: const AppUser(userId: 'u', rhingSeed: 's'),
          isVideo: false,
          groupCallRepository: _NoRepo(),
        ),
        groupCallId: 'c',
        groupId: 'g',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final mini = find.byKey(const ValueKey('pinned-call-mini'));
    final frame = find.byKey(const ValueKey('call-overlay-frame'));
    double miniOpacity() => tester.widget<Opacity>(mini).opacity;
    double frameOpacity() => tester.widget<Opacity>(frame).opacity;

    container.read(callOverlayOpenProvider.notifier).close();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(miniOpacity(), 0);
    await tester.pump(const Duration(milliseconds: 150));
    expect(miniOpacity(), 0);

    // 時間の8割（350msのうち280ms）を過ぎると、枠は着いて、本物と入れ替わり始める。
    await tester.pump(const Duration(milliseconds: 130));
    expect(miniOpacity(), greaterThan(0));
    expect(miniOpacity(), lessThan(1));
    expect(miniOpacity() + frameOpacity(), closeTo(1, 0.001));
    final landed = tester.getRect(frame);
    final real = tester.getRect(mini);
    expect(landed.left, closeTo(real.left, 0.01));
    expect(landed.top, closeTo(real.top, 0.01));
    expect(landed.width, closeTo(real.width, 0.01));
    expect(landed.height, closeTo(real.height, 0.01));

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(miniOpacity(), 1);
    expect(frame, findsNothing);

    // 開いて閉じる途中で通話が終わっても、隠れたままにならない。
    container.read(callOverlayOpenProvider.notifier).open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(pinnedCallMiniReveal.value, 1);
    container.read(callOverlayOpenProvider.notifier).close();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(pinnedCallMiniReveal.value, 0);
    notifier.set(null);
    await tester.pump();
    expect(pinnedCallMiniReveal.value, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
