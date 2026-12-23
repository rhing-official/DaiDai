import 'utils/notification_target.dart';
import 'widgets/screen_edge_inset.dart';
import 'widgets/android_nav_bar_inset.dart';
import 'widgets/account_switch_overlay.dart';
import 'dart:async' show Timer, unawaited;
import 'dart:io' show Platform;

import 'package:appflowy_editor/appflowy_editor.dart'
    show AppFlowyEditorLocalizations;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart'
    show kDebugMode, kIsWeb, LicenseRegistry, LicenseEntryWithLineBreaks;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show BrowserContextMenu, SystemUiOverlayStyle, rootBundle;
import 'widgets/back_debug_overlay.dart';
import 'widgets/always_animated_image.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:google_fonts/google_fonts.dart';

import 'features/guide/tutorial/tutorial_overlay.dart';
import 'features/call/call_overlay.dart';
import 'features/call/incoming_call_banner.dart';
import 'features/call/urgent_call.dart';
import 'features/call/call_end_jump.dart';
import 'features/call/lock_screen_guard.dart';
import 'features/call/ring_launch_overlay.dart';
import 'features/call/pinned_call_overlay.dart';
import 'features/call/group_incoming_call_listener.dart';
import 'features/call/pip_controller.dart';
import 'firebase_options.dart';
import 'utils/perf_probe.dart';
import 'utils/user_watch_log.dart';
import 'push_notifications.dart';
import 'l10n/app_locale.dart';
import 'models/app_ui_style.dart';
import 'providers/talk_icon_cache_provider.dart';
import 'providers/talk_name_cache_provider.dart';
import 'providers/talk_shape_cache_provider.dart';
import 'providers/success_banner_enabled_provider.dart';
import 'providers/repository_providers.dart';
import 'providers/kiwami_providers.dart';
import 'providers/accent_color_provider.dart';
import 'providers/room_list_swipe_action_provider.dart';
import 'providers/app_locale_provider.dart';
import 'providers/design_pins_provider.dart';
import 'providers/font_pins_provider.dart';
import 'providers/theme_pack_provider.dart';
import 'theme/block/block_tokens.dart';
import 'providers/app_ui_style_provider.dart';
import 'providers/chat_layout_style_provider.dart';
import 'providers/icon_split_layout_provider.dart';
import 'providers/text_size_provider.dart';
import 'models/dark_variant.dart';
import 'providers/background_schedule_provider.dart';
import 'providers/custom_appearance_provider.dart';
import 'providers/custom_background_colors_provider.dart';
import 'providers/selection_motion_provider.dart';
import 'providers/background_particles_provider.dart';
import 'providers/public_plaza_browse_provider.dart';
import 'providers/slide_pick_enabled_provider.dart';
import 'providers/tab_switch_transition_provider.dart';
import 'providers/slide_transition_style_provider.dart';
import 'providers/conversation_sort_order_provider.dart';
import 'providers/custom_accent_colors_provider.dart';
import 'providers/custom_font_colors_provider.dart';
import 'providers/removed_default_color_presets_provider.dart';
import 'providers/draft_sync_enabled_provider.dart';
import 'providers/category_list_alignment_provider.dart';
import 'providers/icon_split_mirrored_provider.dart';
import 'providers/join_video_camera_on_provider.dart';
import 'providers/nav_chip_layout_provider.dart';
import 'providers/font_design_provider.dart';
import 'providers/gekiga_background_color_provider.dart';
import 'providers/last_opened_room_provider.dart';
import 'providers/calendar_system_provider.dart';
import 'providers/calendar_week_start_provider.dart';
import 'providers/holiday_settings_provider.dart';
import 'providers/message_time_format_provider.dart';
import 'providers/notification_sound_provider.dart';
import 'providers/ringtone_sound_provider.dart';
import 'providers/send_key_mode_provider.dart';
import 'providers/sticker_send_mode_provider.dart';
import 'providers/talks_list_layout_style_provider.dart';
import 'providers/appearance_colors_provider.dart';
import 'providers/call_display_provider.dart';
import 'providers/call_sound_enabled_provider.dart';
import 'providers/dark_variant_provider.dart';
import 'providers/theme_mode_provider.dart';
import 'router/app_router.dart';
import 'utils/page_reload/app_restart.dart';
import 'router/back_stack.dart';
import 'utils/app_animation_binding.dart';
import 'providers/animation_preference_provider.dart';
import 'utils/android_notification_sound_sync.dart';
import 'theme/app_theme.dart';
import 'theme/style_shape_theme.dart';
import 'theme/style_shapes.dart';
import 'theme/theme_snap.dart';
import 'theme/block/block_theme.dart';
import 'theme/chalk/chalk_paint.dart';
import 'theme/backdrop_base.dart';
import 'widgets/background_particles.dart';
import 'theme/chalk/chalk_theme.dart';
import 'theme/kinari/kinari_theme.dart';
import 'theme/slant/slant_theme.dart';
import 'theme/gekiga/gekiga_theme.dart';
import 'theme/glass/glass_theme.dart';
import 'utils/no_vertical_overscroll_behavior.dart';
import 'utils/system_overlay.dart';
import 'utils/web_redirect_sign_in.dart';

