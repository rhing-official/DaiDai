import 'package:daidai/features/guide/tutorial/practice_repositories.dart';
import 'package:daidai/models/calendar_system.dart';
import 'package:daidai/widgets/selection_motion_demo.dart';
import 'package:daidai/widgets/slide_transition_demo.dart';
import 'package:daidai/models/calendar_week_start.dart';
import 'package:daidai/providers/calendar_system_provider.dart';
import 'package:daidai/providers/calendar_week_start_provider.dart';
import 'package:daidai/providers/holiday_settings_provider.dart';
import 'package:daidai/features/settings/settings_tab.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/app_user.dart';
import 'package:daidai/models/chat_layout_style.dart';
import 'package:daidai/models/font_design.dart';
import 'package:daidai/models/message_time_format.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/models/slide_transition_style.dart';
import 'package:daidai/providers/chat_layout_style_provider.dart';
import 'package:daidai/providers/slide_transition_style_provider.dart';
import 'package:daidai/providers/custom_accent_colors_provider.dart';
import 'package:daidai/providers/draft_sync_enabled_provider.dart';
import 'package:daidai/providers/font_design_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/models/send_key_mode.dart';
import 'package:daidai/models/sticker_send_mode.dart';
import 'package:daidai/providers/message_time_format_provider.dart';
import 'package:daidai/providers/removed_default_color_presets_provider.dart';
import 'package:daidai/providers/notification_sound_provider.dart';
import 'package:daidai/providers/ringtone_sound_provider.dart';
import 'package:daidai/providers/send_key_mode_provider.dart';
import 'package:daidai/models/talks_list_layout_style.dart';
import 'package:daidai/providers/sticker_send_mode_provider.dart';
import 'package:daidai/providers/talks_list_layout_style_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/ring_list_scope.dart';
import 'package:daidai/providers/theme_mode_provider.dart';
import 'package:daidai/providers/home_shell_providers.dart';
import 'package:daidai/models/residence.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/repositories/residence_repository.dart';
import 'package:daidai/widgets/interactive_swipe_back.dart';
import 'package:daidai/widgets/slide_drilldown.dart';
import 'package:daidai/widgets/uniform_block_column.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 設定タブの2ペイン表示（左にカテゴリ一覧、右に選んだカテゴリの中身を
// 見出し付きセクションとして1ページにまとめて表示する。2026-07-24変更で
// サイドバーの階層を最上位カテゴリの1段だけに留めた）が、内側のListView
// （例: 色セクションのアクセントカラーピッカー）を含めてクラッシュせずに
// 描画・行き来出来ることを確認する回帰テスト。
//
// 2ペイン表示は十分な横幅を必要とする為、デフォルトのテストサーフェス
// （800x600）だと2ペイン表示のしきい値を満たさない。実際の想定利用シーン
// （広いデスクトップ画面）に合わせ、十分広いサーフェスサイズを明示的に指定する。
class _FakeResidenceRepository implements ResidenceRepository {
  @override
  Future<Residence?> getResidence(String userId) async => null;

  @override
  Future<void> saveResidence(String userId, Residence residence) async {}
}

