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
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:daidai/providers/block_providers.dart';
import 'package:daidai/providers/conversation_prefs_providers.dart';
import 'package:daidai/providers/direct_message_providers.dart';
import 'package:daidai/providers/friend_providers.dart';
import 'package:daidai/providers/group_join_request_providers.dart';
import 'package:daidai/providers/user_providers.dart';
import 'package:daidai/features/home/home_screen.dart';
import 'support/settings_harness.dart';
import 'package:daidai/providers/talk_shape_cache_provider.dart';
import 'package:daidai/widgets/home_skeleton.dart';
import 'package:daidai/widgets/skeleton_shape.dart';
import 'package:daidai/features/chat/talks_list_skeleton.dart';
import 'package:daidai/repositories/direct_message_repository.dart';
import 'package:daidai/models/direct_message.dart';
import 'dart:async';
import 'package:daidai/features/guide/tutorial/practice_repositories.dart';

/// ログイン中の骨組みは、本物のホームと同じ位置に、同じ大きさの形を出す（2026-12-23、
/// ユーザー指摘）。同じ件数の本物の`HomeScreen`と、`HomeSkeleton`の下地の矩形を比べる。
const _lengths = [3, 8, 5];

List<Override> _overrides(
  AppUiStyle style,
  TalksListLayoutStyle layout, {
  DirectMessageRepository? dmRepository,
  bool overrideWatchedUser = true,
  List<int> shape = _lengths,
}) => [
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
  initialStickerSendModeProvider.overrideWithValue(StickerSendMode.line),
  initialDraftSyncEnabledProvider.overrideWithValue(true),
  initialMessageTimeFormatProvider.overrideWithValue(MessageTimeFormat.h24),
  initialSlideTransitionStyleProvider.overrideWithValue(
    SlideTransitionStyle.slideBlur,
  ),
  initialChatLayoutStyleProvider.overrideWithValue(ChatLayoutStyle.sideBySide),
  initialTalksListLayoutStyleProvider.overrideWithValue(layout),
  initialTalksListLayoutStyleWideProvider.overrideWithValue(layout),
  initialAppThemeModeProvider.overrideWithValue(ThemeMode.system),
  initialCalendarWeekStartProvider.overrideWithValue(CalendarWeekStart.sunday),
  initialCalendarSystemProvider.overrideWithValue(CalendarSystem.gregorian),
  initialHolidaySettingsProvider.overrideWithValue(const HolidaySettings()),
  initialAppUiStyleProvider.overrideWithValue(style),
  initialFontDesignProvider.overrideWithValue(FontDesign.hannariMincho),
  initialRingtoneSoundProvider.overrideWithValue(null),
  // 通知ページ（音設定）が参照する、端末に保存されたカスタム音源・通知音。
  initialRingtoneCustomSoundProvider.overrideWithValue(null),
  initialNotificationSoundProvider.overrideWithValue(null),
  initialNotificationCustomSoundProvider.overrideWithValue(null),
  residenceRepositoryProvider.overrideWithValue(FakeResidenceRepository()),

  // 語らいのページのブロック一覧が読む。
  passcodeRepositoryProvider.overrideWithValue(FakePasscodeRepository()),
  userRepositoryProvider.overrideWithValue(
    PracticeUserRepository(friendNameLengths: _lengths),
  ),
  initialTalkShapeCacheProvider.overrideWithValue(shape),
  directMessageRepositoryProvider.overrideWithValue(
    dmRepository ??
        PracticeDirectMessageRepository(
          greeting: 'こんにちは',
          skeletonCount: _lengths.length,
        ),
  ),
  groupRepositoryProvider.overrideWithValue(PracticeGroupRepository()),
  scheduledMessageRepositoryProvider.overrideWithValue(
    PracticeScheduledMessageRepository(),
  ),
  friendRepositoryProvider.overrideWithValue(PracticeFriendRepository()),
  blockRepositoryProvider.overrideWithValue(PracticeBlockRepository()),
  reportRepositoryProvider.overrideWithValue(PracticeReportRepository()),
  contactAliasRepositoryProvider.overrideWithValue(
    PracticeContactAliasRepository(),
  ),
  stickerRepositoryProvider.overrideWithValue(PracticeStickerRepository()),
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
  noticeRepositoryProvider.overrideWithValue(PracticeNoticeRepository()),
  noteRepositoryProvider.overrideWithValue(
    PracticeNoteRepository(title: 'ノート'),
  ),
  callRepositoryProvider.overrideWithValue(PracticeCallRepository()),
  groupCallRepositoryProvider.overrideWithValue(PracticeGroupCallRepository()),
  conversationPrefsRepositoryProvider.overrideWithValue(
    PracticeConversationPrefsRepository(),
  ),
  draftFileRepositoryProvider.overrideWithValue(PracticeDraftFileRepository()),
  // リポジトリを読む「アプリ全体の」プロバイダーは、入れ子の差し替えが届かず
  // 本物のリポジトリを読んでしまうため、練習用の画面の中で作り直す。
  // 練習用の住人（自分・相手）だけ、練習用のリポジトリから読む。それ以外のuid（本物の
  // 自分など）は、外側の本物のリポジトリから読む。全てを練習用へ差し替えると、本物のuidの
  // 極みの判定が、練習用の住人（極みでない）を読み、アプリ全体の書体が標準へ戻り、質問も
  // 「極みでない」と判定する（2026-12-11、不具合報告）。
  if (overrideWatchedUser)
    watchedUserProvider.overrideWith(
      (ref, id) => (id == practiceSelfId || id.startsWith(practiceFriendId))
          ? ref.watch(userRepositoryProvider).watchUser(id)
          : PracticeUserRepository().watchUser(id),
    ),
  watchedDmProvider.overrideWith(
    (ref, id) =>
        ref.watch(directMessageRepositoryProvider).watchDirectMessage(id),
  ),
  conversationPrefsProvider.overrideWith(
    (ref, id) => ref.watch(conversationPrefsRepositoryProvider).watchAll(id),
  ),
  blockedUserIdsProvider.overrideWith(
    (ref, id) => ref.watch(blockRepositoryProvider).watchBlockedUserIds(id),
  ),
  myGroupJoinRequestsProvider.overrideWith(
    (ref, id) => ref.watch(groupRepositoryProvider).watchMyJoinRequests(id),
  ),
  incomingFriendRequestsProvider.overrideWith(
    (ref, id) => ref.watch(friendRepositoryProvider).watchIncomingRequests(id),
  ),
  outgoingFriendRequestsProvider.overrideWith(
    (ref, id) => ref.watch(friendRepositoryProvider).watchOutgoingRequests(id),
  ),
];