Future<void> main() async {
  AppAnimationBinding.ensureInitialized();
  // 【一時的な診断・原因が分かったら削除する】2026-11-12: 新規登録の直後に出る
  // 「ProviderSubscription.read on a subscription that was closed」の発生元の部品を
  // 特定するため、このエラーに限り、部品の名前と呼び出しの順序（スタック）を
  // 「[DIAG-CLOSED]」で始まる1件のログにして2回だけ出す。Flutterは通常、最初の1件しか
  // 詳細を出さず、以降は1行の要約になるため。
  var closedSubscriptionReports = 0;
  final previousOnError = FlutterError.onError;
  if (kDebugMode) {
    FlutterError.onError = (details) {
      if (closedSubscriptionReports < 2 &&
          details.exceptionAsString().contains('ProviderSubscription.read')) {
        closedSubscriptionReports++;
        final info =
            details.informationCollector
                ?.call()
                .map((node) => node.toStringDeep())
                .join('\n') ??
            '';
        debugPrint(
          '[DIAG-CLOSED #$closedSubscriptionReports] ${details.context?.toStringDeep()}\n'
          '$info\n${details.stack}',
        );
      }
      previousOnError?.call(details);
    };
  }
  // 【一時的な診断・原因が分かったら削除する】2026-11-15: リリース版のAPKでノート（マークダウン）が
  // 灰色の画面（エラー表示）になる原因を特定するため、リリース版でも例外の内容とスタックを
  // 「[DIAG-ERR]」で始まるログに出す（リリース版は通常、中身が隠れる）。最初の8件だけ。
  if (!kDebugMode) {
    var errReports = 0;
    final prev = FlutterError.onError;
    FlutterError.onError = (details) {
      if (errReports < 8) {
        errReports++;
        debugPrint(
          '[DIAG-ERR #$errReports] ${details.exceptionAsString()}\n${details.stack}',
        );
      }
      prev?.call(details);
    };
  }
  // 劇画UIスタイルの見出しフォント（Anton）はGoogle CDNから実行時取得せず、
  // アプリに同梱したファイルのみを使う（プライバシーファースト方針に
  // 合わせ、外部通信を発生させない為）。
  GoogleFonts.config.allowRuntimeFetching = false;
  // 既定のハッシュURL戦略（例: /#/join/xxx）のままだと、招待リンク
  // （例: https://.../join/xxx/yyy、ハッシュ無し）を新しいタブで直接開いた際に
  // go_routerがURLのパス部分をハッシュとして読み取れず、常にルート（語らい
  // タブ）へフォールバックしてしまっていた（招待リンクを踏んでも語らいが
  // 開くだけで何も起きない不具合の原因）。パスベースのURL戦略に切り替える。
  usePathUrlStrategy();
  // Web版は、右クリックでブラウザのメニューを出さない（2026-12-08、ユーザー指示）。入力欄と
  // 部分選択には、代わりにFlutterのメニューが出る。
  if (kIsWeb) unawaited(BrowserContextMenu.disableContextMenu());
  // 本番ドメインのWebは、Googleログインを同じタブのリダイレクトで行う為、Firebaseの認証画面を
  // 自分のドメイン経由にする（[useWebRedirectSignIn]、中継は`cloudflare/worker.js`）。
  final firebaseOptions = useWebRedirectSignIn
      ? DefaultFirebaseOptions.currentPlatform.copyWith(
          authDomain: kWebAuthProxyHost,
        )
      : DefaultFirebaseOptions.currentPlatform;
  await Firebase.initializeApp(options: firebaseOptions);
  // リダイレクトで戻ってきた時のログインを、起動直後に完了させる（失敗・2段階認証の要求は
  // ログイン画面が同じFutureから受け取る）。
  unawaited(awaitWebRedirectResult().catchError((_) {}));
  // Firestoreのオフライン永続化キャッシュを有効化する（2026-09-10追加）。
  // 未指定だとWeb版は特にメモリキャッシュのみとなり、画面を離れて購読が
  // 切れるたびに毎回サーバーへ再取得しに行くことになる。webPersistentTabManagerに
  // マルチタブ対応を明示指定し、開発中に複数タブを開く運用（別アカウントでの
  // 動作確認等）でpersistenceが片方だけメモリにフォールバックしないようにする。
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    webPersistentTabManager: WebPersistentMultipleTabManager(),
  );
  // 診断用のビルドだけ、Firestoreの内部のログを出す（`--dart-define=DAIDAI_DIAG=true`）。
  // 名前・アイコンが出なくなる件の調査用で、通常のビルドでは出さない（2026-12-22）。
  if (const bool.fromEnvironment('DAIDAI_DIAG')) {
    FirebaseFirestore.setLoggingEnabled(true);
  }
  // プッシュ通知（Web + Androidのみ、lib/push_notifications.dart参照）。
  // バックグラウンドハンドラの登録・ローカル通知チャンネルの初期化は
  // 認証状態に関わらず一度だけ行う（実際のトークン登録・権限リクエストは
  // ログイン後に`PushNotificationBootstrap`が行う）。
  // Windows・Linuxには`firebase_messaging`の実装が無いため登録しない（2026-11-12）。
  if (kIsWeb || !(Platform.isWindows || Platform.isLinux)) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }
  await initializeLocalNotifications();
  await initializeIosRemoteNotifications();
  // Web以外では、アカウントを切り替えた後に、この関数でアプリ全体の状態を作り直す
  // （Webはページの再読み込み、2026-11-12）。
  appRestartHook = () => _launchApp(firstLaunch: false);
  // 別アカウント宛ての着信・通知から切り替えた直後（行き先が保存されている）は、読み込みの間
  // スケルトンを出す。行き先を処理しないまま残らないよう、20秒で必ず閉じる（2026-11-25）。
  if (await hasSavedNotificationTarget()) {
    accountSwitchBusy.value = true;
    Timer(const Duration(seconds: 20), () => accountSwitchBusy.value = false);
  }
  await _launchApp(firstLaunch: true);
}

