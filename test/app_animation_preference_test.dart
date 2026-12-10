import 'package:daidai/theme/motion.dart';
import 'package:daidai/utils/animation_preference.dart';
import 'package:daidai/utils/app_animation_binding.dart';
import 'package:daidai/widgets/always_animated_image.dart';
import 'package:daidai/widgets/preserved_motion.dart';
import 'package:daidai/features/settings/settings_tab.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/l10n/strings.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/animation_preference_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/widgets/toggles/app_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

/// `AppAnimationBinding`と同じ上書きを、テスト用のバインディングで再現する。
class _TestBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get disableAnimations => resolveDisableAnimations(
    activeAnimationPreference,
    device: super.disableAnimations,
  );
}

void main() {
  _TestBinding();

  void device(WidgetTester tester, {required bool off}) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: off);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(() => activeAnimationPreference = AnimationPreference.system);
  }

  test('端末の設定と選んだ値で、止めるかが決まる', () {
    for (final d in [true, false]) {
      expect(
        resolveDisableAnimations(AnimationPreference.system, device: d),
        d,
      );
      expect(
        resolveDisableAnimations(AnimationPreference.on, device: d),
        isFalse,
      );
      expect(
        resolveDisableAnimations(AnimationPreference.off, device: d),
        isTrue,
      );
    }
  });

  /// 伸び縮みの途中（0.1秒後）の幅。
  Future<double> widthMidway(WidgetTester tester) async {
    var width = 100.0;
    late StateSetter set;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: StatefulBuilder(
            builder: (context, setState) {
              set = setState;
              return AnimatedContainer(
                key: const ValueKey('box'),
                duration: const Duration(milliseconds: 400),
                width: width,
                height: 10,
              );
            },
          ),
        ),
      ),
    );
    set(() => width = 200);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final midway = tester.getSize(find.byKey(const ValueKey('box'))).width;
    await tester.pumpAndSettle();
    return midway;
  }

  for (final (preference, deviceOff, stops) in [
    (AnimationPreference.system, true, true),
    (AnimationPreference.system, false, false),
    (AnimationPreference.on, true, false),
    (AnimationPreference.off, false, true),
  ]) {
    testWidgets('伸び縮み（${preference.name}・端末オフ=$deviceOff）', (tester) async {
      device(tester, off: deviceOff);
      activeAnimationPreference = preference;
      expect(SemanticsBinding.instance.disableAnimations, stops);
      final midway = await widthMidway(tester);
      expect(midway, stops ? 200 : lessThan(200));
    });
  }

  testWidgets('オフでも、画面・ダイアログ・選択の動きは動き、GIFは止めない', (tester) async {
    device(tester, off: true);
    final navigator = GlobalKey<NavigatorState>();
    var end = 0.0;
    late StateSetter set;
    bool? imagesStop;
    bool? appStops;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        builder: (context, child) => AlwaysAnimations(child: child!),
        home: StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            imagesStop = MediaQuery.disableAnimationsOf(context);
            appStops = reduceMotion(context);
            return PreservedTweenAnimationBuilder<double>(
              tween: Tween<double>(end: end),
              duration: const Duration(milliseconds: 400),
              builder: (context, t, _) => Text('$t'),
            );
          },
        ),
      ),
    );
    expect(imagesStop, isFalse);
    expect(appStops, isTrue);

    set(() => end = 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final value = double.parse(tester.widget<Text>(find.byType(Text)).data!);
    expect(value, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(find.text('1.0'), findsOneWidget);

    Future<void> check(Future<void> Function(BuildContext) open) async {
      final context = navigator.currentContext!;
      open(context);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final animation = ModalRoute.of(
        tester.element(find.text('next')),
      )!.animation!;
      expect(animation.value, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
    }

    await check(
      (c) => navigator.currentState!.push(
        AppMaterialPageRoute<void>(builder: (_) => const Text('next')),
      ),
    );
    await check(
      (c) => navigator.currentState!.push(
        AppPageRouteBuilder<void>(pageBuilder: (_, _, _) => const Text('next')),
      ),
    );
    await check(
      (c) => showPreservedGeneralDialog<void>(
        context: c,
        pageBuilder: (_, _, _) => const Text('next'),
      ),
    );
  });

  testWidgets('オフでも、ルーターのページは動く', (tester) async {
    device(tester, off: true);
    for (final next in <Page<void>>[
      const AppMaterialPage<void>(key: ValueKey('m'), child: Text('next')),
      AppTransitionPage<void>(
        key: const ValueKey('t'),
        transitionsBuilder: (_, _, _, child) => child,
        child: const Text('next'),
      ),
    ]) {
      Widget app(List<Page<void>> pages) => MaterialApp(
        home: Navigator(pages: pages, onDidRemovePage: (_) {}),
      );
      const first = MaterialPage<void>(key: ValueKey('f'), child: SizedBox());
      await tester.pumpWidget(app([first]));
      await tester.pumpWidget(app([first, next]));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final animation = ModalRoute.of(
        tester.element(find.text('next')),
      )!.animation!;
      expect(animation.value, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
    }
  });

  test('トグルの表示は、触る前は端末の設定を映し、触った後はその値に従う', () {
    for (final d in [true, false]) {
      expect(
        animationEnabledFor(AnimationPreference.system, deviceDisables: d),
        !d,
      );
      expect(
        animationEnabledFor(AnimationPreference.on, deviceDisables: d),
        isTrue,
      );
      expect(
        animationEnabledFor(AnimationPreference.off, deviceDisables: d),
        isFalse,
      );
    }
  });

  group('設定のトグル', () {
    Future<ProviderContainer> pump(
      WidgetTester tester,
      AppUiStyle style, {
      required bool deviceDisables,
    }) async {
      SharedPreferences.setMockInitialValues({});
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: deviceDisables);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      addTearDown(() => activeAnimationPreference = AnimationPreference.system);
      final container = ProviderContainer(
        overrides: [
          initialAppUiStyleProvider.overrideWithValue(style),
          initialAccentColorProvider.overrideWithValue(const Color(0xFF3D2EE0)),
          authStateProvider.overrideWith((ref) => const Stream.empty()),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AnimationPreferenceFolder(
                  strings: Strings.of(AppLocale.japanese),
                ),
              ),
            ),
          ),
        ),
      );
      return container;
    }

    bool shown(WidgetTester tester) =>
        tester.widget<AppSwitch>(find.byType(AppSwitch)).value;

    for (final style in AppUiStyle.values) {
      testWidgets('触る前は端末に従い、触ったら端末の設定が変わっても従わない（$style）', (tester) async {
        final container = await pump(tester, style, deviceDisables: true);
        // 触る前: 端末が減らす設定なので、オフに見える。保存は無い。
        expect(shown(tester), isFalse);
        expect(
          container.read(animationPreferenceProvider),
          AnimationPreference.system,
        );
        // 触る: オンが保存される。
        await tester.tap(find.byType(AppSwitch));
        await tester.pumpAndSettle();
        expect(
          container.read(animationPreferenceProvider),
          AnimationPreference.on,
        );
        expect(shown(tester), isTrue);
        // 端末の設定が変わっても、触った値のまま。
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: false);
        await tester.pump();
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: true);
        await tester.pump();
        expect(shown(tester), isTrue);
        // もう一度触ると、オフ。
        await tester.tap(find.byType(AppSwitch));
        await tester.pumpAndSettle();
        expect(
          container.read(animationPreferenceProvider),
          AnimationPreference.off,
        );
        expect(shown(tester), isFalse);
      });
    }

    testWidgets('端末が減らさない設定なら、触る前はオンに見える', (tester) async {
      await pump(tester, AppUiStyle.flat, deviceDisables: false);
      expect(shown(tester), isTrue);
    });
  });
}