/// 目印を付けた形と、文字の位置。画面の中に有る物だけを、並べ替えて返す。
List<String> _rects(WidgetTester tester, Size size, [Element? root]) {
  final found = <String>[];
  void visit(Element e) {
    final object = e.renderObject;
    final widget = e.widget;
    if (widget is Offstage && widget.offstage) return;
    if (widget is Visibility && !widget.visible) return;
    if (widget is SkeletonShape || widget is RichText) {
      final box = object! as RenderBox;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      if (rect.overlaps(Offset.zero & size) && !rect.isEmpty) {
        found.add('${widget is SkeletonShape ? 'shape' : 'text'} $rect');
      }
    }
    e.debugVisitOnstageChildren(visit);
  }

  visit(root ?? tester.binding.rootElement!);
  return found..sort();
}

/// 一対の一覧が、合図するまで届かないリポジトリ。
class _LateDirectMessageRepository extends PracticeDirectMessageRepository {
  _LateDirectMessageRepository(this.release) : super(greeting: 'こんにちは');

  final Completer<void> release;

  @override
  Stream<List<DirectMessage>> watchDirectMessages(String userId) async* {
    await release.future;
    yield* PracticeDirectMessageRepository(
      greeting: 'こんにちは',
      skeletonCount: _lengths.length,
    ).watchDirectMessages(userId);
  }
}

/// 練習用の相手は呼び名が無いので、行には「@」と7文字のRhing Seedが出る。覚えた文字数を
/// これに揃える（テストの書体は、どの字も同じ幅）。
const _shownLengths = [8, 8, 8];