/// 端末内の設定を読み込んで、`ProviderScope`ごとアプリを起動する。切り替えの後は、
/// 新しい`ProviderScope`（`UniqueKey`）で、前のアカウントの状態を捨てて作り直す。
Future<void> _launchApp({required bool firstLaunch}) async {
  final initialAccentColor = await loadInitialAccentColor();
  final initialAccentColorsByStyle = await loadInitialAccentColorsByStyle();
  final initialAppearanceColors = await loadInitialAppearanceColors();
  final initialCustomAccentColors = await loadInitialCustomAccentColors();
  final initialCustomFontColors = await loadInitialCustomFontColors();
  final initialRemovedDefaultColorPresets =
      await loadInitialRemovedDefaultColorPresets();
  final initialGekigaBackgroundColor = await loadInitialGekigaBackgroundColor();
  final initialAppLocale = await loadInitialAppLocale();
  final initialSendKeyMode = await loadInitialSendKeyMode();
  final initialStickerSendMode = await loadInitialStickerSendMode();
  final initialDraftSyncEnabled = await loadInitialDraftSyncEnabled();
  final initialJoinVideoCameraOn = await loadInitialJoinVideoCameraOn();
  final initialIconSplitMirrored = await loadInitialIconSplitMirrored();
  final initialSlidePickEnabled = await loadInitialSlidePickEnabled();
  final initialTabSwitchUsesTransition =
      await loadInitialTabSwitchUsesTransition();
  final initialBackgroundParticlesEnabled =
      await loadInitialBackgroundParticlesEnabled();
  final initialTalkNameCache = await loadInitialTalkNameCache();
  final initialTalkIconCache = await loadInitialTalkIconCache();
  final initialTalkShapeCache = await loadInitialTalkShapeCache();
  // 覚えた一覧のアイコンを、一覧の通知を待つ間に、先に読み込む（2026-12-22）。待たない。
  warmUpTalkIcons(initialTalkIconCache);
  final initialPublicPlazaBrowseEnabled =
      await loadInitialPublicPlazaBrowseEnabled();
  final initialSelectionMotion = await loadInitialSelectionMotion();
  final initialAnimationPreference = await loadInitialAnimationPreference();
  final initialCustomAppearance = await loadInitialCustomAppearance();
  final initialBackgroundSchedule = await loadInitialBackgroundSchedule();
  final initialCustomBackgroundColors =
      await loadInitialCustomBackgroundColors();
  final initialAppTextSize = await loadInitialAppTextSize();
  final initialIconSplitLayout = await loadInitialIconSplitLayout();
  final initialCategoryListVertical = await loadInitialCategoryListVertical();
  final initialCategoryListHorizontal =
      await loadInitialCategoryListHorizontal();
  final initialCategoryListVerticalWide =
      await loadInitialCategoryListVerticalWide();
  final initialRoomListSwipeAction = await loadInitialRoomListSwipeAction();
  final initialNavChipLayout = await loadInitialNavChipLayout();
  final initialMessageTimeFormat = await loadInitialMessageTimeFormat();
  final initialCalendarWeekStart = await loadInitialCalendarWeekStart();
  final initialCalendarSystem = await loadInitialCalendarSystem();
  // 名前・アイコンの購読の失敗の記録。再起動で直る不具合の為、前回までの記録を引き継ぐ。
  await UserWatchLog.instance.load();
  final initialHolidaySettings = await loadInitialHolidaySettings();
  final initialChatLayoutStyle = await loadInitialChatLayoutStyle();
  final initialSlideTransitionStyle = await loadInitialSlideTransitionStyle();
  final initialTalksListLayoutStyle = await loadInitialTalksListLayoutStyle();
  final initialTalksListLayoutStyleWide =
      await loadInitialTalksListLayoutStyleWide();
  final initialLastOpenedRooms = await loadInitialLastOpenedRooms();
  final initialAppThemeMode = await loadInitialAppThemeMode();
  final initialDarkVariant = await loadInitialDarkVariant();
  final initialCallRingtoneEnabled = await loadInitialCallRingtoneEnabled();
  final initialCallMiniStyle = await loadInitialCallMiniStyle();
  final initialCallPipPolicy = await loadInitialCallPipPolicy();
  final initialAppUiStyle = await loadInitialAppUiStyle();
  final initialThemePack = await loadInitialThemePack();
  final initialDesignPins = await loadInitialDesignPins();
  final initialFontPins = await loadInitialFontPins();
  final initialConversationSortOrder = await loadInitialConversationSortOrder();
  final initialFontDesign = await loadInitialFontDesign();
  final initialRingtoneSound = await loadInitialRingtoneSound();
  final initialNotificationSound = await loadInitialNotificationSound();
  final initialRingtoneCustomSound = await loadInitialRingtoneCustomSound();
  final initialNotificationCustomSound =
      await loadInitialNotificationCustomSound();
  // 他端末で既にアップロード済みのカスタム通知音が同期されてきた場合に
  // 備え、起動のたびにローカルのダウンロード・チャンネル作成状態を確認する
  // （Androidのみ、`ensureCustomNotificationChannelReady`は既に準備済みなら
  // 早期returnするため軽量、2026-09-06 Phase B追加）。
  if (initialNotificationSound != null &&
      initialNotificationSound.startsWith('http')) {
    unawaited(ensureCustomNotificationChannelReady(initialNotificationSound));
  }
  startPerfProbe();
  // 標準の絵文字（Twemoji、CC-BY 4.0）のクレジットを、ライセンス一覧に出す（2026-12-01）。
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString(
      'assets/twemoji/LICENSE-GRAPHICS.txt',
    );
    yield LicenseEntryWithLineBreaks(
      ['Twemoji'],
      'Twemoji graphics © Twitter, Inc and other contributors '
      '(jdecked/twemoji), licensed under CC-BY 4.0.\n\n$text',
    );
  });
  runApp(
    ProviderScope(
      key: UniqueKey(),
      observers: [if (kDebugMode) _DiagFailObserver()],
      overrides: [
        initialAccentColorProvider.overrideWithValue(initialAccentColor),
        initialAccentColorsByStyleProvider.overrideWithValue(
          initialAccentColorsByStyle,
        ),
        initialAppearanceColorsProvider.overrideWithValue(
          initialAppearanceColors,
        ),
        initialCustomAccentColorsProvider.overrideWithValue(
          initialCustomAccentColors,
        ),
        initialCustomFontColorsProvider.overrideWithValue(
          initialCustomFontColors,
        ),
        initialRemovedDefaultColorPresetsProvider.overrideWithValue(
          initialRemovedDefaultColorPresets,
        ),
        initialGekigaBackgroundColorProvider.overrideWithValue(
          initialGekigaBackgroundColor,
        ),
        initialAppLocaleProvider.overrideWithValue(initialAppLocale),
        initialSendKeyModeProvider.overrideWithValue(initialSendKeyMode),
        initialStickerSendModeProvider.overrideWithValue(
          initialStickerSendMode,
        ),
        initialDraftSyncEnabledProvider.overrideWithValue(
          initialDraftSyncEnabled,
        ),
        initialJoinVideoCameraOnProvider.overrideWithValue(
          initialJoinVideoCameraOn,
        ),
        initialCustomBackgroundColorsProvider.overrideWithValue(
          initialCustomBackgroundColors,
        ),
        initialBackgroundScheduleProvider.overrideWithValue(
          initialBackgroundSchedule,
        ),
        initialCustomAppearanceProvider.overrideWithValue(
          initialCustomAppearance,
        ),
        initialAnimationPreferenceProvider.overrideWithValue(
          initialAnimationPreference,
        ),
        initialSelectionMotionProvider.overrideWithValue(
          initialSelectionMotion,
        ),
        initialSlidePickEnabledProvider.overrideWithValue(
          initialSlidePickEnabled,
        ),
        initialTabSwitchUsesTransitionProvider.overrideWithValue(
          initialTabSwitchUsesTransition,
        ),
        initialBackgroundParticlesEnabledProvider.overrideWithValue(
          initialBackgroundParticlesEnabled,
        ),
        initialTalkNameCacheProvider.overrideWithValue(initialTalkNameCache),
        initialTalkIconCacheProvider.overrideWithValue(initialTalkIconCache),
        initialTalkShapeCacheProvider.overrideWithValue(initialTalkShapeCache),
        initialPublicPlazaBrowseEnabledProvider.overrideWithValue(
          initialPublicPlazaBrowseEnabled,
        ),
        initialAppTextSizeProvider.overrideWithValue(initialAppTextSize),
        initialIconSplitLayoutProvider.overrideWithValue(
          initialIconSplitLayout,
        ),
        initialIconSplitMirroredProvider.overrideWithValue(
          initialIconSplitMirrored,
        ),
        initialCategoryListVerticalProvider.overrideWithValue(
          initialCategoryListVertical,
        ),
        initialCategoryListHorizontalProvider.overrideWithValue(
          initialCategoryListHorizontal,
        ),
        initialCategoryListVerticalWideProvider.overrideWithValue(
          initialCategoryListVerticalWide,
        ),
        initialRoomListSwipeActionProvider.overrideWithValue(
          initialRoomListSwipeAction,
        ),
        initialNavChipLayoutProvider.overrideWithValue(initialNavChipLayout),
        initialMessageTimeFormatProvider.overrideWithValue(
          initialMessageTimeFormat,
        ),
        initialCalendarWeekStartProvider.overrideWithValue(
          initialCalendarWeekStart,
        ),
        initialCalendarSystemProvider.overrideWithValue(initialCalendarSystem),
        initialHolidaySettingsProvider.overrideWithValue(
          initialHolidaySettings,
        ),
        initialSlideTransitionStyleProvider.overrideWithValue(
          initialSlideTransitionStyle,
        ),
        initialChatLayoutStyleProvider.overrideWithValue(
          initialChatLayoutStyle,
        ),
        initialTalksListLayoutStyleProvider.overrideWithValue(
          initialTalksListLayoutStyle,
        ),
        initialTalksListLayoutStyleWideProvider.overrideWithValue(
          initialTalksListLayoutStyleWide,
        ),
        initialLastOpenedRoomsProvider.overrideWithValue(
          initialLastOpenedRooms,
        ),
        initialAppThemeModeProvider.overrideWithValue(initialAppThemeMode),
        initialDarkVariantProvider.overrideWithValue(initialDarkVariant),
        initialCallRingtoneEnabledProvider.overrideWithValue(
          initialCallRingtoneEnabled,
        ),
        initialCallMiniStyleProvider.overrideWithValue(initialCallMiniStyle),
        initialCallPipPolicyProvider.overrideWithValue(initialCallPipPolicy),
        initialAppUiStyleProvider.overrideWithValue(initialAppUiStyle),
        initialThemePackProvider.overrideWithValue(initialThemePack),
        initialDesignPinsProvider.overrideWithValue(initialDesignPins),
        initialFontPinsProvider.overrideWithValue(initialFontPins),
        initialConversationSortOrderProvider.overrideWithValue(
          initialConversationSortOrder,
        ),
        initialFontDesignProvider.overrideWithValue(initialFontDesign),
        initialRingtoneSoundProvider.overrideWithValue(initialRingtoneSound),
        initialNotificationSoundProvider.overrideWithValue(
          initialNotificationSound,
        ),
        initialRingtoneCustomSoundProvider.overrideWithValue(
          initialRingtoneCustomSound,
        ),
        initialNotificationCustomSoundProvider.overrideWithValue(
          initialNotificationCustomSound,
        ),
      ],
      child: const DaiDaiApp(),
    ),
  );
  // 完全終了状態（cold start）から通知タップで起動された場合のディープ
  // リンク（2026-09-02追加）。`globalRouter`は`MaterialApp.router`が
  // `goRouterProvider`を読む最初のフレームで埋まる為、その後まで待つ。
  if (!firstLaunch) return;
  final launchPayload = await consumeLaunchNotificationPayload();
  if (launchPayload != null) {
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => navigateFromNotificationPayload(launchPayload),
    );
  }
}

