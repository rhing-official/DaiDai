import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/app_ui_style.dart';
import '../../models/chat_layout_style.dart';
import '../../models/dark_variant.dart';
import '../../models/font_design.dart';
import '../../models/nav_chip_layout.dart';
import '../../models/slide_transition_style.dart';
import '../../models/talks_list_layout_style.dart';
import '../../providers/accent_color_provider.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/appearance_colors_provider.dart';
import '../../providers/background_particles_provider.dart';
import '../../providers/category_list_alignment_provider.dart';
import '../../providers/chat_layout_style_provider.dart';
import '../../providers/custom_appearance_provider.dart';
import '../../providers/dark_variant_provider.dart';
import '../../providers/font_design_provider.dart';
import '../../providers/nav_chip_layout_provider.dart';
import '../../providers/selection_motion_provider.dart';
import '../../providers/slide_transition_style_provider.dart';
import '../../providers/talks_list_layout_style_provider.dart';
import '../../providers/text_size_provider.dart';
import '../../providers/theme_mode_provider.dart';
import 'taste_quiz.dart';

const _prefsKey = 'tasteQuizBackup';

/// 項目一覧の左右・上下の揃え。「従う」は、メニューチップの揃えに従う（設定の値が`null`）。
/// UIパックでは、`null`（この列挙を持たない）が「適用しても変えない」を表す。
enum ListAlign {
  follow,
  start,
  center,
  end;

  static ListAlign of(NavChipAlignment? alignment) => switch (alignment) {
    null => ListAlign.follow,
    NavChipAlignment.start => ListAlign.start,
    NavChipAlignment.center => ListAlign.center,
    NavChipAlignment.end => ListAlign.end,
  };

  NavChipAlignment? get alignment => switch (this) {
    ListAlign.follow => null,
    ListAlign.start => NavChipAlignment.start,
    ListAlign.center => NavChipAlignment.center,
    ListAlign.end => NavChipAlignment.end,
  };

  static ListAlign? tryParse(Object? name) {
    for (final v in ListAlign.values) {
      if (v.name == name) return v;
    }
    return null;
  }
}

/// 「好みから設定を作る」を始める前の設定の控え（2026-12-10）。1世代だけ端末に持つ。
/// 質問の途中でやめた時と、結果を気に入らない時に、ここから戻す。
class TasteSnapshot {
  TasteSnapshot({
    required this.uiStyle,
    required this.themeMode,
    required this.darkVariant,
    required this.customEnabled,
    required this.customColor,
    required this.accents,
    required this.textColors,
    required this.fontDesign,
    required this.textSize,
    required this.particles,
    required this.selectionMotion,
    required this.transition,
    required this.chat,
    required this.talksList,
    required this.talksListWide,
    required this.chipAlignment,
    this.chipAlignmentWide,
    this.listVertical,
    this.listHorizontal,
    this.listVerticalWide,
  });

  final AppUiStyle uiStyle;
  final ThemeMode themeMode;
  final DarkVariant darkVariant;
  final bool customEnabled;
  final Color customColor;

  /// スタイルごとのアクセント。始めた時の今のスタイルの分と、適用で書き換えた分を持つ。
  final Map<AppUiStyle, Color> accents;

  /// 4つの区分それぞれの、適用中のフォントカラー。標準の色なら`null`。
  final Map<AppearanceSlot, Color?> textColors;
  final FontDesign fontDesign;
  final AppTextSize textSize;
  final bool particles;
  final SelectionMotion selectionMotion;
  final SlideTransitionStyle transition;
  final ChatLayoutStyle chat;
  final TalksListLayoutStyle talksList;
  final TalksListLayoutStyle talksListWide;
  final NavChipAlignment chipAlignment;

  // 以下は、画面の種類ごとの配置（2026-12-10、UIパック用）。`null`は、書き戻しで変えない。
  // 狭い画面の分は上の[chipAlignment]・[talksList]と、ここの[listVertical]・[listHorizontal]。
  // 広い画面の分は[chipAlignmentWide]・[talksListWide]・[listVerticalWide]。
  final NavChipAlignment? chipAlignmentWide;
  final CategoryListVertical? listVertical;
  final ListAlign? listHorizontal;
  final ListAlign? listVerticalWide;

