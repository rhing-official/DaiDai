import 'package:daidai/features/chat/talks_tab.dart';
import 'package:daidai/features/guide/tutorial/practice_home.dart';
import 'package:daidai/features/guide/tutorial/tutorial_stage_screen.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/chat_layout_style.dart';
import 'package:daidai/models/conversation_sort_order.dart';
import 'package:daidai/models/message_time_format.dart';
import 'package:daidai/models/send_key_mode.dart';
import 'package:daidai/models/talks_list_layout_style.dart';
import 'package:daidai/widgets/focal_circle_avatar.dart';
import 'package:daidai/widgets/liquid_tile_group.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/custom_accent_colors_provider.dart';
import 'package:daidai/providers/removed_default_color_presets_provider.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/chat_layout_style_provider.dart';
import 'package:daidai/providers/conversation_sort_order_provider.dart';
import 'package:daidai/providers/draft_sync_enabled_provider.dart';
import 'package:daidai/providers/icon_split_mirrored_provider.dart';
import 'package:daidai/providers/last_opened_room_provider.dart';
import 'package:daidai/providers/message_time_format_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/providers/send_key_mode_provider.dart';
import 'package:daidai/providers/talks_list_layout_style_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/settings_harness.dart';

/// 回帰テスト（2026-12-25）: 語らい一覧の時刻の色は、直近のメッセージの色と同じにする。
const _accent = Color(0xFFD80000);

Widget _app(
  AppUiStyle style,
  SelectionMotion motion,
  GlobalKey key,
  Widget home,
) => ProviderScope(
  overrides: [
    initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
    initialAppUiStyleProvider.overrideWithValue(style),
    initialAccentColorProvider.overrideWithValue(_accent),
    initialCustomAccentColorsProvider.overrideWithValue(const []),
    initialRemovedDefaultColorPresetsProvider.overrideWithValue(const {}),
    initialGekigaBackgroundColorProvider.overrideWithValue(
      const Color(0xFFC1272D),
    ),
    initialSelectionMotionProvider.overrideWithValue(motion),
    initialSendKeyModeProvider.overrideWithValue(SendKeyMode.enterToSend),
    initialMessageTimeFormatProvider.overrideWithValue(MessageTimeFormat.h24),
    initialChatLayoutStyleProvider.overrideWithValue(
      ChatLayoutStyle.sideBySide,
    ),
    initialTalksListLayoutStyleProvider.overrideWithValue(
      TalksListLayoutStyle.standard,
    ),
    initialTalksListLayoutStyleWideProvider.overrideWithValue(
      TalksListLayoutStyle.standard,
    ),
    initialConversationSortOrderProvider.overrideWithValue(
      ConversationSortOrder.recent,
    ),
    initialIconSplitMirroredProvider.overrideWithValue(false),
    initialLastOpenedRoomsProvider.overrideWithValue(const {}),
    initialDraftSyncEnabledProvider.overrideWithValue(false),
  ],
  child: MaterialApp.router(
    theme: themeForStyle(style, _accent),
    builder: (context, child) => RepaintBoundary(key: key, child: child),
    routerConfig: GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => home)],
    ),
  ),
);

Color? _colorOf(WidgetTester tester, Finder f) {
  final text = tester.widget<RichText>(
    find.descendant(of: f, matching: find.byType(RichText)).first,
  );
  return text.text.style?.color;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final (style, motion) in [
    for (final style in AppUiStyle.values)
      for (final motion in SelectionMotion.values) (style, motion),
  ]) {
    testWidgets('時刻は直近のメッセージと同じ色（${style.name}・${motion.name}）', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(
        _app(
          style,
          motion,
          key,
          const TutorialStageScreen(child: PracticeHome()),
        ),
      );
      Future<void> settle() async {
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        while (tester.takeException() != null) {}
      }

      await settle();
      // 版画: 面の塗りが透明になるので、硬い影が透けて黒く塗りつぶされない（2026-12-25）。
      if (style == AppUiStyle.block && motion == SelectionMotion.flicker) {
        final box = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(FocalCircleAvatar).first,
                matching: find.byType(Container),
              )
              .first,
        );
        final decoration = box.decoration! as BoxDecoration;
        expect(decoration.color?.a ?? 0, 0);
        expect(decoration.boxShadow, anyOf(isNull, isEmpty));
      }
      final subtitle = find.byType(ConversationSubtitle).first;
      final time = find.descendant(
        of: subtitle,
        matching: find.textContaining(RegExp(r'^\d{1,2}:\d{2}$')),
      );
      final row = find
          .ancestor(of: subtitle, matching: find.byType(DrawSelectionTile))
          .first;
      final name = find.descendant(of: row, matching: find.byType(Text)).first;
      // 副題の最初の文字が、直近のメッセージの本文。
      final preview = find
          .descendant(of: subtitle, matching: find.byType(Text))
          .first;
      void check(String when) => expect(
        _colorOf(tester, time),
        _colorOf(tester, preview),
        reason: '$when: ${tester.widget<Text>(preview).data}',
      );

      check('選択前');
      await tester.tap(name, warnIfMissed: false);
      await settle();
      check('選択中');
      // 選んでも、アイコンの枠の色は元のまま（2026-12-25、劇画で黒になった）。
      if (style == AppUiStyle.gekiga && motion == SelectionMotion.flicker) {
        final avatar = tester.widget<FocalCircleAvatar>(
          find.descendant(of: row, matching: find.byType(FocalCircleAvatar)),
        );
        expect(avatar.gekigaFrameColor, Colors.white);
        expect(avatar.gekigaInverted, isFalse);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
      while (tester.takeException() != null) {}
    });
  }
}