/// 前回のビルドのUIスタイルと背景。背景色だけを変えた時に、テーマの補間を止める判定に使う
/// （[shouldSnapTheme]）。
AppUiStyle? _previousUiStyle;
Object? _previousBackground;

class DaiDaiApp extends ConsumerWidget {
  const DaiDaiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 成功の通知バナーの設定を、起動時に読み込んでおく。
    ref.watch(successBannerEnabledProvider);
    final accentColor = ref.watch(accentColorProvider);
    final textColorLight = ref.watch(effectiveTextColorLightProvider);
    final textColorDark = ref.watch(effectiveTextColorDarkProvider);
    // カスタムの外観の間は、標準の文字色（外観ごとの既定）は使わず、設定で自分が適用した
    // 色だけを使う（無ければテーマ既定のまま）。適用した色を捨てていた為、どの
    // スタイルでもフォントカラーが反映されなかった。
    final appliedTextColors = ref.watch(
      appearanceColorsProvider.select((s) => s),
    );
    final darkSlot = AppearanceSlot.of(
      ThemeMode.dark,
      ref.watch(darkVariantProvider),
    );
    final appliedTextLight =
        appliedTextColors[AppearanceSlot.light]?[AppearanceColorKind.text]
            ?.applied;
    final appliedTextDark =
        appliedTextColors[darkSlot]?[AppearanceColorKind.text]?.applied;
    final onAccentColorLight = ref.watch(effectiveOnAccentColorLightProvider);
    final onAccentColorDark = ref.watch(effectiveOnAccentColorDarkProvider);
    final gekigaBackgroundColor = ref.watch(gekigaBackgroundColorProvider);
    final appLocale = ref.watch(appLocaleProvider);
    final themeMode = ref.watch(appThemeModeProvider);
    final darkVariant = ref.watch(darkVariantProvider);
    final uiStyle = ref.watch(appUiStyleProvider);
    // 意匠（2026-11-26）。版画の間だけ、意匠の色・枠の数値・背景画像を流し込む。
    final activePack = uiStyle == AppUiStyle.block
        ? ref.watch(themePackProvider).pack
        : null;
    BlockTokens.current = activePack?.tokens ?? const BlockTokens();
    // 設定タブの「フォントデザイン」（2026-09-06追加、2026-09-07に劇画も
    // 対象化）。
    // 極みでない住人は、極み限定フォントを選んでいても表示は標準に戻す
    // （2026-10-17、選択の保存値は残る）。
    final signedInUserId = ref.watch(authStateProvider).value?.uid;
    final isKiwamiUser =
        signedInUserId != null && ref.watch(isKiwamiProvider(signedInUserId));
    final fontFamily = ref
        .watch(fontDesignProvider)
        .resolvedFor(appLocale, kiwami: isKiwamiUser)
        .fontFamily;
    // 劇画スタイルはライト/ダークどちらのthemeModeでも同じ見た目にする為、
    // theme/darkThemeの両方に同一のThemeDataを渡す（chat_screen.dartの
    // 既存方針をアプリ全体に拡張したもの）。switch式にしているのは、新しい
    // スタイルを追加した際に対応漏れをコンパイラが検知出来るようにする為。
    // 劇画は独自の固定モノクロ配色のため文字色設定の対象外（既存方針）。
    // カスタムの外観: 背景色のカラーコードから、面の色を導く。背景色の明るさで、ライトかダークかが
    // 決まり、ライト/ダークの選択はこの間は使わない。
    final custom = ref.watch(effectiveCustomAppearanceProvider);
    final palette = custom.enabled
        ? AppearancePalette.fromBackground(custom.color)
        : null;
    // チョークは、黒板（または決めた背景）の明るさで、ライト/ダークのどちらの区分の色を使うかが
    // 決まる。適用した色が無ければ、チョーク本来の色のまま。
    final chalkBackground = custom.enabled ? custom.color : ChalkColors.board;
    final chalkIsDark =
        ThemeData.estimateBrightnessForColor(chalkBackground) ==
        Brightness.dark;
    final chalkText = chalkIsDark ? appliedTextDark : appliedTextLight;
    // 斜陽は、黒の地が既定。背景を選んだ時は、その色の明るさで、白か黒の文字・線にする。
    final slantIsDark =
        !custom.enabled ||
        ThemeData.estimateBrightnessForColor(custom.color) == Brightness.dark;
    final shapeKind = styleShapeKindOf(uiStyle);
    final theme0 = switch (uiStyle) {
      AppUiStyle.flat => AppTheme.light(
        accentColor,
        textColor: custom.enabled ? appliedTextLight : textColorLight,
        onAccentColor: onAccentColorLight,
        fontFamily: fontFamily,
        palette: palette,
      ),
      // チョーク: ライト/ダークによらず、黒板の色に固定する（文字は白いチョーク色）。
      AppUiStyle.gekiga => GekigaTheme.build(
        gekigaBackgroundColor,
        fontFamily: fontFamily,
      ),
      AppUiStyle.glass => GlassTheme.light(
        accentColor,
        textColor: custom.enabled ? appliedTextLight : textColorLight,
        onAccentColor: onAccentColorLight,
        fontFamily: fontFamily,
        palette: palette,
      ),
      AppUiStyle.chalk => ChalkTheme.build(
        accentColor,
        fontFamily,
        background: custom.enabled ? custom.color : null,
        textColor: chalkText,
        onAccentColor: chalkIsDark ? onAccentColorDark : onAccentColorLight,
      ),
      AppUiStyle.kinari => KinariTheme.build(
        accentColor,
        fontFamily,
        background: custom.enabled ? custom.color : null,
        onAccentColor: onAccentColorLight,
      ),
      // 斜陽: ライト/ダークによらず、黒の地に固定する。
      AppUiStyle.slant => SlantTheme.build(
        accentColor,
        fontFamily,
        background: custom.enabled ? custom.color : null,
        onAccentColor: slantIsDark ? onAccentColorDark : onAccentColorLight,
      ),
      AppUiStyle.block => BlockTheme.light(
        activePack?.light.accent ?? accentColor,
        textColor: activePack != null
            ? activePack.light.text
            : (custom.enabled ? appliedTextLight : textColorLight),
        onAccentColor: activePack?.light.onAccent ?? onAccentColorLight,
        fontFamily: fontFamily,
        palette: activePack?.paletteFor(Brightness.light) ?? palette,
      ),
    };
    final theme = applyStyleShapes(theme0, shapeKind);
    final darkTheme0 = switch (uiStyle) {
      AppUiStyle.flat => AppTheme.dark(
        accentColor,
        textColor: custom.enabled ? appliedTextDark : textColorDark,
        onAccentColor: onAccentColorDark,
        fontFamily: fontFamily,
        palette: palette,
        variant: darkVariant,
      ),
      // チョーク: ライト/ダークによらず、黒板の色に固定する（文字は白いチョーク色）。
      AppUiStyle.gekiga => GekigaTheme.build(
        gekigaBackgroundColor,
        fontFamily: fontFamily,
      ),
      AppUiStyle.glass => GlassTheme.dark(
        accentColor,
        textColor: custom.enabled ? appliedTextDark : textColorDark,
        onAccentColor: onAccentColorDark,
        fontFamily: fontFamily,
        palette: palette,
        variant: darkVariant,
      ),
      AppUiStyle.chalk => ChalkTheme.build(
        accentColor,
        fontFamily,
        background: custom.enabled ? custom.color : null,
        textColor: chalkText,
        onAccentColor: chalkIsDark ? onAccentColorDark : onAccentColorLight,
      ),
      AppUiStyle.kinari => KinariTheme.build(
        accentColor,
        fontFamily,
        background: custom.enabled ? custom.color : null,
        onAccentColor: onAccentColorLight,
      ),
      // 斜陽: ライト/ダークによらず、黒の地に固定する。
      AppUiStyle.slant => SlantTheme.build(
        accentColor,
        fontFamily,
        background: custom.enabled ? custom.color : null,
        onAccentColor: slantIsDark ? onAccentColorDark : onAccentColorLight,
      ),
      AppUiStyle.block => BlockTheme.dark(
        activePack?.dark.accent ?? accentColor,
        textColor: activePack != null
            ? activePack.dark.text
            : (custom.enabled ? appliedTextDark : textColorDark),
        onAccentColor: activePack?.dark.onAccent ?? onAccentColorDark,
        fontFamily: fontFamily,
        palette: activePack?.paletteFor(Brightness.dark) ?? palette,
        variant: darkVariant,
      ),
    };
    final darkTheme = applyStyleShapes(darkTheme0, shapeKind);
    // 背景画像を持つ意匠は、画面の塗りを透明にして、後ろの画像を見せる。
    final packImage = activePack?.backgroundImage;
    // 画面の下に、背景の層（意匠の画像・チョークの粉）を敷く時は、画面の塗りを透明にする。
    // 背景の粒子（設定>使い心地）を出す時も、画面の塗りを透明にして、粒子を見せる（2026-12-02）。
    final particles = ref.watch(backgroundParticlesEnabledProvider);
    final hasBackdropLayer =
        packImage != null || uiStyle == AppUiStyle.chalk || particles;
    // 粒子だけの時は、本来の画面の塗りを持たせる（`BackdropBase`）。意匠・チョークは従来どおり。
    ThemeData transparentScaffold(ThemeData t) {
      if (!hasBackdropLayer) return t;
      final keepBase =
          particles && packImage == null && uiStyle != AppUiStyle.chalk;
      // 完全な透明（黒の透明）ではなく、本来の色のまま透明度だけ0にする。テーマの切り替えは
      // 色を補間するので、黒の透明だと、粒子を切り替える間に背景が暗く変わる（2026-12-03）。
      return t.copyWith(
        scaffoldBackgroundColor: t.scaffoldBackgroundColor.withValues(alpha: 0),
        extensions: [
          ...t.extensions.values,
          if (keepBase) BackdropBase(t.scaffoldBackgroundColor),
        ],
      );
    }