  TasteSnapshot copyWith({
    NavChipAlignment? chipAlignment,
    TalksListLayoutStyle? talksList,
    TalksListLayoutStyle? talksListWide,
    NavChipAlignment? Function()? chipAlignmentWide,
    CategoryListVertical? Function()? listVertical,
    ListAlign? Function()? listHorizontal,
    ListAlign? Function()? listVerticalWide,
  }) => TasteSnapshot(
    uiStyle: uiStyle,
    themeMode: themeMode,
    darkVariant: darkVariant,
    customEnabled: customEnabled,
    customColor: customColor,
    accents: accents,
    textColors: textColors,
    fontDesign: fontDesign,
    textSize: textSize,
    particles: particles,
    selectionMotion: selectionMotion,
    transition: transition,
    chat: chat,
    talksList: talksList ?? this.talksList,
    talksListWide: talksListWide ?? this.talksListWide,
    chipAlignment: chipAlignment ?? this.chipAlignment,
    chipAlignmentWide: chipAlignmentWide != null
        ? chipAlignmentWide()
        : this.chipAlignmentWide,
    listVertical: listVertical != null ? listVertical() : this.listVertical,
    listHorizontal: listHorizontal != null
        ? listHorizontal()
        : this.listHorizontal,
    listVerticalWide: listVerticalWide != null
        ? listVerticalWide()
        : this.listVerticalWide,
  );

  /// 今の設定から、控えを作る。
  factory TasteSnapshot.capture(WidgetRef ref) {
    final style = ref.read(appUiStyleProvider);
    final colors = ref.read(appearanceColorsProvider);
    return TasteSnapshot(
      uiStyle: style,
      themeMode: ref.read(appThemeModeProvider),
      darkVariant: ref.read(darkVariantProvider),
      customEnabled: ref.read(customAppearanceProvider).enabled,
      customColor: ref.read(customAppearanceProvider).color,
      accents: {style: ref.read(accentColorProvider)},
      textColors: {
        for (final slot in AppearanceSlot.values)
          slot: colors[slot]?[AppearanceColorKind.text]?.applied,
      },
      fontDesign: ref.read(fontDesignProvider),
      textSize: ref.read(appTextSizeProvider),
      particles: ref.read(backgroundParticlesEnabledProvider),
      selectionMotion: ref.read(selectionMotionProvider),
      transition: ref.read(slideTransitionStyleProvider),
      chat: ref.read(chatLayoutStyleProvider),
      talksList: ref.read(talksListLayoutStyleProvider),
      talksListWide: ref.read(talksListLayoutStyleWideProvider),
      chipAlignment: ref.read(navChipLayoutProvider).alignment,
      chipAlignmentWide: ref.read(navChipLayoutProvider).wideAlignment,
      listVertical: ref.read(categoryListVerticalProvider),
      listHorizontal: ListAlign.of(ref.read(categoryListHorizontalProvider)),
      listVerticalWide: ListAlign.of(
        ref.read(categoryListVerticalWideProvider),
      ),
    );
  }

  Map<String, Object?> toJson() => {
    'uiStyle': uiStyle.name,
    'themeMode': themeMode.name,
    'darkVariant': darkVariant.name,
    'customEnabled': customEnabled,
    'customColor': customColor.toARGB32(),
    'accents': {
      for (final e in accents.entries) e.key.name: e.value.toARGB32(),
    },
    'textColors': {
      for (final e in textColors.entries) e.key.name: e.value?.toARGB32(),
    },
    'fontDesign': fontDesign.name,
    'textSize': textSize.name,
    'particles': particles,
    'selectionMotion': selectionMotion.name,
    'transition': transition.name,
    'chat': chat.name,
    'talksList': talksList.name,
    'talksListWide': talksListWide.name,
    'chipAlignment': chipAlignment.name,
    if (chipAlignmentWide != null) 'chipAlignmentWide': chipAlignmentWide!.name,
    if (listVertical != null) 'listVertical': listVertical!.name,
    if (listHorizontal != null) 'listHorizontal': listHorizontal!.name,
    if (listVerticalWide != null) 'listVerticalWide': listVerticalWide!.name,
  };

