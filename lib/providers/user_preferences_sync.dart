import 'animation_preference_provider.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_locale.dart';
import '../models/app_ui_style.dart';
import '../models/app_user_preferences.dart';
import '../models/calendar_system.dart';
import '../models/calendar_week_start.dart';
import '../models/chat_layout_style.dart';
import '../models/conversation_sort_order.dart';
import '../models/dark_variant.dart';
import '../models/font_design.dart';
import '../models/message_time_format.dart';
import '../models/send_key_mode.dart';
import '../models/slide_transition_style.dart';
import '../models/sticker_send_mode.dart';
import 'accent_color_provider.dart';
import 'app_locale_provider.dart';
import 'app_ui_style_provider.dart';
import 'design_pins_provider.dart';
import 'font_pins_provider.dart';
import 'calendar_system_provider.dart';
import 'calendar_week_start_provider.dart';
import 'holiday_settings_provider.dart';
import 'chat_layout_style_provider.dart';
import 'custom_appearance_provider.dart';
import 'custom_background_colors_provider.dart';
import 'selection_motion_provider.dart';
import 'tab_switch_transition_provider.dart';
import 'slide_pick_enabled_provider.dart';
import 'slide_transition_style_provider.dart';
import 'conversation_sort_order_provider.dart';
import 'custom_accent_colors_provider.dart';
import 'custom_font_colors_provider.dart';
import 'dark_variant_provider.dart';
import 'draft_sync_enabled_provider.dart';
import 'icon_split_mirrored_provider.dart';
import 'bgm_preferences_provider.dart';
import 'background_particles_provider.dart';
import 'join_video_camera_on_provider.dart';
import 'font_design_provider.dart';
import 'gekiga_background_color_provider.dart';
import 'notification_sound_provider.dart';
import 'removed_default_color_presets_provider.dart';
import 'ringtone_sound_provider.dart';
import 'message_time_format_provider.dart';
import 'send_key_mode_provider.dart';
import 'sticker_send_mode_provider.dart';
import 'appearance_colors_provider.dart';
import 'theme_mode_provider.dart';
import '../features/setup/ui_packs.dart';