    // 背景色だけを変える時は、全てのスタイルで、色の補間（既定の200ms）を使わず、1回で切り替える
    // （2026-12-12、ユーザー指示。補間すると、中間の色を経て変わり、ブラウザ版では2段階に見える）。
    // 最初は劇画だけだったが、ブラウザ版で、他のスタイルでも起きると再報告された。判定は
    // [shouldSnapTheme]。スタイルの切り替えは、下地が透けて白く光るのを補間が隠す為（2026-12-03）、
    // 補間を残す。妥協点: 背景色と同時に変わる、ライト/ダークの切り替えも、この時は即時になる。
    final background = uiStyle == AppUiStyle.gekiga
        ? gekigaBackgroundColor.toARGB32()
        : (custom.enabled, custom.color.toARGB32());
    final instantTheme = shouldSnapTheme(
      previousStyle: _previousUiStyle,
      style: uiStyle,
      previousBackground: _previousBackground,
      background: background,
    );
    _previousUiStyle = uiStyle;
    _previousBackground = background;
    return MaterialApp.router(
      title: 'DaiDai',
      themeAnimationDuration: instantTheme
          ? Duration.zero
          : kThemeAnimationDuration,
      debugShowCheckedModeBanner: false,
      scrollBehavior: const NoVerticalOverscrollBehavior(),
      theme: _withoutHover(transparentScaffold(theme)),
      darkTheme: _withoutHover(transparentScaffold(darkTheme)),
      themeMode:
          activePack?.forcedThemeMode ??
          (custom.enabled
              ? (ThemeData.estimateBrightnessForColor(custom.color) ==
                        Brightness.dark
                    ? ThemeMode.dark
                    : ThemeMode.light)
              : themeMode),
      locale: appLocale.locale,
      supportedLocales: AppLocale.values.map((l) => l.locale),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        // 共有ノート機能（appflowy_editor、2026-09-06追加）が要求する
        // ローカライズデリゲート。
        AppFlowyEditorLocalizations.delegate,
      ],
      // デスクトップのマウスの戻る・進むボタン対応（2026-10-06、Webでは
      // ブラウザが履歴を操作するため何もしない）。
      // 通話ミニ表示（`PinnedCallOverlay`）を全ルートの上に重ねる（2026-10-12、
      // 以前は`HomeScreen`内にあり、寄合を開く`/chat/*`ルートの下に隠れて
      // いた）。`PipHost`はAndroidのPiP（アプリを離れた時の小窓）用。
      // フォントサイズ（設定>使い心地）を、OS側のフォントサイズ設定に掛けて全画面へ
      // 適用する（2026-11-05）。小でも常に包み、木の形を変えない（再マウント防止）。
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        // 上部のOSの表示（電池・時刻・通知）の色を、背景の明るさで常に指定する
        // （2026-12-01）。メッセージ画面の透明なAppBarが白い文字を送り、閉じても
        // 残っていた。
        value: systemOverlayStyleOf(context),
        // 劇画・版画・チョーク・紙肌は、箱の形を多角形にする（2026-12-12）。常に1つ置き、
        // スタイルを替えても木の形を変えない。
        child: StyleShapeScope(
          kind: shapeKind,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(
                MediaQuery.textScalerOf(context).scale(1) *
                    ref.watch(animatedTextScaleProvider),
              ),
            ),
            // 粒子の色を、標準のプリセット・登録色・今のアクセントカラーから決めて、全画面へ渡す
            // （2026-12-10）。
            child: ParticleColors(
              palette: ref.watch(particlePaletteProvider),
              link: ref.watch(accentColorProvider),
              child: AlwaysAnimations(
                child: PipHost(
                  child: Stack(
                    children: [
                      // 意匠の背景画像の層。意匠の有無で子の数が変わると、Stackは子を位置で
                      // 対応付ける為、下の本体の木（設定画面の「今のカテゴリ」等の状態）が作り直されて
                      // 設定>アカウントへ戻ってしまう。常に同じ位置に1つの層を置き、中身だけ替える。
                      Positioned.fill(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (packImage != null)
                              Stack(
                                fit: StackFit.expand,
                                children: [
                                  ColoredBox(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.surface,
                                  ),
                                  IgnorePointer(
                                    child: Image(
                                      image: packImage,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) =>
                                          const SizedBox.shrink(),
                                    ),
                                  ),
                                ],
                              )
                            else if (uiStyle == AppUiStyle.chalk)
                              // チョーク: 黒板に残った粉は、画面の中身の下に敷く。上に重ねると、白いアイコンや
                              // 文字が粉で灰色になる（2026-11-27）。画面の塗りは透明にしてある。
                              Stack(
                                fit: StackFit.expand,
                                children: [
                                  ColoredBox(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.surface,
                                  ),
                                  ChalkBoardDust(
                                    color: ChalkTheme.inkFor(
                                      custom.enabled
                                          ? custom.color
                                          : ChalkColors.board,
                                    ),
                                  ),
                                ],
                              )
                            else
                              // 画面の塗りを透明にした分の、本来の背景色（テーマの画面の塗り）を敷く。
                              // 粒子を切った後も敷いたままにする。切った瞬間に下地が消えると、画面の塗りが
                              // 不透明へ戻るまでの間（テーマの切り替えの補間）、背景の色が変わって見える。
                              ColoredBox(
                                color: Theme.of(context).backdropFloorColor,
                              ),
                            if (particles) const BackgroundParticles(),
                          ],
                        ),
                      ),
                      // 背景の層より上は、Androidの3ボタンナビゲーションの下に入り込ませない
                      // （2026-12-07）。背景は端まで描く。
                      Positioned.fill(
                        child: AndroidNavBarInset(
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: MouseBackForwardListener(
                                  child: CallOverlayFocusGuard(
                                    // 画面の左右に、アプリ共通の余白を空ける（2026-12-10）。
                                    child: ScreenEdgeInset(
                                      child: child ?? const SizedBox.shrink(),
                                    ),
                                  ),
                                ),
                              ),
                              const PinnedCallOverlay(),
                              // PC・Webの通話画面は、今の画面の上に重ねる（2026-10-23）。
                              const CallOverlay(),
                              // 一対の着信（PC・Web）はバナーで知らせる（2026-10-23）。
                              const IncomingCallBannerOverlay(),
                              // 着信の全画面インテントで開かれた時、セッションの開始を待たずに全画面で出す
                              // （2026-11-18）。
                              const RingLaunchOverlay(),
                              // 別アカウントへの切り替え中のスケルトン（2026-11-25）。
                              const AccountSwitchOverlay(),
                              // ロック画面の上の通話・着信の安全（終了後の認証・通話中の操作制限、2026-11-18）。
                              const LockScreenCallGuard(),
                              // 通話が終わったら、その語らいの寄合へ飛ぶ（2026-11-26）。
                              const CallEndJump(),
                              // 広場の通話開始バナーは全ルート・ボタン・ミニ表示より最前面に出す。
                              const GroupCallBannerOverlay(),
                              // 通話の切り替えの確認は、通話画面とバナーより前に出す（2026-12-07）。
                              const CallSwitchPromptOverlay(),
                              // 操作を促すガイドの案内の層（2026-10-17追加）。実行中だけ全ルートの
                              // 前面に出る。
                              const TutorialOverlay(),
                              const BackDebugOverlay(),
                              const PerfProbeOverlay(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      routerConfig: ref.watch(goRouterProvider),
    );
  }
}

/// 【一時的な診断・原因が分かったら削除する】失敗したプロバイダーの名前を
/// 「[DIAG-FAIL]」で始まるログに出す（Firestoreの購読が権限エラーで失敗している
/// プロバイダーを特定するため、2026-11-12）。同じプロバイダーは5回まで。
base class _DiagFailObserver extends ProviderObserver {
  final _counts = <String, int>{};

  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) {
    final name =
        '${context.provider.name ?? context.provider.runtimeType}'
        '(${context.provider.argument ?? ''})';
    final count = _counts[name] = (_counts[name] ?? 0) + 1;
    if (count > 5) return;
    final message = error.toString().split('\n').first;
    // 最初の1回だけ、呼び出しの順序（スタック）の先頭30行も出す。
    final stack = count == 1
        ? '\n${stackTrace.toString().split('\n').take(30).join('\n')}'
        : '';
    debugPrint('[DIAG-FAIL] $name #$count: $message$stack');
  }
}

/// ホバー（マウスを乗せた）時の半透明の効果を、全てのスタイルで消す（2026-11-27、ユーザー指示）。
/// 押した時・フォーカス時の効果は変えない。
ThemeData _withoutHover(ThemeData base) {
  final overlay = WidgetStateProperty.resolveWith<Color?>(
    (states) =>
        states.contains(WidgetState.hovered) ? Colors.transparent : null,
  );
  ButtonStyle merge(ButtonStyle? style) =>
      (style ?? const ButtonStyle()).copyWith(
        overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.hovered)) return Colors.transparent;
          return style?.overlayColor?.resolve(states);
        }),
      );
  return base.copyWith(
    hoverColor: Colors.transparent,
    textButtonTheme: TextButtonThemeData(
      style: merge(base.textButtonTheme.style),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: merge(base.outlinedButtonTheme.style),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: merge(base.elevatedButtonTheme.style),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: merge(base.filledButtonTheme.style),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: merge(base.iconButtonTheme.style),
    ),
    checkboxTheme: base.checkboxTheme.copyWith(overlayColor: overlay),
    radioTheme: base.radioTheme.copyWith(overlayColor: overlay),
    switchTheme: base.switchTheme.copyWith(overlayColor: overlay),
  );
}