  static TasteSnapshot? fromJson(Map<String, Object?> json) {
    try {
      final accents = (json['accents'] as Map).cast<String, int>();
      final texts = (json['textColors'] as Map).cast<String, int?>();
      return TasteSnapshot(
        uiStyle: AppUiStyle.fromName(json['uiStyle'] as String?),
        themeMode: ThemeMode.values.firstWhere(
          (m) => m.name == json['themeMode'],
          orElse: () => ThemeMode.system,
        ),
        darkVariant: DarkVariant.fromName(json['darkVariant'] as String?),
        customEnabled: json['customEnabled'] as bool,
        customColor: Color(json['customColor'] as int),
        accents: {
          for (final e in accents.entries)
            AppUiStyle.fromName(e.key): Color(e.value),
        },
        textColors: {
          for (final slot in AppearanceSlot.values)
            slot: texts[slot.name] == null ? null : Color(texts[slot.name]!),
        },
        fontDesign: FontDesign.fromName(json['fontDesign'] as String?),
        textSize: AppTextSize.fromName(json['textSize'] as String?),
        particles: json['particles'] as bool,
        selectionMotion:
            SelectionMotion.parse(json['selectionMotion'] as String?) ??
            SelectionMotion.liquid,
        transition: SlideTransitionStyle.fromName(
          json['transition'] as String?,
        ),
        chat: ChatLayoutStyle.fromName(json['chat'] as String?),
        talksList: TalksListLayoutStyle.fromName(json['talksList'] as String?),
        talksListWide: TalksListLayoutStyle.fromName(
          json['talksListWide'] as String?,
        ),
        chipAlignment: NavChipAlignment.fromName(
          json['chipAlignment'] as String?,
        ),
        chipAlignmentWide: json['chipAlignmentWide'] == null
            ? null
            : NavChipAlignment.fromName(json['chipAlignmentWide'] as String?),
        listVertical: json['listVertical'] == null
            ? null
            : CategoryListVertical.fromName(json['listVertical'] as String?),
        listHorizontal: ListAlign.tryParse(json['listHorizontal']),
        listVerticalWide: ListAlign.tryParse(json['listVerticalWide']),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(toJson()));
  }

  /// 保存してある控え。無ければ`null`。
  static Future<TasteSnapshot?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return null;
    return fromJson((jsonDecode(raw) as Map).cast<String, Object?>());
  }

  /// 文字の大きさだけを戻す。質問の途中でやめた時に使う。文字の大きさは、バーに触れた時に
  /// その場で設定へ書かれるので、他の設定と違い、途中でも変わっている。
  Future<void> restoreTextSize(WidgetRef ref) =>
      ref.read(appTextSizeProvider.notifier).setSize(textSize);