/// ログイン直後、Firestoreに保存されている表示設定（[AppUserPreferences]）で
/// 端末側の状態を上書きする（`AuthGate`から呼ぶ）。値が保存されていない項目
/// （他のどの端末でもまだ一度も変更されていない設定）は端末側の現在値
/// （SharedPreferences由来）をそのまま維持し、Firestoreへの書き戻しは行わない
/// （ユーザーが明示的に変更した時点で初めて同期対象になる）。
void applyRemoteUserPreferences(WidgetRef ref, AppUserPreferences preferences) {
  if (preferences.accentColorArgb != null ||
      preferences.accentColorsArgb != null) {
    ref
        .read(accentColorProvider.notifier)
        .syncFromRemote(
          byStyle: preferences.accentColorsArgb,
          legacy: preferences.accentColorArgb,
        );
  }
  if (preferences.customAccentColorsArgb != null) {
    ref
        .read(customAccentColorsProvider.notifier)
        .syncFromRemote(
          preferences.customAccentColorsArgb!.map(Color.new).toList(),
        );
  }
  if (preferences.customBackgroundColorsArgb != null) {
    ref
        .read(customBackgroundColorsProvider.notifier)
        .syncFromRemote(
          preferences.customBackgroundColorsArgb!.map(Color.new).toList(),
        );
  }
  if (preferences.customFontColorsArgb != null) {
    ref
        .read(customFontColorsProvider.notifier)
        .syncFromRemote(
          preferences.customFontColorsArgb!.map(Color.new).toList(),
        );
  }
  if (preferences.removedDefaultColorPresetsHex != null) {
    ref
        .read(removedDefaultColorPresetsProvider.notifier)
        .syncFromRemote(preferences.removedDefaultColorPresetsHex!.toSet());
  }
  if (preferences.gekigaBackgroundColorArgb != null) {
    ref
        .read(gekigaBackgroundColorProvider.notifier)
        .syncFromRemote(Color(preferences.gekigaBackgroundColorArgb!));
  }
  // 外観（胡粉・墨・鈍色・漆黒）ごとのフォントカラー・アクセント上の色とプリセット（2026-11-18）。
  // 以前のライト用・ダーク用の保存値（textColor…・onAccentColor…）は引き継がない。
  if (preferences.appearanceColors != null) {
    ref
        .read(appearanceColorsProvider.notifier)
        .syncFromRemote(appearanceColorsFromJson(preferences.appearanceColors));
  }
  if (preferences.themeMode != null) {
    final mode = ThemeMode.values.firstWhereOrNull(
      (m) => m.name == preferences.themeMode,
    );
    if (mode != null) {
      ref.read(appThemeModeProvider.notifier).syncFromRemote(mode);
    }
  }
  if (preferences.darkVariant != null) {
    ref
        .read(darkVariantProvider.notifier)
        .syncFromRemote(DarkVariant.fromName(preferences.darkVariant));
  }
  if (preferences.localeCode != null) {
    ref
        .read(appLocaleProvider.notifier)
        .syncFromRemote(AppLocale.fromLanguageCode(preferences.localeCode));
  }
  if (preferences.sendKeyMode != null) {
    ref
        .read(sendKeyModeProvider.notifier)
        .syncFromRemote(SendKeyMode.fromName(preferences.sendKeyMode));
  }
  if (preferences.chatLayoutStyle != null) {
    ref
        .read(chatLayoutStyleProvider.notifier)
        .syncFromRemote(ChatLayoutStyle.fromName(preferences.chatLayoutStyle));
  }
  if (preferences.slideTransitionStyle != null) {
    ref
        .read(slideTransitionStyleProvider.notifier)
        .syncFromRemote(
          SlideTransitionStyle.fromName(preferences.slideTransitionStyle),
        );
  }
  if (preferences.calendarWeekStart != null) {
    ref
        .read(calendarWeekStartProvider.notifier)
        .syncFromRemote(
          CalendarWeekStart.fromName(preferences.calendarWeekStart),
        );
  }
  if (preferences.calendarSystem != null) {
    ref
        .read(calendarSystemProvider.notifier)
        .syncFromRemote(CalendarSystem.fromName(preferences.calendarSystem));
  }
  if (preferences.holidayRegions != null ||
      preferences.holidayObservances != null ||
      preferences.holidayReligions != null) {
    ref
        .read(holidaySettingsProvider.notifier)
        .syncFromRemote(
          regions: preferences.holidayRegions?.toSet(),
          observances: preferences.holidayObservances,
          religions: preferences.holidayReligions?.toSet(),
        );
  }
  if (preferences.messageTimeFormat != null) {
    ref
        .read(messageTimeFormatProvider.notifier)
        .syncFromRemote(
          MessageTimeFormat.fromName(preferences.messageTimeFormat),
        );
  }
  if (preferences.appUiStyle != null) {
    ref
        .read(appUiStyleProvider.notifier)
        .syncFromRemote(AppUiStyle.fromName(preferences.appUiStyle));
  }
  if (preferences.designPins != null) {
    ref
        .read(designPinsProvider.notifier)
        .syncFromRemote(preferences.designPins!);
  }
  if (preferences.fontPins != null) {
    ref.read(fontPinsProvider.notifier).syncFromRemote(preferences.fontPins!);
  }
  if (preferences.stickerSendMode != null) {
    ref
        .read(stickerSendModeProvider.notifier)
        .syncFromRemote(StickerSendMode.fromName(preferences.stickerSendMode));
  }
  if (preferences.draftSyncEnabled != null) {
    ref
        .read(draftSyncEnabledProvider.notifier)
        .syncFromRemote(preferences.draftSyncEnabled!);
  }
  if (preferences.slidePickEnabled != null) {
    ref
        .read(slidePickEnabledProvider.notifier)
        .syncFromRemote(preferences.slidePickEnabled!);
  }
  if (preferences.tabSwitchUsesTransition != null) {
    ref
        .read(tabSwitchUsesTransitionProvider.notifier)
        .syncFromRemote(preferences.tabSwitchUsesTransition!);
  }
  if (preferences.customAppearanceEnabled != null ||
      preferences.customAppearanceColor != null) {
    ref
        .read(customAppearanceProvider.notifier)
        .syncFromRemote(
          enabled: preferences.customAppearanceEnabled,
          color: preferences.customAppearanceColor,
        );
  }
  final remoteMotion =
      SelectionMotion.parse(preferences.selectionMotion) ??
      (preferences.selectionWaterMotion == null
          ? null
          : SelectionMotion.fromLegacy(preferences.selectionWaterMotion!));
  if (remoteMotion != null) {
    ref.read(selectionMotionProvider.notifier).syncFromRemote(remoteMotion);
  }
  if (preferences.animationPreference != null) {
    ref
        .read(animationPreferenceProvider.notifier)
        .syncFromRemote(
          AnimationPreference.parse(preferences.animationPreference),
        );
  }
  if (preferences.iconSplitMirrored != null) {
    ref
        .read(iconSplitMirroredProvider.notifier)
        .syncFromRemote(preferences.iconSplitMirrored!);
  }
  if (preferences.joinVideoCameraOn != null) {
    ref
        .read(joinVideoCameraOnProvider.notifier)
        .syncFromRemote(preferences.joinVideoCameraOn!);
  }
  if (preferences.backgroundParticlesEnabled != null) {
    ref
        .read(backgroundParticlesEnabledProvider.notifier)
        .syncFromRemote(preferences.backgroundParticlesEnabled!);
  }
  if (preferences.bgmVolume != null ||
      preferences.bgmPlayOrder != null ||
      preferences.bgmTab != null) {
    ref
        .read(bgmPreferencesProvider.notifier)
        .syncFromRemote(
          volume: preferences.bgmVolume,
          order: preferences.bgmPlayOrder,
          tab: preferences.bgmTab,
        );
  }
  if (preferences.conversationSortOrder != null) {
    ref
        .read(conversationSortOrderProvider.notifier)
        .syncFromRemote(
          ConversationSortOrder.fromName(preferences.conversationSortOrder),
        );
  }
  if (preferences.uiPacks != null) {
    ref.read(uiPacksProvider.notifier).syncFromRemote(preferences.uiPacks!);
  }
  if (preferences.fontDesign != null) {
    ref
        .read(fontDesignProvider.notifier)
        .syncFromRemote(FontDesign.fromName(preferences.fontDesign));
  }
  if (preferences.ringtoneSound != null) {
    ref
        .read(ringtoneSoundProvider.notifier)
        .syncFromRemote(preferences.ringtoneSound!);
  }
  if (preferences.notificationSound != null) {
    ref
        .read(notificationSoundProvider.notifier)
        .syncFromRemote(preferences.notificationSound!);
  }
}
