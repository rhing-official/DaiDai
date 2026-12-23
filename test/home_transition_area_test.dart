import 'package:daidai/models/conversation_sort_order.dart';
import 'package:daidai/providers/custom_font_colors_provider.dart';
import 'package:daidai/providers/conversation_sort_order_provider.dart';
import 'package:daidai/providers/last_opened_room_provider.dart';
import 'package:daidai/models/calendar_system.dart';
import 'package:daidai/models/calendar_week_start.dart';
import 'package:daidai/providers/calendar_system_provider.dart';
import 'package:daidai/providers/calendar_week_start_provider.dart';
import 'package:daidai/providers/holiday_settings_provider.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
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
import 'package:daidai/providers/theme_mode_provider.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daidai/widgets/nav_chip.dart';
import 'package:daidai/features/chat/talks_tab.dart';
import 'package:daidai/providers/block_providers.dart';
import 'package:daidai/providers/conversation_prefs_providers.dart';
import 'package:daidai/providers/direct_message_providers.dart';
import 'package:daidai/providers/friend_providers.dart';
import 'package:daidai/providers/group_join_request_providers.dart';
import 'package:daidai/providers/user_providers.dart';
import 'package:daidai/features/home/home_screen.dart';
import 'support/settings_harness.dart';
import 'package:daidai/features/guide/tutorial/practice_repositories.dart';