  /// 控えの内容を、全て設定へ戻す。
  Future<void> restore(WidgetRef ref) async {
    // アクセントは、スタイルごとに持つので、書き換えた全てのスタイルへ書いてから、元のスタイルへ戻す。
    final style = ref.read(appUiStyleProvider.notifier);
    for (final e in accents.entries) {
      await style.setStyle(e.key);
      await ref.read(accentColorProvider.notifier).setColor(e.value);
    }
    await style.setStyle(uiStyle);
    await ref.read(appThemeModeProvider.notifier).setMode(themeMode);
    await ref.read(darkVariantProvider.notifier).setVariant(darkVariant);
    final custom = ref.read(customAppearanceProvider.notifier);
    await custom.setColor(customColor);
    await custom.setEnabled(customEnabled);
    for (final e in textColors.entries) {
      await ref
          .read(appearanceColorsProvider.notifier)
          .setApplied(e.key, AppearanceColorKind.text, e.value);
    }
    await ref.read(fontDesignProvider.notifier).setDesign(fontDesign);
    await restoreTextSize(ref);
    await ref
        .read(backgroundParticlesEnabledProvider.notifier)
        .setEnabled(particles);
    await ref.read(selectionMotionProvider.notifier).setMotion(selectionMotion);
    await ref.read(slideTransitionStyleProvider.notifier).setStyle(transition);
    await ref.read(chatLayoutStyleProvider.notifier).setStyle(chat);
    await ref.read(talksListLayoutStyleProvider.notifier).setStyle(talksList);
    await ref
        .read(talksListLayoutStyleWideProvider.notifier)
        .setStyle(talksListWide);
    await ref.read(navChipLayoutProvider.notifier).setAlignment(chipAlignment);
    // 画面の種類ごとの配置。`null`は、今の端末の値を変えない。
    final wide = chipAlignmentWide;
    if (wide != null) {
      await ref.read(navChipLayoutProvider.notifier).setWideAlignment(wide);
    }
    final vertical = listVertical;
    if (vertical != null) {
      await ref
          .read(categoryListVerticalProvider.notifier)
          .setVertical(vertical);
    }
    final horizontal = listHorizontal;
    if (horizontal != null) {
      final notifier = ref.read(categoryListHorizontalProvider.notifier);
      final value = horizontal.alignment;
      await (value == null ? notifier.clear() : notifier.set(value));
    }
    final verticalWide = listVerticalWide;
    if (verticalWide != null) {
      final notifier = ref.read(categoryListVerticalWideProvider.notifier);
      final value = verticalWide.alignment;
      await (value == null ? notifier.clear() : notifier.set(value));
    }
  }
}

/// [plan]を、全設定へ書く。順序は、UIスタイル、明暗、ダークの種類、背景色、アクセント、
/// フォントカラー、書体、動き、配置。アクセントはスタイルごとに覚えるので、スタイルを先に書く。
/// 書き換える前の値は[snapshot]へ足して、保存し直す。
Future<void> applyTastePlan(
  WidgetRef ref,
  TastePlan plan,
  TasteSnapshot snapshot,
) async {
  final style = plan.uiStyle;
  if (style != null) {
    await ref.read(appUiStyleProvider.notifier).setStyle(style);
  }
  final mode = plan.themeMode;
  if (mode != null) {
    await ref.read(appThemeModeProvider.notifier).setMode(mode);
  }
  final variant = plan.darkVariant;
  if (variant != null) {
    await ref.read(darkVariantProvider.notifier).setVariant(variant);
  }
  final custom = ref.read(customAppearanceProvider.notifier);
  final tint = plan.tintBackground;
  if (tint != null) {
    await custom.setColor(tint);
  } else if (plan.disableCustomBackground) {
    await custom.setEnabled(false);
  }
  final accent = plan.accent;
  if (accent != null) {
    // 新しいスタイルの、書き換える前のアクセントを、控えへ足す。
    final now = ref.read(appUiStyleProvider);
    snapshot.accents.putIfAbsent(now, () => ref.read(accentColorProvider));
    await ref.read(accentColorProvider.notifier).setColor(accent);
  }
  for (final e in plan.textColors.entries) {
    await ref
        .read(appearanceColorsProvider.notifier)
        .setApplied(e.key, AppearanceColorKind.text, e.value);
  }
  final font = plan.fontDesign;
  if (font != null) {
    await ref.read(fontDesignProvider.notifier).setDesign(font);
  }
  final particles = plan.particles;
  if (particles != null) {
    await ref
        .read(backgroundParticlesEnabledProvider.notifier)
        .setEnabled(particles);
  }
  final motion = plan.selectionMotion;
  if (motion != null) {
    await ref.read(selectionMotionProvider.notifier).setMotion(motion);
  }
  final transition = plan.transition;
  if (transition != null) {
    await ref.read(slideTransitionStyleProvider.notifier).setStyle(transition);
  }
  final chat = plan.chat;
  if (chat != null) {
    await ref.read(chatLayoutStyleProvider.notifier).setStyle(chat);
  }
  final list = plan.talksList;
  if (list != null) {
    await ref.read(talksListLayoutStyleProvider.notifier).setStyle(list);
    await ref.read(talksListLayoutStyleWideProvider.notifier).setStyle(list);
  }
  final chip = plan.chipAlignment;
  if (chip != null) {
    await ref.read(navChipLayoutProvider.notifier).setAlignment(chip);
  }
  await snapshot.save();
}
