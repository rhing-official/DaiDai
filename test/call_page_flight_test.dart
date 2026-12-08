import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daidai/features/call/active_call_session.dart';
import 'package:daidai/features/call/call_mini_flight.dart';
import 'package:daidai/features/call/pinned_call_mini.dart';
import 'package:daidai/features/call/webrtc_group_call_controller.dart';
import 'package:daidai/models/app_user.dart';
import 'package:daidai/repositories/group_call_repository.dart';

class _NoRepo implements GroupCallRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeSessionNotifier extends ActiveCallSessionNotifier {
  void set(ActiveCallSession? session) => state = session;
}

class _Screen extends StatefulWidget {
  const _Screen();

  static int created = 0;

  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> {
  @override
  void initState() {
    super.initState();
    _Screen.created++;
  }

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(key: ValueKey('screen'), color: Colors.black);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final name in [
    'xyz.luan/audioplayers.global',
    'xyz.luan/audioplayers',
  ]) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(MethodChannel(name), (_) async => null);
  }

  testWidgets('モバイルの通話画面は、下へ滑らず、中身ごとミニ表示へ縮む', (tester) async {
    SharedPreferences.setMockInitialValues({});
    const mini = Rect.fromLTWH(650, 8, 112, 34);
    pinnedCallMiniShape.value = const PinnedCallMini(
      rect: mini,
      radius: 17,
      color: Colors.orange,
    );
    pinnedCallMiniReveal.value = 1;
    _Screen.created = 0;
    final notifier = _FakeSessionNotifier();
    final container = ProviderContainer(
      overrides: [activeCallSessionProvider.overrideWith(() => notifier)],
    );
    addTearDown(container.dispose);
    container.listen(activeCallSessionProvider, (_, _) {});
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SizedBox.expand()),
        GoRoute(
          path: '/call',
          pageBuilder: (_, state) =>
              callPage(key: state.pageKey, child: const _Screen()),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    GroupCallSession session() => GroupCallSession(
      controller: WebrtcGroupCallController(
        groupCallId: 'c',
        currentUser: const AppUser(userId: 'u', rhingSeed: 's'),
        isVideo: false,
        groupCallRepository: _NoRepo(),
      ),
      groupCallId: 'c',
      groupId: 'g',
    );
    notifier.set(session());
    router.push('/call');
    await tester.pumpAndSettle();
    final screen = find.byKey(const ValueKey('screen'));
    final frame = find.byKey(const ValueKey('call-overlay-frame'));
    final size = tester.getSize(find.byType(MaterialApp));
    expect(tester.getRect(screen), Offset.zero & size);

    pinnedCallMiniReveal.value = 0;
    notifier.setMinimized(true);
    router.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final moving = tester.getRect(frame);
    expect(moving.width, lessThan(size.width));
    // 中身の左上は枠と一緒に右上へ向かう。下へだけ滑る動きではない。
    expect(moving.left, greaterThan(0));
    expect(tester.getRect(screen).topLeft, moving.topLeft);
    expect(pinnedCallMiniReveal.value, 0);

    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getRect(frame), mini);
    expect(pinnedCallMiniReveal.value, greaterThan(0));
    await tester.pumpAndSettle();
    expect(screen, findsNothing);
    expect(pinnedCallMiniReveal.value, 1);
    expect(_Screen.created, 1);

    // 通話が終わって閉じる時は、見せない。
    notifier.setMinimized(false);
    router.push('/call');
    await tester.pumpAndSettle();
    notifier.set(null);
    router.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final hidden = tester.widget<Opacity>(
      find.ancestor(of: frame, matching: find.byType(Opacity)).first,
    );
    expect(hidden.opacity, 0);
    expect(pinnedCallMiniReveal.value, 1);
    await tester.pumpAndSettle();
  });
}