/// 縦画面のタブ切り替えの画面遷移は、画面の上端（時刻・通知の列の背面）から下端まで描く
/// （2026-12-23、ユーザー指示）。内容とチップの位置は、安全な領域の内側のまま。
void main() {
  testWidgets('タブの層は画面の上端から下端まで。内容とチップの位置は安全な領域の内側', (tester) async {
    SharedPreferences.setMockInitialValues({});
    // 横丁タブのWebViewは、テストに実装が無い。デスクトップとして描く。
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 40, bottom: 30);
    tester.view.viewPadding = const FakeViewPadding(top: 40, bottom: 30);
    addTearDown(tester.view.reset);
    // 横丁タブ（非表示のまま作られる）のWebViewは、テストに実装が無い。その例外だけを読み飛ばす。
    final onError = FlutterError.onError;
    FlutterError.onError = (details) {
      final text = details.exceptionAsString();
      // 2つ目は、ホームの`dispose`が`ref`を読む、この変更の前からの例外。位置の確認とは別。
      if (text.contains('WebViewPlatform') ||
          text.contains('widget is about to or has been unmounted')) {
        return;
      }
      onError?.call(details);
    };
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialConversationSortOrderProvider.overrideWithValue(
            ConversationSortOrder.recent,
          ),
          initialCustomFontColorsProvider.overrideWithValue(const []),
          initialLastOpenedRoomsProvider.overrideWithValue(const {}),
          initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
          initialAccentColorProvider.overrideWithValue(const Color(0xFFF08300)),
          initialCustomAccentColorsProvider.overrideWithValue(const []),
          initialRemovedDefaultColorPresetsProvider.overrideWithValue(const {}),
          initialGekigaBackgroundColorProvider.overrideWithValue(
            const Color(0xFFC1272D),
          ),
          initialSendKeyModeProvider.overrideWithValue(SendKeyMode.enterToSend),
          initialStickerSendModeProvider.overrideWithValue(
            StickerSendMode.line,
          ),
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
            FakeResidenceRepository(),
          ),

          // 語らいのページのブロック一覧が読む。
          passcodeRepositoryProvider.overrideWithValue(
            FakePasscodeRepository(),
          ),
          userRepositoryProvider.overrideWithValue(PracticeUserRepository()),
          directMessageRepositoryProvider.overrideWithValue(
            PracticeDirectMessageRepository(greeting: 'こんにちは'),
          ),
          groupRepositoryProvider.overrideWithValue(PracticeGroupRepository()),
          scheduledMessageRepositoryProvider.overrideWithValue(
            PracticeScheduledMessageRepository(),
          ),
          friendRepositoryProvider.overrideWithValue(
            PracticeFriendRepository(),
          ),
          blockRepositoryProvider.overrideWithValue(PracticeBlockRepository()),
          reportRepositoryProvider.overrideWithValue(
            PracticeReportRepository(),
          ),
          contactAliasRepositoryProvider.overrideWithValue(
            PracticeContactAliasRepository(),
          ),
          stickerRepositoryProvider.overrideWithValue(
            PracticeStickerRepository(),
          ),
          albumRepositoryProvider.overrideWithValue(PracticeAlbumRepository()),
          calendarEventRepositoryProvider.overrideWithValue(
            PracticeCalendarEventRepository(),
          ),
          calendarCategoryRepositoryProvider.overrideWithValue(
            PracticeCalendarCategoryRepository(),
          ),
          scheduleCoordinationRepositoryProvider.overrideWithValue(
            PracticeScheduleCoordinationRepository(),
          ),
          pollRepositoryProvider.overrideWithValue(PracticePollRepository()),
          boardRepositoryProvider.overrideWithValue(PracticeBoardRepository()),
          noticeRepositoryProvider.overrideWithValue(
            PracticeNoticeRepository(),
          ),
          noteRepositoryProvider.overrideWithValue(
            PracticeNoteRepository(title: 'ノート'),
          ),
          callRepositoryProvider.overrideWithValue(PracticeCallRepository()),
          groupCallRepositoryProvider.overrideWithValue(
            PracticeGroupCallRepository(),
          ),
          conversationPrefsRepositoryProvider.overrideWithValue(
            PracticeConversationPrefsRepository(),
          ),
          draftFileRepositoryProvider.overrideWithValue(
            PracticeDraftFileRepository(),
          ),
          // リポジトリを読む「アプリ全体の」プロバイダーは、入れ子の差し替えが届かず
          // 本物のリポジトリを読んでしまうため、練習用の画面の中で作り直す。
          // 練習用の住人（自分・相手）だけ、練習用のリポジトリから読む。それ以外のuid（本物の
          // 自分など）は、外側の本物のリポジトリから読む。全てを練習用へ差し替えると、本物のuidの
          // 極みの判定が、練習用の住人（極みでない）を読み、アプリ全体の書体が標準へ戻り、質問も
          // 「極みでない」と判定する（2026-12-11、不具合報告）。
          watchedUserProvider.overrideWith(
            (ref, id) => (id == practiceSelfId || id == practiceFriendId)
                ? ref.watch(userRepositoryProvider).watchUser(id)
                : PracticeUserRepository().watchUser(id),
          ),
          watchedDmProvider.overrideWith(
            (ref, id) => ref
                .watch(directMessageRepositoryProvider)
                .watchDirectMessage(id),
          ),
          conversationPrefsProvider.overrideWith(
            (ref, id) =>
                ref.watch(conversationPrefsRepositoryProvider).watchAll(id),
          ),
          blockedUserIdsProvider.overrideWith(
            (ref, id) =>
                ref.watch(blockRepositoryProvider).watchBlockedUserIds(id),
          ),
          myGroupJoinRequestsProvider.overrideWith(
            (ref, id) =>
                ref.watch(groupRepositoryProvider).watchMyJoinRequests(id),
          ),
          incomingFriendRequestsProvider.overrideWith(
            (ref, id) =>
                ref.watch(friendRepositoryProvider).watchIncomingRequests(id),
          ),
          outgoingFriendRequestsProvider.overrideWith(
            (ref, id) =>
                ref.watch(friendRepositoryProvider).watchOutgoingRequests(id),
          ),
        ],
        child: const MaterialApp(home: HomeScreen(currentUser: practiceUser)),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    final layer = tester.getRect(find.byKey(const ValueKey('home-tab-0')));
    final content = tester.getRect(find.byType(TalksTab));
    final chip = tester.getRect(find.byType(NavChip).first);
    debugDefaultTargetPlatformOverride = null;
    expect(layer, const Rect.fromLTRB(0, 0, 400, 800));
    // 内容とチップは、直す前に測った位置のまま。
    expect(content, const Rect.fromLTRB(0, 40, 400, 770));
    expect(chip, const Rect.fromLTRB(184, 698, 240, 754));
    // 後片付けを、読み飛ばしが効いている間に済ませ、残った時計を進め切る。
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
    FlutterError.onError = onError;
  });
}