void _listOnlyTests() {
  for (final layout in TalksListLayoutStyle.values) {
    for (final style in AppUiStyle.values) {
      for (final size in const [Size(400, 800), Size(1200, 800)]) {
        testWidgets('一覧だけ遅れる時の骨組み ${layout.name} ${style.name} '
            '幅${size.width.toInt()}', (tester) async {
          SharedPreferences.setMockInitialValues({});
          debugDefaultTargetPlatformOverride = TargetPlatform.linux;
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final onError = FlutterError.onError;
          // WebViewの実装が無い等、位置と関係の無い例外は読み飛ばす。行の例外だけを後で調べる。
          final errors = <String>[];
          FlutterError.onError = (d) => errors.add('${d.exception}');
          final release = Completer<void>();
          await tester.pumpWidget(
            ProviderScope(
              overrides: _overrides(
                style,
                layout,
                dmRepository: _LateDirectMessageRepository(release),
                // 根で差し替えると、行が呼び名でなくRhing Seedを出す。
                overrideWatchedUser: false,
                shape: _shownLengths,
              ),
              child: MaterialApp(
                theme: themeForStyle(style, const Color(0xFFF08300)),
                home: const HomeScreen(currentUser: practiceUser),
              ),
            ),
          );
          for (var i = 0; i < 4; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          final skeleton = find.byType(TalksListSkeleton);
          final spinners = find.byType(CircularProgressIndicator).evaluate();
          final loading = skeleton.evaluate().isEmpty
              ? <String>[]
              : _rects(tester, size, skeleton.evaluate().first);
          final container = ProviderScope.containerOf(
            tester.element(find.byType(HomeScreen)),
          );
          final whileLoading = container.read(talkShapeCacheProvider).read();
          release.complete();
          for (var i = 0; i < 6; i++) {
            await tester.pump(const Duration(milliseconds: 400));
          }
          final real = _rects(tester, size);
          final left = skeleton.evaluate().length;
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(minutes: 1));
          debugDefaultTargetPlatformOverride = null;

          FlutterError.onError = onError;
          // 骨組みの後の本物の行が、例外にならない。
          expect(errors.where((e) => e.contains('subscription')), isEmpty);
          expect(spinners, isEmpty);
          expect(whileLoading, _shownLengths, reason: '読み込み中は覚えを書き換えない');
          expect(
            loading.where((r) => r.startsWith('shape')).length,
            greaterThanOrEqualTo(_lengths.length),
          );
          debugPrint("REAL ${real.join(" | ")}");
          // 代わりの行の形と文字は、全て、届いた後の画面の同じ位置に有る。
          expect(loading.where((r) => !real.contains(r)).toList(), isEmpty);
          expect(left, 0);
        });
      }
    }
  }
}

void main() {
  _listOnlyTests();
  final cases = <(String, Size, FakeViewPadding)>[
    ('縦400', const Size(400, 800), const FakeViewPadding()),
    (
      '縦400・安全な領域',
      const Size(400, 800),
      const FakeViewPadding(top: 40, bottom: 30),
    ),
    ('縦599', const Size(599, 900), const FakeViewPadding()),
    ('縦600', const Size(600, 900), const FakeViewPadding()),
    ('横1200', const Size(1200, 800), const FakeViewPadding()),
  ];
  for (final platform in [TargetPlatform.linux, TargetPlatform.android]) {
    for (final layout in TalksListLayoutStyle.values) {
      for (final style in AppUiStyle.values) {
        for (final (name, size, padding) in cases) {
          testWidgets('$name ${layout.name} ${style.name} ${platform.name}', (
            tester,
          ) async {
            SharedPreferences.setMockInitialValues({});
            debugDefaultTargetPlatformOverride = platform;
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            tester.view.padding = padding;
            tester.view.viewPadding = padding;
            addTearDown(tester.view.reset);
            final onError = FlutterError.onError;
            // 位置の比較と関係の無い例外（テストに実装の無いWebView等）は読み飛ばす。
            FlutterError.onError = (_) {};

            Future<List<String>> measure(Widget home) async {
              await tester.pumpWidget(
                ProviderScope(
                  key: UniqueKey(),
                  overrides: _overrides(style, layout),
                  child: MaterialApp(
                    theme: themeForStyle(style, const Color(0xFFF08300)),
                    home: home,
                  ),
                ),
              );
              for (var i = 0; i < 6; i++) {
                await tester.pump(const Duration(milliseconds: 400));
              }
              final rects = _rects(tester, size);
              await tester.pumpWidget(const SizedBox());
              await tester.pump(const Duration(minutes: 1));
              return rects;
            }

            final real = await measure(
              const HomeScreen(currentUser: practiceUser),
            );
            final skeleton = await measure(const HomeSkeleton());
            debugDefaultTargetPlatformOverride = null;
            FlutterError.onError = onError;
            final shapes = real.where((r) => r.startsWith('shape')).toList();
            expect(shapes, isNotEmpty);
            // 文字（名前・最新の行・時刻など）の位置も同じ。
            expect(skeleton, real);
            // 件数の分の行のアイコンが有る。
            expect(shapes.length, greaterThan(_lengths.length));
          });
        }
      }
    }
  }

  testWidgets('語らい一覧は、一対の行の件数を覚える', (tester) async {
    SharedPreferences.setMockInitialValues({});
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final onError = FlutterError.onError;
    FlutterError.onError = (_) {};
    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(
          AppUiStyle.flat,
          TalksListLayoutStyle.standard,
        ).where((o) => !o.toString().contains('List<int>')).toList(),
        child: const MaterialApp(home: HomeScreen(currentUser: practiceUser)),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );
    final remembered = container.read(talkShapeCacheProvider).read();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
    debugDefaultTargetPlatformOverride = null;
    FlutterError.onError = onError;
    expect(remembered, hasLength(_lengths.length));
  });
}