Future<void> _pumpSettingsTab(
  WidgetTester tester, {
  List<Override> extraOverrides = const [],
  AppUiStyle uiStyle = AppUiStyle.flat,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
        initialAccentColorProvider.overrideWithValue(const Color(0xFFF08300)),
        initialCustomAccentColorsProvider.overrideWithValue(const []),
        initialRemovedDefaultColorPresetsProvider.overrideWithValue(const {}),
        initialGekigaBackgroundColorProvider.overrideWithValue(
          const Color(0xFFC1272D),
        ),
        initialSendKeyModeProvider.overrideWithValue(SendKeyMode.enterToSend),
        initialStickerSendModeProvider.overrideWithValue(StickerSendMode.line),
        initialDraftSyncEnabledProvider.overrideWithValue(true),
        initialMessageTimeFormatProvider.overrideWithValue(
          MessageTimeFormat.h24,
        ),
        initialSlideTransitionStyleProvider.overrideWithValue(
          SlideTransitionStyle.slideBlur,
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
        initialCalendarWeekStartProvider.overrideWithValue(
          CalendarWeekStart.sunday,
        ),
        initialCalendarSystemProvider.overrideWithValue(
          CalendarSystem.gregorian,
        ),
        initialHolidaySettingsProvider.overrideWithValue(
          const HolidaySettings(),
        ),
        initialAppUiStyleProvider.overrideWithValue(uiStyle),
        initialFontDesignProvider.overrideWithValue(FontDesign.hannariMincho),
        initialRingtoneSoundProvider.overrideWithValue(null),
        // 通知ページ（音設定）が参照する、端末に保存されたカスタム音源・通知音。
        initialRingtoneCustomSoundProvider.overrideWithValue(null),
        initialNotificationSoundProvider.overrideWithValue(null),
        initialNotificationCustomSoundProvider.overrideWithValue(null),
        residenceRepositoryProvider.overrideWithValue(
          _FakeResidenceRepository(),
        ),
        // 語らいのページのブロック一覧が読む。
        blockRepositoryProvider.overrideWithValue(PracticeBlockRepository()),
        ...extraOverrides,
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: SettingsTab(
            currentUser: AppUser(userId: 'u1', rhingSeed: 'taro'),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

// 狭い画面（サイドバー+ドリルダウン方式）でのカテゴリ切り替えスワイプの
// 回帰テスト用。760のブレークポイント未満の幅にする。
Future<void> _pumpSettingsTabNarrow(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
        initialAccentColorProvider.overrideWithValue(const Color(0xFFF08300)),
        initialCustomAccentColorsProvider.overrideWithValue(const []),
        initialRemovedDefaultColorPresetsProvider.overrideWithValue(const {}),
        initialGekigaBackgroundColorProvider.overrideWithValue(
          const Color(0xFFC1272D),
        ),
        initialSendKeyModeProvider.overrideWithValue(SendKeyMode.enterToSend),
        initialStickerSendModeProvider.overrideWithValue(StickerSendMode.line),
        initialDraftSyncEnabledProvider.overrideWithValue(true),
        initialMessageTimeFormatProvider.overrideWithValue(
          MessageTimeFormat.h24,
        ),
        initialSlideTransitionStyleProvider.overrideWithValue(
          SlideTransitionStyle.slideBlur,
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
        initialCalendarWeekStartProvider.overrideWithValue(
          CalendarWeekStart.sunday,
        ),
        initialCalendarSystemProvider.overrideWithValue(
          CalendarSystem.gregorian,
        ),
        initialHolidaySettingsProvider.overrideWithValue(
          const HolidaySettings(),
        ),
        initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
        initialFontDesignProvider.overrideWithValue(FontDesign.hannariMincho),
        initialRingtoneSoundProvider.overrideWithValue(null),
        // 通知ページ（音設定）が参照する、端末に保存されたカスタム音源・通知音。
        initialRingtoneCustomSoundProvider.overrideWithValue(null),
        initialNotificationSoundProvider.overrideWithValue(null),
        initialNotificationCustomSoundProvider.overrideWithValue(null),
        residenceRepositoryProvider.overrideWithValue(
          _FakeResidenceRepository(),
        ),
        // 語らいのページのブロック一覧が読む。
        blockRepositoryProvider.overrideWithValue(PracticeBlockRepository()),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: SettingsTab(
            currentUser: AppUser(userId: 'u1', rhingSeed: 'taro'),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  // 選択の動きの実演は、常に動き続けるので、`pumpAndSettle`が終わらない。止めておく。
  setUpAll(() {
    SelectionMotionDemo.autoplay = false;
    SlideTransitionDemo.autoplay = false;
  });
  testWidgets('囲み: 一覧の項目は、文字の外（横いっぱい）を何回押しても選べる', (tester) async {
    await _pumpSettingsTab(
      tester,
      uiStyle: AppUiStyle.chalk,
      extraOverrides: [
        initialSelectionMotionProvider.overrideWithValue(SelectionMotion.ring),
      ],
    );
    Future<void> tapBlank(String title) async {
      final tile = find
          .ancestor(of: find.text(title).first, matching: find.byType(ListTile))
          .first;
      final rect = tester.getRect(tile);
      // 文字から離れた、行の右寄り
      final at = Offset(rect.right - 20, rect.center.dy);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(at);
      await tester.pump();
      await mouse.down(at);
      await tester.pump(const Duration(milliseconds: 40));
      await mouse.up();
      await mouse.removePointer();
      await tester.pumpAndSettle();
      // 選択中の枠が、押した行に移っている
      final ring = tester.getRect(find.byType(RingOutline).first);
      expect(ring.center.dy, closeTo(rect.center.dy, 2), reason: title);
    }

    for (final title in ['使い心地', '語らい', '通知', 'アカウント', '使い心地', '運営']) {
      await tapBlank(title);
    }
    // 最後に押した「運営」が選ばれている（選択中の枠が、その行にある）
    expect(find.byType(SettingsTab), findsOneWidget);
  });

  testWidgets('ライセンスのパッケージ詳細を開いた状態で戻ると、アプリについてではなくライセンス一覧へ1階層だけ戻る', (
    tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'DaiDai',
      packageName: 'jp.rhing.daidai',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    LicenseRegistry.addLicense(
      () => Stream.value(
        const LicenseEntryWithLineBreaks(['test_package'], 'test license text'),
      ),
    );
    await _pumpSettingsTabNarrow(tester);
    await tester.tap(find.text('運営'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('アプリについて'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('オープンソースライセンス'));
    await tester.pumpAndSettle();
    expect(find.text('test_package'), findsOneWidget);

    // パッケージ一覧の1件目を開く。
    await tester.tap(find.text('test_package'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('test license text'), findsOneWidget);

    // 1回目の右スワイプ: 本文から一覧へ（アプリについてには戻らない）。
    await tester.fling(
      find.byType(InteractiveSwipeBackTransition).last,
      const Offset(300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('test license text'), findsNothing);
    expect(find.text('test_package'), findsOneWidget);

    // 2回目: ライセンス一覧からアプリについてへ。
    await tester.fling(
      find.byType(InteractiveSwipeBackTransition).last,
      const Offset(300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('test_package'), findsNothing);
    expect(find.text('オープンソースライセンス'), findsOneWidget);
  });

  // 設定＞運営の下位階層（アプリについて等）は、コンピューターでは運営の
  // 一覧の右隣に並べて表示し、タブレット・スマホは従来どおり一覧の上に
  // 重ねて表示する（2026-10-10）。flutter_testの既定プラットフォームは
  // Androidで、幅1400x900は`classifyDevice`上タブレットになる。
  testWidgets('コンピューターでは運営の「アプリについて」が一覧の右隣に並んで表示される', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    try {
      await _pumpSettingsTab(tester);
      await tester.tap(find.text('運営'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('アプリについて'));
      await tester.pumpAndSettle();

      // 運営の一覧（お便り・アプリについて）が見えたまま、右に内容が出る。
      expect(find.text('お便り'), findsOneWidget);
      expect(find.text('アプリについて'), findsOneWidget);
      expect(find.text('オープンソースライセンス'), findsOneWidget);
      expect(find.byType(SlideDrilldownStack), findsNothing);
      expect(
        tester.getTopLeft(find.text('オープンソースライセンス')).dx,
        greaterThan(tester.getTopRight(find.text('お便り')).dx),
      );
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('タブレットでは運営の「アプリについて」は従来どおり重ねて表示される', (tester) async {
    await _pumpSettingsTab(tester);
    await tester.tap(find.text('運営'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('アプリについて'));
    await tester.pumpAndSettle();

    expect(find.byType(SlideDrilldownStack), findsOneWidget);
  });

  testWidgets('既定でアカウントページが選択され、Rhing Seedの値が表示される', (tester) async {
    await _pumpSettingsTab(tester);

    // サイドバーからクリックしなくても、既定でアカウントが選ばれている。
    expect(find.text('Rhing Seed'), findsOneWidget);
    // アカウントの切り替えの欄にも同じ値が出る。
    expect(find.text('@taro'), findsWidgets);
  });

  testWidgets('アカウントページには各セクションがドリルダウンなしで一度に表示される', (tester) async {
    await _pumpSettingsTab(tester);

    // サイドバーのタイルと内容ペインの見出しの両方に「アカウント」の文字が
    // 出る為、サイドバー側（先に見つかる方）をタップする。
    await tester.tap(find.text('アカウント').first);
    await tester.pumpAndSettle();

    // 旧実装ではセキュリティ配下（パスワード等）を見るには「セキュリティ」を
    // タップしてさらに列を開く必要があったが、現在は最初から1ページに
    // まとまっている為、クリックなしで全て同時に見える。
    // （パスワード認証はDaiDaiに存在しない方針の為、項目自体が無い。）
    expect(find.text('2段階認証'), findsOneWidget);
    expect(find.text('パスキー'), findsOneWidget);
    expect(find.text('QRコードでログイン'), findsOneWidget);
    // 下の方の行は、スクロールするまで作られない。
    await tester.scrollUntilVisible(
      find.text('アカウントを削除'),
      200,
      scrollable: find
          .ancestor(of: find.text('2段階認証'), matching: find.byType(Scrollable))
          .first,
    );
    expect(find.text('ログアウト', skipOffstage: false), findsOneWidget);
    // 行を足してページが長くなり、下の方は表示領域の外になりうるため
    // 画面外の要素も探す。
    expect(find.text('アカウントを削除', skipOffstage: false), findsOneWidget);

    // 別のカテゴリ（アプリケーション）に切り替えると、アカウントの内容は消える。
    await tester.tap(find.text('使い心地'));
    await tester.pumpAndSettle();
    expect(find.text('2段階認証'), findsNothing);
  });

  testWidgets('アプリケーションページには色・UI・文字・言語セクションが一度に表示される（内側ListViewがクラッシュしない）', (
    tester,
  ) async {
    await _pumpSettingsTab(tester);

    await tester.tap(find.text('使い心地'));
    await tester.pumpAndSettle();

    expect(find.text('アクセントカラー'), findsOneWidget);
    // 背景・アクセントカラー・フォントカラー・アクセント上の4つが、それぞれ「プリセット」を持つ
    // （2026-11-18に3つ、2026-11-26に背景のカラーコードを足して4つ）。
    expect(find.text('プリセット'), findsNWidgets(4));

    // UIスタイルの選択肢が3つ（フラット/劇画/デッサン）に増え、更に
    // 文字色設定・フォントデザインの選択肢増加（2026-09-14）でページが
    // 更に縦に伸びたことで、「文字」（Typographyセクション見出し）・
    // 「表示言語」がSliverListの遅延構築で最初はマウントされていない
    // （2026-08-25、2026-09-14追記）。2ペイン表示は左のサイドバーも同時に
    // Scrollableの為、既定の「Scrollableを1つだけ探す」挙動と衝突しない
    // よう、右ページのScrollableを明示して探す。
    //
    // 以前は「アクセントカラー」等、スクロールで画面外に出て遅延構築から
    // 外れうるテキストを足場（`find.ancestor`の探索元）にしていたが、
    // フォントデザインの選択肢が増えてスクロール距離が伸びたことで、
    // 1回のスクロール中に足場自体がマウント解除されてしまい失敗するように
    // なった（2026-09-14）。Scrollableウィジェット自体は自分の子が
    // 画面外に出てもマウント解除されない（スクロールされているのは中身の
    // 子であって、リスト自体ではない為）ため、`find.byType(Scrollable)`
    // で直接特定する（サイドバー・右ページの順で2つあるうちの2つ目）方が
    // スクロール距離に依存せず安定する。
    final applicationScrollable = find.byType(Scrollable).at(1);
    // 2026-10時点のアプリケーションページは、外観・UI・アクセントカラー・
    // フォントカラー・フォントデザイン・言語・時刻の表示方法・パスコードロックの
    // 順（旧「文字」「表示言語」の見出しは、フォントカラー／フォントデザイン／
    // 言語に分かれた）。下の方の見出しは遅延構築の為、スクロールして探す。
    await tester.scrollUntilVisible(
      find.text('フォントデザイン'),
      300,
      scrollable: applicationScrollable,
    );
    expect(find.text('フォントデザイン'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('言語'),
      300,
      scrollable: applicationScrollable,
    );
    expect(find.text('言語'), findsOneWidget);
  });

  testWidgets('狭い画面のドリルダウン中に左スワイプで指追従で右隣のタブへの移動を中継し、右スワイプで一覧へ戻る（回帰テスト）', (
    tester,
  ) async {
    await _pumpSettingsTabNarrow(tester);

    // カテゴリ一覧から「アプリケーション」（アカウント→アプリケーション→
    // 語らい→通知の2番目）へドリルダウンする（2026-07-30、入力カテゴリを
    // 廃止して語らいへ統合した為、以前あった「入力」の段は無くなった）。
    await tester.tap(find.text('使い心地'));
    await tester.pumpAndSettle();
    // 画面遷移をUIの直下へ移した（2026-11-06）為、狭い画面の最初の表示に
    // アクセントカラーは入らない。アプリケーションページの目印には「UI」を使う。
    expect(find.text('スタイル'), findsOneWidget);

    // 左スワイプは、次のカテゴリではなく、指追従で右隣のタブへ中継する（2026-12-10）。
    // この試験にはホームが無いので、依頼だけを確かめ、画面は動かない。
    final container = ProviderScope.containerOf(
      tester.element(find.byType(InteractiveSwipeBackTransition)),
    );
    final deltas = <double>[];
    double? endVelocity;
    container.read(homeTabDragControllerProvider)
      ..onDelta = deltas.add
      ..onEnd = (v) => endVelocity = v;
    await tester.fling(
      find.byType(InteractiveSwipeBackTransition),
      const Offset(-300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(deltas.fold<double>(0, (a, b) => a + b), lessThan(-100));
    expect(endVelocity, isNotNull);
    expect(find.text('スタイル'), findsOneWidget);

    // 右スワイプすると、隣接カテゴリではなく常にカテゴリ一覧へ戻る。
    await tester.fling(
      find.byType(InteractiveSwipeBackTransition),
      const Offset(300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveSwipeBackTransition), findsNothing);
    expect(find.text('使い心地'), findsOneWidget); // 一覧のカテゴリ名として表示される
  });

  testWidgets('語らいページにはメッセージの表示・送信キー設定も含まれる'
      '（2026-07-30、アプリケーション/入力カテゴリからの統合）', (tester) async {
    // 狭い画面のドリルダウンにする。
    await _pumpSettingsTabNarrow(tester);

    await tester.tap(find.text('語らい'));
    await tester.pumpAndSettle();

    // `SlideDrilldown`導入（2026-09-12）によりカテゴリ一覧（master）が
    // 詳細ページの裏で常時マウントされ続ける為、狭い画面でも
    // Scrollableが2つ（一覧側・詳細ページ側）同時に存在する。
    // scrollUntilVisibleの既定の「Scrollableを1つだけ探す」挙動と
    // 衝突しないよう、詳細ページ側のScrollableを明示して探す。
    // `SlideDrilldown`はdetailだけを`Positioned.fill`で包む
    // （masterは素のStack子）ため、スクロール位置に左右されない
    // 安定した目印としてPositionedを経由して絞り込む。
    final talkPageScrollable = find.descendant(
      of: find.descendant(
        of: find.byType(SlideDrilldownStack),
        matching: find.byType(Positioned),
      ),
      matching: find.byType(Scrollable),
    );
    // ブロックしたユーザー・プロフィールカードの各セクションは、テスト環境に
    // Firebaseが初期化されていないためエラー表示になるが、その下に続く
    // メッセージの表示・送信キー設定のセクション自体はそれとは独立して
    // 描画される。ページが縦に長くSliverListの遅延構築で最初は
    // マウントされていない為、scrollUntilVisibleでスクロールしてから探す。
    await tester.scrollUntilVisible(
      find.text('メッセージの表示'),
      300,
      scrollable: talkPageScrollable,
    );
    expect(find.text('メッセージの表示'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('メッセージの送信キー'),
      300,
      scrollable: talkPageScrollable,
    );
    expect(find.text('メッセージの送信キー'), findsOneWidget);

    // 一覧へ戻り（右スワイプ）、アプリケーションページには両方とも
    // もう出てこないことを確認する（見つからない場合の判定はスクロール
    // 位置に依存しない為、ここではscrollUntilVisible不要）。
    await tester.fling(
      find.byType(InteractiveSwipeBackTransition),
      const Offset(300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('使い心地'));
    await tester.pumpAndSettle();
    expect(find.text('メッセージの表示'), findsNothing);
    expect(find.text('メッセージの送信キー'), findsNothing);
  });

  testWidgets('運営の「使い方ガイド」の一覧は、右スワイプで運営へ戻る（詳細ページは無い）', (tester) async {
    await _pumpSettingsTabNarrow(tester);
    await tester.tap(find.text('運営'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('使い方ガイド'));
    await tester.pumpAndSettle();
    expect(find.text('知りたい機能を選んで下さい。'), findsOneWidget);

    await tester.fling(
      find.byType(InteractiveSwipeBackTransition).last,
      const Offset(300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('知りたい機能を選んで下さい。'), findsNothing);
    expect(find.text('使い方ガイド'), findsOneWidget);
  });

  testWidgets('コンピューターでは設定の「居住地」が一覧の右隣に並んで開き、別画面へは移らない', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    try {
      await _pumpSettingsTab(tester);
      await tester.tap(find.text('居住地'));
      await tester.pumpAndSettle();
      // 一覧（アカウント）を残したまま、右に居住地の入力欄が出る。
      expect(find.text('居住地'), findsWidgets);
      expect(find.byKey(const ValueKey('residence-language')), findsOneWidget);
      expect(find.textContaining('Rhing Seed'), findsWidgets);
      expect(find.byType(AppBar), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('モバイルでは設定の「居住地」をポップアップで開き、閉じるでアカウントへ戻る', (tester) async {
    await _pumpSettingsTabNarrow(tester);
    await tester.tap(find.text('アカウント'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('居住地'));
    await tester.pumpAndSettle();
    // 階層を重ねず、ポップアップ（ダイアログ）として開く（2026-11-14）。
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byKey(const ValueKey('residence-language')), findsOneWidget);

    await tester.tap(find.text('閉じる'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('residence-language')), findsNothing);
    expect(find.text('居住地'), findsOneWidget);
  });

  // 項目のブロックは、全てのデザイン・選択の動きで、一番大きい項目の幅と高さに揃う
  // （2026-12-10）。囲みも、親の幅いっぱいに広げない。
  for (final style in [
    AppUiStyle.flat,
    AppUiStyle.glass,
    AppUiStyle.block,
    AppUiStyle.chalk,
    AppUiStyle.kinari,
  ]) {
    for (final motion in SelectionMotion.values) {
      testWidgets('設定の項目は、全て同じ大きさ（$style・$motion）', (tester) async {
        await _pumpSettingsTab(
          tester,
          uiStyle: style,
          extraOverrides: [
            initialSelectionMotionProvider.overrideWithValue(motion),
          ],
        );
        final column = find.byType(UniformBlockColumn);
        expect(column, findsOneWidget);
        final kids = tester
            .widgetList<Widget>(
              find.descendant(of: column, matching: find.byType(ListTile)),
            )
            .toList();
        expect(kids.length, greaterThan(2));
        final sizes = {for (final t in kids) tester.getSize(find.byWidget(t))};
        expect(sizes.length, 1, reason: '項目の大きさが揃っていない: $sizes');
      });
    }
  }

  testWidgets('横画面の設定の詳細は、カテゴリが違っても、ページの上余白が揃う', (tester) async {
    await _pumpSettingsTab(tester);

    double topOf(String key) {
      final list = tester.widget<ListView>(
        find.byKey(PageStorageKey<String>(key)),
      );
      return (list.padding! as EdgeInsets).top;
    }

    final account = topOf('settings-account');
    await tester.tap(find.text('通知').first);
    await tester.pumpAndSettle();
    expect(topOf('settings-notifications'), account);
  });

  testWidgets('語らいは2列で、メッセージ画面の上の名前とメンバーが1列目の最下に出る', (tester) async {
    await _pumpSettingsTab(tester);
    await tester.tap(find.text('語らい').first);
    await tester.pumpAndSettle();

    Offset at(String text) => tester.getTopLeft(find.text(text).first);
    final blocked = at('ブロックしたユーザー');
    final nameLine = at('メッセージ画面の上に名前とメンバーを表示');
    final advanced = at('詳細設定');
    expect(nameLine.dx, blocked.dx, reason: '1列目に有る');
    expect(nameLine.dy, greaterThan(blocked.dy));
    expect(advanced.dx, greaterThan(blocked.dx), reason: '2列目に有る');
  });

  testWidgets('使い心地を3列に並べた時、2列目以降の先頭の見出しの上端が揃い、好みの入口とUIパックは1列目に収まる', (
    tester,
  ) async {
    await _pumpSettingsTab(tester);
    tester.view.physicalSize = const Size(2000, 900);
    await tester.pumpAndSettle();
    await tester.tap(find.text('使い心地').first);
    await tester.pumpAndSettle();

    double topOf(String text) => tester.getTopLeft(find.text(text).first).dy;
    final tops = {topOf('アクセントカラー'), topOf('メニューチップ')};
    expect(tops.length, 1, reason: '列の先頭の高さが揃っていない: $tops');

    // 入口とUIパックは1列目（2列目の見出しより左）に収まる。
    final pack = tester.getRect(find.text('UIパック').first);
    final second = tester.getTopLeft(find.text('アクセントカラー').first).dx;
    expect(pack.right, lessThan(second), reason: '1列目に収まっていない');
    final first = tester.getTopLeft(find.text('背景').first).dy;
    expect(first, greaterThan(pack.bottom), reason: '1列目の区画は入口の下');
  });
}
