import 'package:daidai/models/calendar_system.dart';
import 'package:daidai/models/calendar_week_start.dart';
import 'package:daidai/providers/calendar_system_provider.dart';
import 'package:daidai/providers/calendar_week_start_provider.dart';
import 'package:daidai/providers/holiday_settings_provider.dart';
import 'package:daidai/features/settings/settings_tab.dart';
import 'package:daidai/l10n/strings.dart';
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
import 'package:daidai/providers/ringtone_sound_provider.dart';
import 'package:daidai/providers/send_key_mode_provider.dart';
import 'package:daidai/providers/settings_expansion_provider.dart';
import 'package:daidai/models/talks_list_layout_style.dart';
import 'package:daidai/providers/sticker_send_mode_provider.dart';
import 'package:daidai/providers/talks_list_layout_style_provider.dart';
import 'package:daidai/providers/theme_mode_provider.dart';
import 'package:flutter/material.dart';
import 'package:daidai/widgets/selection_motion_demo.dart';
import 'package:daidai/widgets/slide_transition_demo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 管理画面の設定タブ（[ApplicationSettingsView]）は、利用者画面の設定>
// アプリケーションの項目を、パスコードロック以外そのまま表示する（2026-10-10）。
Future<void> _pumpApplicationSettings(WidgetTester tester, double width) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = Size(width, 900);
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
        initialAppUiStyleProvider.overrideWithValue(AppUiStyle.gekiga),
        initialFontDesignProvider.overrideWithValue(FontDesign.hannariMincho),
        initialRingtoneSoundProvider.overrideWithValue(null),
      ],
      child: const MaterialApp(home: Scaffold(body: ApplicationSettingsView())),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    SelectionMotionDemo.autoplay = false;
    SlideTransitionDemo.autoplay = false;
  });
  // 劇画では、背景の区画が、UIスタイルの区画より上に出る（2026-12-12）。
  for (final w in [400.0, 900.0, 1300.0]) {
    testWidgets('劇画の背景はUIスタイルの上 $w', (tester) async {
      await _pumpApplicationSettings(tester, w);
      final a = tester.getTopLeft(find.byType(AccentColorFolder));
      final u = tester.getTopLeft(find.byType(UiStyleFolder));
      expect(a.dy, lessThan(u.dy));
    });
  }
}
