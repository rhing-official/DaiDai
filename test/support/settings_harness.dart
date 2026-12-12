import 'package:daidai/features/guide/tutorial/practice_repositories.dart';
import 'package:daidai/models/calendar_system.dart';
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
import 'package:daidai/repositories/passcode_repository.dart';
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

import 'dart:io';
import 'dart:ui' as ui;

import 'package:daidai/theme/app_theme.dart';
import 'package:daidai/theme/block/block_theme.dart';
import 'package:daidai/theme/chalk/chalk_theme.dart';
import 'package:daidai/theme/gekiga/gekiga_theme.dart';
import 'package:daidai/theme/glass/glass_theme.dart';
import 'package:daidai/theme/kinari/kinari_theme.dart';
import 'package:daidai/theme/slant/slant_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

/// 設定タブを、広い画面で描く共有のヘルパー（2026-12-12）。
///
/// `settings_navigation_test.dart`から取り出した。[theme]を渡すと、本番と同じく、スタイルごとの
/// テーマで描く。画面をPNGに書き出して、自分の目で確かめる時（[writePng]）にも使う。
/// パスコードの保管庫（端末のプラグイン）が、テストには無い。設定画面が読むので、偽物で答える。
class FakePasscodeRepository implements PasscodeRepository {
  @override
  Future<bool> isPasscodeSet() async => false;
  @override
  Future<void> setPasscode(String code) async {}
  @override
  Future<bool> verifyPasscode(String code) async => false;
  @override
  Future<void> clearPasscode() async {}
  @override
  Future<bool> isBiometricEnabled() async => false;
  @override
  Future<void> setBiometricEnabled(bool enabled) async {}
  @override
  Future<bool> canUseBiometrics() async => false;
  @override
  Future<bool> authenticateWithBiometrics() async => false;
}

class FakeResidenceRepository implements ResidenceRepository {
  @override
  Future<Residence?> getResidence(String userId) async => null;

  @override
  Future<void> saveResidence(String userId, Residence residence) async {}
}

Future<void> pumpSettingsTab(
  WidgetTester tester, {
  List<Override> extraOverrides = const [],
  AppUiStyle uiStyle = AppUiStyle.flat,
  ThemeData? theme,
  Key? boundaryKey,
  Size size = const Size(1400, 900),
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = size;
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
          FakeResidenceRepository(),
        ),
        // 語らいのページのブロック一覧が読む。
        blockRepositoryProvider.overrideWithValue(PracticeBlockRepository()),
        passcodeRepositoryProvider.overrideWithValue(FakePasscodeRepository()),
        ...extraOverrides,
      ],
      child: RepaintBoundary(
        key: boundaryKey,
        child: MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: SettingsTab(
              currentUser: AppUser(userId: 'u1', rhingSeed: 'taro'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// スタイルごとの本番のテーマ（`lib/main.dart`の組み方に合わせる）。
ThemeData themeForStyle(AppUiStyle style, Color accent) => switch (style) {
  AppUiStyle.flat => AppTheme.light(accent),
  AppUiStyle.glass => GlassTheme.light(accent),
  AppUiStyle.block => BlockTheme.light(accent),
  AppUiStyle.chalk => ChalkTheme.build(accent, null),
  AppUiStyle.kinari => KinariTheme.build(accent, null),
  AppUiStyle.slant => SlantTheme.build(accent, null),
  AppUiStyle.gekiga => GekigaTheme.build(const Color(0xFFC1272D)),
};

/// 日本語の字形を読み込む。無いと、テストの既定の書体で、文字が四角に描かれる。
Future<void> loadJapaneseFont() async {
  final data = await rootBundle.load('assets/fonts/NotoSansJP-Regular.ttf');
  final loader = FontLoader('NotoSansJP')..addFont(Future.value(data));
  await loader.load();
}

/// [key]の`RepaintBoundary`を、PNGで[path]へ書き出す。
Future<void> writePng(WidgetTester tester, GlobalKey key, String path) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(path).writeAsBytes(data!.buffer.asUint8List());
  });
}
