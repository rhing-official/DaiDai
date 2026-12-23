import 'package:daidai/features/setup/taste_quiz.dart';
import 'package:daidai/features/setup/initial_setup_screen.dart';
import 'package:daidai/widgets/apply_skeleton.dart';
import 'package:daidai/features/setup/taste_snapshot.dart';
import 'package:daidai/models/nav_chip_layout.dart';
import 'package:daidai/providers/category_list_alignment_provider.dart';
import 'package:daidai/providers/nav_chip_layout_provider.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/app_user.dart';
import 'package:daidai/models/saved_account.dart';
import 'package:daidai/providers/account_switcher_providers.dart';
import 'package:daidai/models/subscription_plan.dart';
import 'package:daidai/providers/kiwami_providers.dart';
import 'package:daidai/providers/last_opened_room_provider.dart';
import 'package:daidai/providers/user_providers.dart';
import 'package:daidai/models/chat_layout_style.dart';
import 'package:daidai/models/font_design.dart';
import 'package:daidai/models/slide_transition_style.dart';
import 'package:daidai/models/talks_list_layout_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/chat_layout_style_provider.dart';
import 'package:daidai/providers/dark_variant_provider.dart';
import 'package:daidai/providers/font_design_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/providers/slide_transition_style_provider.dart';
import 'package:daidai/providers/talks_list_layout_style_provider.dart';
import 'package:daidai/providers/text_size_provider.dart';
import 'package:daidai/providers/theme_mode_provider.dart';
import 'package:daidai/models/conversation_sort_order.dart';
import 'package:daidai/models/message_time_format.dart';
import 'package:daidai/models/send_key_mode.dart';
import 'package:daidai/models/calendar_week_start.dart';
import 'package:daidai/providers/calendar_week_start_provider.dart';
import 'package:daidai/providers/conversation_sort_order_provider.dart';
import 'package:daidai/providers/draft_sync_enabled_provider.dart';
import 'package:daidai/providers/message_time_format_provider.dart';
import 'package:daidai/providers/send_key_mode_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _pumpQuiz(
  WidgetTester tester, {
  required VoidCallback onCompleted,
  Size size = const Size(1000, 800),
  String? userId,
  bool initialKiwami = false,
  List<Override> overrides = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer(
    overrides: [
      initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
      initialAccentColorProvider.overrideWithValue(const Color(0xFFF08300)),
      initialGekigaBackgroundColorProvider.overrideWithValue(
        const Color(0xFFC1272D),
      ),
      initialChatLayoutStyleProvider.overrideWithValue(
        ChatLayoutStyle.sideBySide,
      ),
      initialTalksListLayoutStyleProvider.overrideWithValue(
        TalksListLayoutStyle.standard,
      ),
      initialTalksListLayoutStyleWideProvider.overrideWithValue(
        TalksListLayoutStyle.standard,
      ),
      initialAppThemeModeProvider.overrideWithValue(ThemeMode.system),
      initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
      initialFontDesignProvider.overrideWithValue(FontDesign.hannariMincho),
      initialSlideTransitionStyleProvider.overrideWithValue(
        SlideTransitionStyle.slideBlur,
      ),
      // 保存先のFirestoreに触れない偽物にする。
      authStateProvider.overrideWithValue(const AsyncData(null)),
      // 結果の画面の下地（スケルトン）が、保存済みアカウントを読む。Firebaseの無いテストでは、
      // 読み込みが失敗してRiverpodの再試行のタイマーが残るので、空の一覧にする。
      savedAccountsProvider.overrideWith((ref) async => const <SavedAccount>[]),
      initialLastOpenedRoomsProvider.overrideWithValue(const {}),
      initialSendKeyModeProvider.overrideWithValue(SendKeyMode.enterToSend),
      initialMessageTimeFormatProvider.overrideWithValue(MessageTimeFormat.h24),
      initialConversationSortOrderProvider.overrideWithValue(
        ConversationSortOrder.recent,
      ),
      initialDraftSyncEnabledProvider.overrideWithValue(true),
      initialCalendarWeekStartProvider.overrideWithValue(
        CalendarWeekStart.sunday,
      ),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: InitialSetupScreen(
          onCompleted: onCompleted,
          userId: userId,
          initialKiwami: initialKiwami,
          previewBuilder: (focus) => Text('preview:${focus.name}'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

/// 「次へ」を、結果の画面が出るまで押す。
Future<void> _toResult(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    final next = find.text('次へ');
    if (next.evaluate().isEmpty) break;
    await tester.tap(next);
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('最初の質問は手触りで、6つの選択肢と、どちらでもないが出る', (tester) async {
    await _pumpQuiz(tester, onCompleted: () {});
    expect(find.text('どんな手触りが好きですか'), findsOneWidget);
    expect(find.text('透けるやわらかさ'), findsOneWidget);
    expect(find.text('紙のへこみ'), findsOneWidget);
    expect(find.text('どちらでもない'), findsOneWidget);
    expect(find.textContaining('1 / '), findsOneWidget);
  });

  testWidgets('答えると、結果の画面で、全設定へ1回で書かれる', (tester) async {
    final container = await _pumpQuiz(tester, onCompleted: () {});
    await tester.tap(find.text('透けるやわらかさ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('次へ'));
    await tester.pumpAndSettle();
    // 明るさ: 暗い。続けて、暗さの深さが出る。
    expect(find.text('明るさは、どれが落ち着きますか'), findsOneWidget);
    await tester.tap(find.text('暗い'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('次へ'));
    await tester.pumpAndSettle();
    expect(find.text('暗さの深さは'), findsOneWidget);
    await tester.tap(find.text('深い黒'));
    await tester.pumpAndSettle();
    await _toResult(tester);

    expect(find.text('この設定にしました'), findsOneWidget);
    expect(container.read(appUiStyleProvider), AppUiStyle.glass);
    expect(container.read(appThemeModeProvider), ThemeMode.dark);
    expect(find.text('この設定にする'), findsOneWidget);
    expect(find.text('やり直す'), findsOneWidget);
  });

  testWidgets('結果の画面の「やり直す」は、控えへ戻して最初から聞く', (tester) async {
    final container = await _pumpQuiz(tester, onCompleted: () {});
    await tester.tap(find.text('すっきり平ら'));
    await tester.pumpAndSettle();
    // 劇画の手触りへ変える。
    await tester.tap(find.text('モノクロの漫画風'));
    await tester.pumpAndSettle();
    await _toResult(tester);
    expect(container.read(appUiStyleProvider), AppUiStyle.gekiga);

    await tester.tap(find.text('やり直す'));
    await tester.pumpAndSettle();
    expect(container.read(appUiStyleProvider), AppUiStyle.flat);
    expect(find.text('どんな手触りが好きですか'), findsOneWidget);
  });

  testWidgets('「この設定にする」で、1回だけ完了を知らせる', (tester) async {
    var completed = 0;
    final container = await _pumpQuiz(tester, onCompleted: () => completed++);
    await tester.tap(find.text('モノクロの漫画風'));
    await tester.pumpAndSettle();
    await _toResult(tester);
    await tester.tap(find.text('この設定にする'));
    await tester.pumpAndSettle();
    expect(completed, 1);
    expect(container.read(appUiStyleProvider), AppUiStyle.gekiga);
  });

  testWidgets('結果の画面に「元に戻して閉じる」は無く、やり直す・この設定にするが並ぶ', (tester) async {
    await _pumpQuiz(tester, onCompleted: () {});
    await tester.tap(find.text('モノクロの漫画風'));
    await tester.pumpAndSettle();
    await _toResult(tester);
    expect(find.text('元に戻して閉じる'), findsNothing);
    final redo = tester.getRect(find.text('やり直す'));
    final keep = tester.getRect(find.text('この設定にする'));
    expect(redo.right, lessThan(keep.left));
    expect(redo.center.dy, keep.center.dy);
  });

  testWidgets('途中で「質問をやめる」を押すと、何も書かず、文字の大きさも元に戻る', (tester) async {
    var completed = 0;
    final container = await _pumpQuiz(tester, onCompleted: () => completed++);
    await tester.tap(find.text('モノクロの漫画風'));
    await tester.pumpAndSettle();
    // 文字の大きさを、バーより先に、設定へ直接書いた状態を作る。
    await container
        .read(appTextSizeProvider.notifier)
        .setSize(AppTextSize.xlarge);
    await tester.tap(find.text('質問をやめる'));
    await tester.pumpAndSettle();
    expect(completed, 1);
    expect(container.read(appUiStyleProvider), AppUiStyle.flat);
    expect(container.read(appTextSizeProvider), AppTextSize.small);
  });

  testWidgets('控えは、始めた時点の設定を端末に残す', (tester) async {
    await _pumpQuiz(tester, onCompleted: () {});
    final snapshot = await TasteSnapshot.load();
    expect(snapshot, isNotNull);
    expect(snapshot!.uiStyle, AppUiStyle.flat);
    expect(snapshot.fontDesign, FontDesign.hannariMincho);
    expect(snapshot.accents[AppUiStyle.flat], const Color(0xFFF08300));
  });

  testWidgets('文字の大きさの質問は、設定と同じバーで、どちらでもないを置かない', (tester) async {
    await _pumpQuiz(tester, onCompleted: () {});
    // 手触りを劇画にして、明るさ・色・文字の色を飛ばし、賑やかさ、文字の大きさへ進む。
    await tester.tap(find.text('モノクロの漫画風'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('次へ'));
    await tester.pumpAndSettle();
    expect(find.text('画面の賑やかさは'), findsOneWidget);
    await tester.tap(find.text('次へ'));
    await tester.pumpAndSettle();
    expect(find.text('文字の大きさは'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    expect(find.text('どちらでもない'), findsNothing);
  });

  testWidgets('狭い画面でも、質問と結果が溢れずに出る', (tester) async {
    final container = await _pumpQuiz(
      tester,
      onCompleted: () {},
      size: const Size(390, 800),
    );
    await tester.tap(find.text('紙のへこみ'));
    await tester.pumpAndSettle();
    await _toResult(tester);
    expect(tester.takeException(), isNull);
    expect(container.read(appUiStyleProvider), AppUiStyle.kinari);
  });

  testWidgets('選択肢は横1列に1つで、どの画面でもスクロールで全て選べる', (tester) async {
    for (final size in const [
      Size(1000, 800),
      Size(800, 360),
      Size(390, 600),
      Size(390, 420),
    ]) {
      await _pumpQuiz(tester, onCompleted: () {}, size: size);
      final xs = {
        for (final label in const ['すっきり平ら', '紙のへこみ'])
          tester.getTopLeft(find.text(label)).dx,
      };
      expect(xs, hasLength(1), reason: '$size');
      // 画面の外の選択肢も、スクロールで届く。
      await tester.ensureVisible(find.text('どちらでもない'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('どちらでもない'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$size');
    }
  });

  testWidgets('コンピューターの横画面は、選択肢の文言が改行しない', (tester) async {
    await _pumpQuiz(tester, onCompleted: () {}, size: const Size(1000, 800));
    for (final label in const ['透けるやわらかさ', 'モノクロの漫画風', 'どちらでもない']) {
      // 1行の高さは、文字の大きさの2倍に満たない。
      expect(
        tester.getSize(find.text(label)).height,
        lessThan(34),
        reason: label,
      );
    }
  });

  testWidgets('モバイルの質問は、画面全体に出る', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await _pumpQuiz(tester, onCompleted: () {}, size: const Size(390, 800));
    final panel = find.ancestor(
      of: find.text('すっきり平ら'),
      matching: find.byType(Material),
    );
    final width = tester.getSize(panel.last).width;
    debugDefaultTargetPlatformOverride = null;
    expect(width, 390);
    expect(tester.takeException(), isNull);
  });

  Future<FontDesign> answerRound(
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    for (var i = 0; i < 20 && find.text('丸い').evaluate().isEmpty; i++) {
      await tester.tap(find.text('次へ'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('丸い'));
    await tester.pumpAndSettle();
    await _toResult(tester);
    return container.read(fontDesignProvider);
  }

  testWidgets('書体は、アプリ全体の極みの判定に従い、隠される書体を書かない', (tester) async {
    // 極みでない住人。AuthGateが読んだ値（initialKiwami）が極みでも、アプリ全体の判定を優先する。
    final free = await _pumpQuiz(
      tester,
      onCompleted: () {},
      userId: 'u1',
      initialKiwami: true,
      overrides: [
        watchedUserProvider('u1').overrideWith(
          (ref) => Stream.value(const AppUser(userId: 'u1', rhingSeed: 'a')),
        ),
      ],
    );
    expect(find.text('極みなので、限定フォントから選びます。'), findsNothing);
    final freeFont = await answerRound(tester, free);
    expect(freeFont.isKiwamiExclusive, isFalse);
  });

  testWidgets('極みの住人には、限定フォントが書かれ、アプリ全体でも使える', (tester) async {
    final kiwami = await _pumpQuiz(
      tester,
      onCompleted: () {},
      userId: 'u1',
      overrides: [
        watchedUserProvider('u1').overrideWith(
          (ref) => Stream.value(
            const AppUser(
              userId: 'u1',
              rhingSeed: 'a',
              subscriptionPlan: SubscriptionPlan.kiwami,
            ),
          ),
        ),
      ],
    );
    final font = await answerRound(tester, kiwami);
    expect(font, FontDesign.kiwiMaru);
    expect(kiwami.read(isKiwamiProvider('u1')), isTrue);
    expect(
      font.resolvedFor(
        AppLocale.japanese,
        kiwami: kiwami.read(isKiwamiProvider('u1')),
      ),
      FontDesign.kiwiMaru,
    );
  });

  testWidgets('狭い画面では、結果の画面も、ポップアップにせず画面全体に出る', (tester) async {
    await _pumpQuiz(tester, onCompleted: () {}, size: const Size(390, 800));
    await tester.tap(find.text('すっきり平ら'));
    await tester.pumpAndSettle();
    await _toResult(tester);
    expect(find.text('この設定にしました'), findsOneWidget);
    final panel = find.ancestor(
      of: find.text('この設定にする'),
      matching: find.byType(Material),
    );
    expect(tester.getSize(panel.last).width, 390);
    // 背景のホーム（プレビュー）は出さない。
    expect(find.textContaining('preview:'), findsNothing);
  });

  testWidgets('見本は文言の右に有り、全ての選択肢で縦の軸が揃う', (tester) async {
    await _pumpQuiz(tester, onCompleted: () {});
    final labels = ['透けるやわらかさ', 'すっきり平ら', '紙のへこみ'];
    final samples = find.byWidgetPredicate(
      (w) => w is SizedBox && w.width == 88 && w.height == 56,
    );
    final lefts = <double>{};
    for (final e in samples.evaluate()) {
      final box = e.renderObject! as RenderBox;
      lefts.add(box.localToGlobal(Offset.zero).dx);
    }
    expect(samples, findsNWidgets(TasteFeel.values.length));
    expect(lefts, hasLength(1));
    // 見本は、文言より右。
    final labelRight = tester.getTopRight(find.text(labels.last)).dx;
    expect(lefts.single, greaterThan(labelRight - 1));
  });

  for (final size in const [Size(390, 800), Size(1000, 800)]) {
    testWidgets('質問の見出しの高さは、質問が変わっても固定 $size', (tester) async {
      await _pumpQuiz(tester, onCompleted: () {}, size: size);
      final first = tester.getTopLeft(find.text('どんな手触りが好きですか')).dy;
      await tester.tap(find.text('次へ'));
      await tester.pumpAndSettle();
      final second = tester.getTopLeft(find.text('明るさは、どれが落ち着きますか')).dy;
      expect(second, first);
    });
  }

  testWidgets('控えの書き戻しは、画面の種類ごとの配置を書き、nullは変えず、従うは値を消す', (tester) async {
    final container = await _pumpQuiz(tester, onCompleted: () {});
    final ref = tester.element(find.byType(InitialSetupScreen)) as WidgetRef;
    final base = TasteSnapshot.capture(ref);
    // 全て書く。
    await base
        .copyWith(
          chipAlignmentWide: () => NavChipAlignment.center,
          listVertical: () => CategoryListVertical.top,
          listHorizontal: () => ListAlign.start,
          listVerticalWide: () => ListAlign.end,
        )
        .restore(ref);
    expect(
      container.read(navChipLayoutProvider).wideAlignment,
      NavChipAlignment.center,
    );
    expect(
      container.read(categoryListVerticalProvider),
      CategoryListVertical.top,
    );
    expect(
      container.read(categoryListHorizontalProvider),
      NavChipAlignment.start,
    );
    expect(
      container.read(categoryListVerticalWideProvider),
      NavChipAlignment.end,
    );

    // nullは、変えない。従うは、値を消す。
    await base
        .copyWith(
          chipAlignmentWide: () => null,
          listVertical: () => null,
          listHorizontal: () => ListAlign.follow,
          listVerticalWide: () => null,
        )
        .restore(ref);
    expect(
      container.read(navChipLayoutProvider).wideAlignment,
      NavChipAlignment.center,
    );
    expect(
      container.read(categoryListVerticalProvider),
      CategoryListVertical.top,
    );
    expect(container.read(categoryListHorizontalProvider), isNull);
    expect(
      container.read(categoryListVerticalWideProvider),
      NavChipAlignment.end,
    );
  });

  testWidgets('モバイルの横画面は、左に見出し・右に選択肢を並べ、見本を大きくする', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await _pumpQuiz(tester, onCompleted: () {}, size: const Size(900, 420));
    final title = tester.getRect(find.text('どんな手触りが好きですか'));
    final option = tester.getRect(find.text('すっきり平ら'));
    final sample = find.byWidgetPredicate(
      (w) => w is SizedBox && w.width == 88 * 1.6,
    );
    final sampleCount = sample.evaluate().length;
    final exception = tester.takeException();
    debugDefaultTargetPlatformOverride = null;
    expect(exception, isNull);
    expect(title.right, lessThan(option.left));
    expect(sampleCount, TasteFeel.values.length);
  });

  testWidgets('コンピューターの横画面も、左に見出し・右に選択肢を並べ、見本を大きくする', (tester) async {
    await _pumpQuiz(tester, onCompleted: () {}, size: const Size(1200, 700));
    final title = tester.getRect(find.text('どんな手触りが好きですか'));
    final option = tester.getRect(find.text('すっきり平ら'));
    expect(tester.takeException(), isNull);
    // 質問数は、1つだけ出る。
    expect(find.textContaining('1 / '), findsOneWidget);
    expect(title.right, lessThan(option.left));
    expect(
      find.byWidgetPredicate((w) => w is SizedBox && w.width == 88 * 1.6),
      findsNWidgets(TasteFeel.values.length),
    );
  });

  testWidgets('コンピューターの横画面の質問のポップアップは、画面の縦の中央に出る', (tester) async {
    await _pumpQuiz(tester, onCompleted: () {}, size: const Size(1200, 700));
    final popup = tester.getRect(
      find
          .ancestor(
            of: find.text('どんな手触りが好きですか'),
            matching: find.byWidgetPredicate(
              (w) => w is Material && w.shape is RoundedRectangleBorder,
            ),
          )
          .first,
    );
    expect((popup.center.dy - 350).abs(), lessThan(1));
  });

  testWidgets('設定を書き換える間は、文字ではなくスケルトンで覆う', (tester) async {
    await _pumpQuiz(tester, onCompleted: () {});
    await tester.tap(find.text('すっきり平ら'));
    await tester.pumpAndSettle();
    // 結果の画面へ進む操作の途中（幕が出ている間）を見る。
    for (var i = 0; i < 20 && find.text('次へ').evaluate().isNotEmpty; i++) {
      final last = find.text('次へ');
      await tester.tap(last);
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byType(ApplySkeleton).evaluate().isNotEmpty) break;
      await tester.pumpAndSettle();
    }
    expect(find.byType(ApplySkeleton), findsOneWidget);
    expect(find.text('設定しています'), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('手触りの見本は、どのスタイルでも、文字を大きくしても溢れない', (tester) async {
    for (final scale in const [1.0, 1.5, 2.0]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pumpQuiz(tester, onCompleted: () {});
      expect(find.text('透けるやわらかさ'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'scale $scale');
    }
  });

  testWidgets('選択の動きの設定は、賑やかさに答えた時だけ変わる', (tester) async {
    final container = await _pumpQuiz(tester, onCompleted: () {});
    await tester.tap(find.text('すっきり平ら'));
    await tester.pumpAndSettle();
    await _toResult(tester);
    expect(container.read(selectionMotionProvider), SelectionMotion.liquid);
    expect(container.read(darkVariantProvider).name, 'standard');
  });
}
