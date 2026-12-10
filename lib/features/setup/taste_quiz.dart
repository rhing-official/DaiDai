import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/app_ui_style.dart';
import '../../models/chat_layout_style.dart';
import '../../models/dark_variant.dart';
import '../../models/font_design.dart';
import '../../models/nav_chip_layout.dart';
import '../../models/slide_transition_style.dart';
import '../../models/talks_list_layout_style.dart';
import '../../providers/appearance_colors_provider.dart';
import '../../providers/selection_motion_provider.dart';
import '../../theme/glass/glass_colors.dart';
import '../../utils/platform_info.dart';

/// 「好みから設定を作る」の判断の部分（2026-12-10）。画面にも保存にも触れない、純粋な計算だけを置く。
///
/// 質問は設定の名前を出さず、好みの言葉で聞く。答えは[TasteAnswers]に溜め、最後に
/// [resolveTaste]が全設定の値の組（[TastePlan]）にまとめる。質問を足しても、直すのは
/// この表だけで済むようにしてある。

/// 画面に出す質問の1ページ分。
enum TasteStep {
  feel,
  brightness,
  depth,
  lively,
  hue,
  intensity,
  textColor,
  textSize,
  typeface,
  chat,
  layout,
  topics,
  tint,
}

/// 答えの1つ分。持ち方（[TasteStep.layout]）と、話題ごとの分け方（[TasteStep.topics]）は別の画面。
enum TasteChoice {
  feel,
  brightness,
  depth,
  lively,
  hue,
  intensity,
  textColor,
  typeface,
  chat,
  hand,
  list,
  tint,
}

/// 手触り。並びは、画面の選択肢の並びと同じ。
enum TasteFeel {
  glass(AppUiStyle.glass),
  flat(AppUiStyle.flat),
  hard(AppUiStyle.block),
  manga(AppUiStyle.gekiga),
  chalk(AppUiStyle.chalk),
  paper(AppUiStyle.kinari);

  const TasteFeel(this.style);
  final AppUiStyle style;
}

enum TasteBrightness { bright, dark, system }

enum TasteDepth { deep, soft }

enum TasteLively { calm, middle, lively }

enum TasteHue { warm, cool, mono }

enum TasteIntensity { muted, bold }

enum TasteTextColor { auto, blend, crisp }

enum TasteTypeface { round, angular, elegant }

enum TasteHand { right, left, both }

enum TasteListShape { split, plain }

/// 答えの入れ物。値は選択肢の番号。[neutral]は「どちらでもない」で、未回答と同じく、
/// その設定を今の値のままにする。
class TasteAnswers {
  TasteAnswers();

  static const neutral = -1;

  final Map<TasteChoice, int> _picks = {};

  int? pickOf(TasteChoice choice) => _picks[choice];

  /// 選択肢を選んでいる時だけ、その番号。「どちらでもない」と未回答は`null`。
  int? indexOf(TasteChoice choice) {
    final v = _picks[choice];
    return v == null || v == neutral ? null : v;
  }

  void pick(TasteChoice choice, int index) => _picks[choice] = index;

  void clear() => _picks.clear();

  T? _enum<T extends Enum>(TasteChoice choice, List<T> values) {
    final i = indexOf(choice);
    return i == null || i >= values.length ? null : values[i];
  }

  TasteFeel? get feel => _enum(TasteChoice.feel, TasteFeel.values);
  TasteBrightness? get brightness =>
      _enum(TasteChoice.brightness, TasteBrightness.values);
  TasteDepth? get depth => _enum(TasteChoice.depth, TasteDepth.values);
  TasteLively? get lively => _enum(TasteChoice.lively, TasteLively.values);
  TasteHue? get hue => _enum(TasteChoice.hue, TasteHue.values);
  TasteIntensity? get intensity =>
      _enum(TasteChoice.intensity, TasteIntensity.values);
  TasteTextColor? get textColor =>
      _enum(TasteChoice.textColor, TasteTextColor.values);
  TasteTypeface? get typeface =>
      _enum(TasteChoice.typeface, TasteTypeface.values);
  ChatLayoutStyle? get chat => _enum(TasteChoice.chat, ChatLayoutStyle.values);
  TasteHand? get hand => _enum(TasteChoice.hand, TasteHand.values);
  TasteListShape? get listShape =>
      _enum(TasteChoice.list, TasteListShape.values);
  bool? get tint => switch (indexOf(TasteChoice.tint)) {
    0 => true,
    1 => false,
    _ => null,
  };
}

/// 質問を決める時に見る、今の状態。
class TasteContext {
  const TasteContext({
    required this.currentStyle,
    required this.currentThemeMode,
    required this.currentVariant,
    required this.currentAccent,
    required this.kiwami,
    required this.device,
  });

  final AppUiStyle currentStyle;
  final ThemeMode currentThemeMode;
  final DarkVariant currentVariant;
  final Color currentAccent;

  /// 極みを使えるか（`isKiwami`の結果）。極みの人にだけ、質問と選択肢を足す。
  final bool kiwami;
  final DeviceClass device;
}

/// 明暗を、ライト/ダークの選択に頼らず自分で固定するスタイル。劇画・チョーク・紙肌は、
/// どちらの明るさでも同じテーマを使う為（`main.dart`）、明るさの質問は意味を持たない。
bool tasteStyleFixesBrightness(AppUiStyle style) =>
    style == AppUiStyle.gekiga ||
    style == AppUiStyle.chalk ||
    style == AppUiStyle.kinari;

/// フォントカラーと背景の色味が効くスタイル。チョークと紙肌は、文字色の設定を使わない
/// （紙肌は読まず、チョークは黒板の明るさで区分が決まる）。劇画は専用の配色。
bool tasteStyleUsesTextColor(AppUiStyle style) =>
    style == AppUiStyle.flat ||
    style == AppUiStyle.glass ||
    style == AppUiStyle.block;

/// 今の答えで、出す質問の並び。手触りの答えで、後の質問が増減する。
List<TasteStep> tasteStepsFor(TasteAnswers a, TasteContext ctx) {
  final style = a.feel?.style ?? ctx.currentStyle;
  final steps = <TasteStep>[TasteStep.feel];
  if (!tasteStyleFixesBrightness(style)) {
    steps.add(TasteStep.brightness);
    if (a.brightness == TasteBrightness.dark) steps.add(TasteStep.depth);
  }
  steps.add(TasteStep.lively);
  if (style != AppUiStyle.gekiga) {
    steps
      ..add(TasteStep.hue)
      ..add(TasteStep.intensity);
  }
  if (tasteStyleUsesTextColor(style)) steps.add(TasteStep.textColor);
  steps
    ..add(TasteStep.textSize)
    ..add(TasteStep.typeface)
    ..add(TasteStep.chat);
  if (ctx.device != DeviceClass.computer) {
    steps
      ..add(TasteStep.layout)
      ..add(TasteStep.topics);
  }
  if (ctx.kiwami &&
      tasteStyleUsesTextColor(style) &&
      (a.brightness == TasteBrightness.bright ||
          a.brightness == TasteBrightness.dark)) {
    steps.add(TasteStep.tint);
  }
  return steps;
}

/// [step]が持つ答えの種類。
List<TasteChoice> tasteChoicesOf(TasteStep step) => switch (step) {
  TasteStep.feel => [TasteChoice.feel],
  TasteStep.brightness => [TasteChoice.brightness],
  TasteStep.depth => [TasteChoice.depth],
  TasteStep.lively => [TasteChoice.lively],
  TasteStep.hue => [TasteChoice.hue],
  TasteStep.intensity => [TasteChoice.intensity],
  TasteStep.textColor => [TasteChoice.textColor],
  TasteStep.textSize => const [],
  TasteStep.typeface => [TasteChoice.typeface],
  TasteStep.chat => [TasteChoice.chat],
  TasteStep.layout => [TasteChoice.hand],
  TasteStep.topics => [TasteChoice.list],
  TasteStep.tint => [TasteChoice.tint],
};

/// 選択肢の数。極みの人だけ、書体の選択肢を1つ足さない代わりに、中身を限定フォントへ広げる。
int tasteOptionCount(TasteChoice choice) => switch (choice) {
  TasteChoice.feel => TasteFeel.values.length,
  TasteChoice.brightness => TasteBrightness.values.length,
  TasteChoice.depth => TasteDepth.values.length,
  TasteChoice.lively => TasteLively.values.length,
  TasteChoice.hue => TasteHue.values.length,
  TasteChoice.intensity => TasteIntensity.values.length,
  TasteChoice.textColor => TasteTextColor.values.length,
  TasteChoice.typeface => TasteTypeface.values.length,
  TasteChoice.chat => ChatLayoutStyle.values.length,
  TasteChoice.hand => TasteHand.values.length,
  TasteChoice.list => TasteListShape.values.length,
  TasteChoice.tint => 2,
};

/// アクセントカラーの表。系統3つと強さ2つで6色。アクセント上の文字色の既定
/// （[kDefaultOnAccentColor]）との対比が3対1以上になる濃さにしてある（テストで固定）。
/// 劇画は専用の配色なので使わない。
const kTasteAccents = <(TasteHue, TasteIntensity), Color>{
  (TasteHue.warm, TasteIntensity.muted): Color(0xFFB5654A),
  (TasteHue.warm, TasteIntensity.bold): Color(0xFFC2410C),
  (TasteHue.cool, TasteIntensity.muted): Color(0xFF4F7CA3),
  (TasteHue.cool, TasteIntensity.bold): Color(0xFF2563EB),
  (TasteHue.mono, TasteIntensity.muted): Color(0xFF6B6E75),
  (TasteHue.mono, TasteIntensity.bold): Color(0xFF4B5563),
};

/// 本文の対比の基準。WCAG AAの本文。
const kTasteMinTextContrast = 4.5;

/// 2色の対比（WCAGの比）。
double tasteContrast(Color a, Color b) {
  final la = a.computeLuminance() + 0.05;
  final lb = b.computeLuminance() + 0.05;
  return math.max(la, lb) / math.min(la, lb);
}

/// 背景に同じ色相の文字色。ダークでは明るく、ライトでは暗くして、本文の対比を満たす所まで
/// 明度を動かす。背景が無彩色に近い時は、背景に色相が無いので、アクセントの色相を借りる。
/// 満たせない時は、黒か白に近い色にする。
Color tasteBlendTextColor({
  required Color background,
  required Color hueSource,
}) {
  final dark = background.computeLuminance() < 0.5;
  final bg = HSLColor.fromColor(background);
  final hue = bg.saturation >= 0.08
      ? bg.hue
      : HSLColor.fromColor(hueSource).hue;
  final saturation = dark ? 0.18 : 0.25;
  var l = dark ? 0.88 : 0.22;
  while (dark ? l <= 0.99 : l >= 0.02) {
    final c = HSLColor.fromAHSL(1, hue, saturation, l).toColor();
    if (tasteContrast(c, background) >= kTasteMinTextContrast) return c;
    l += dark ? 0.02 : -0.02;
  }
  return dark ? const Color(0xFFF5F5F5) : const Color(0xFF1C1C1C);
}

/// 黒か白に近い、くっきりした文字色。
Color tasteCrispTextColor(Color background) =>
    background.computeLuminance() < 0.5
    ? const Color(0xFFF5F5F5)
    : const Color(0xFF1C1C1C);

/// 背景の色味（極みの人だけ）。アクセントの色相で、彩度を抑えた背景を作る。ダークは純黒を避ける。
Color tasteTintBackground({required Color accent, required bool dark}) {
  final h = HSLColor.fromColor(accent).hue;
  return HSLColor.fromAHSL(
    1,
    h,
    dark ? 0.16 : 0.35,
    dark ? 0.12 : 0.94,
  ).toColor();
}

/// 結果の画面に出す、答えと決めた設定の対応の1行分。
class TasteReason {
  const TasteReason(this.step, this.choice, this.index);

  final TasteStep step;
  final TasteChoice choice;
  final int index;
}

/// 答えから決めた、全設定の値。`null`の項目は、今の値のままにする。
class TastePlan {
  TastePlan();

  AppUiStyle? uiStyle;
  ThemeMode? themeMode;
  DarkVariant? darkVariant;

  /// 背景色の色味（極みの人だけ）。`null`でも、明るさに答えた時は、カスタムの背景を切る
  /// （切らないと、背景の色が明暗の答えに勝って、答えが効かない）。
  Color? tintBackground;
  bool disableCustomBackground = false;

  Color? accent;

  /// フォントカラー。区分ごとの色で、`null`の値は標準の色へ戻す。
  final Map<AppearanceSlot, Color?> textColors = {};

  FontDesign? fontDesign;
  ChatLayoutStyle? chat;
  TalksListLayoutStyle? talksList;
  NavChipAlignment? chipAlignment;
  bool? particles;
  SelectionMotion? selectionMotion;
  SlideTransitionStyle? transition;

  final List<TasteReason> reasons = [];

  /// 何も決まらなかったか。
  bool get isEmpty =>
      uiStyle == null &&
      themeMode == null &&
      darkVariant == null &&
      tintBackground == null &&
      !disableCustomBackground &&
      accent == null &&
      textColors.isEmpty &&
      fontDesign == null &&
      chat == null &&
      talksList == null &&
      chipAlignment == null &&
      particles == null &&
      selectionMotion == null &&
      transition == null;
}

AppearanceSlot _variantSlot(DarkVariant v) => switch (v) {
  DarkVariant.standard => AppearanceSlot.standard,
  DarkVariant.soft => AppearanceSlot.soft,
  DarkVariant.black => AppearanceSlot.black,
};

/// 答え[a]から、全設定の値を決める。出さなかった質問の答えは見ない。
TastePlan resolveTaste(TasteAnswers a, TasteContext ctx) {
  final steps = tasteStepsFor(a, ctx);
  final plan = TastePlan();
  void reason(TasteStep step, TasteChoice choice) {
    final i = a.indexOf(choice);
    if (i != null) plan.reasons.add(TasteReason(step, choice, i));
  }

  // 手触り。
  if (a.feel != null) {
    plan.uiStyle = a.feel!.style;
    reason(TasteStep.feel, TasteChoice.feel);
  }
  final style = plan.uiStyle ?? ctx.currentStyle;

  // 明るさ。
  final brightness = steps.contains(TasteStep.brightness) ? a.brightness : null;
  if (brightness != null) {
    plan.themeMode = switch (brightness) {
      TasteBrightness.bright => ThemeMode.light,
      TasteBrightness.dark => ThemeMode.dark,
      TasteBrightness.system => ThemeMode.system,
    };
    reason(TasteStep.brightness, TasteChoice.brightness);
    plan.disableCustomBackground = true;
    if (brightness == TasteBrightness.dark &&
        steps.contains(TasteStep.depth) &&
        a.depth != null) {
      plan.darkVariant = switch (a.depth!) {
        TasteDepth.deep => DarkVariant.black,
        TasteDepth.soft => DarkVariant.soft,
      };
      reason(TasteStep.depth, TasteChoice.depth);
    }
  }

  // 賑やかさ。アニメーションのオン/オフは触らない。端末の「動きを減らす」を、答えで上書きしない為。
  if (a.lively != null) {
    final (particles, motion, transition) = switch (a.lively!) {
      TasteLively.calm => (
        false,
        SelectionMotion.none,
        SlideTransitionStyle.slide,
      ),
      TasteLively.middle => (
        true,
        SelectionMotion.slide,
        SlideTransitionStyle.slideBlur,
      ),
      TasteLively.lively => (
        true,
        SelectionMotion.draw,
        SlideTransitionStyle.pop,
      ),
    };
    plan.particles = particles;
    plan.selectionMotion = motion;
    plan.transition = transition;
    reason(TasteStep.lively, TasteChoice.lively);
  }

  // アクセント。系統に答えた時だけ決める。系統が分からないと色を選べない為。強さが
  // 「どちらでもない」なら、控えめにする。
  Color? accentForTint;
  if (steps.contains(TasteStep.hue) && a.hue != null) {
    final intensity = steps.contains(TasteStep.intensity)
        ? (a.intensity ?? TasteIntensity.muted)
        : TasteIntensity.muted;
    plan.accent = kTasteAccents[(a.hue!, intensity)];
    reason(TasteStep.hue, TasteChoice.hue);
    reason(TasteStep.intensity, TasteChoice.intensity);
  }
  accentForTint = plan.accent ?? ctx.currentAccent;

  // 背景の色味（極みの人だけ）。
  final tint = steps.contains(TasteStep.tint) && a.tint == true;
  if (tint) {
    plan.tintBackground = tasteTintBackground(
      accent: accentForTint,
      dark: brightness == TasteBrightness.dark,
    );
    plan.disableCustomBackground = false;
    reason(TasteStep.tint, TasteChoice.tint);
  }

  // フォントカラー。書く区分は、結果で決まった明暗の分だけ。端末に合わせる時は、ライトと、
  // 今のダークの種類の両方。
  if (steps.contains(TasteStep.textColor) &&
      (a.textColor != null || tint) &&
      tasteStyleUsesTextColor(style)) {
    final variant = plan.darkVariant ?? ctx.currentVariant;
    final mode = plan.themeMode ?? ctx.currentThemeMode;
    final slots = switch (mode) {
      ThemeMode.light => [AppearanceSlot.light],
      ThemeMode.dark => [_variantSlot(variant)],
      ThemeMode.system => [AppearanceSlot.light, _variantSlot(variant)],
    };
    // 色味を足した時は、標準の文字色を、その背景に対して確かめていない。おまかせでも、
    // 背景に合わせた色にする。
    final taste = tint && a.textColor != TasteTextColor.crisp
        ? TasteTextColor.blend
        : (a.textColor ?? TasteTextColor.blend);
    for (final slot in slots) {
      final bg =
          plan.tintBackground ??
          switch (slot) {
            AppearanceSlot.light => GlassColors.lightBackground,
            AppearanceSlot.standard => DarkVariant.standard.background,
            AppearanceSlot.soft => DarkVariant.soft.background,
            AppearanceSlot.black => DarkVariant.black.background,
          };
      switch (taste) {
        case TasteTextColor.auto:
          plan.textColors[slot] = null;
        case TasteTextColor.blend:
          plan.textColors[slot] = tasteBlendTextColor(
            background: bg,
            hueSource: accentForTint,
          );
        case TasteTextColor.crisp:
          plan.textColors[slot] = tasteCrispTextColor(bg);
      }
    }
    reason(TasteStep.textColor, TasteChoice.textColor);
  }

  // 書体。極みの人は、限定フォントまで広げる。
  if (a.typeface != null) {
    plan.fontDesign = switch (a.typeface!) {
      TasteTypeface.round =>
        ctx.kiwami ? FontDesign.kiwiMaru : FontDesign.zenMaruGothic,
      TasteTypeface.angular => FontDesign.notoSansJp,
      TasteTypeface.elegant =>
        ctx.kiwami ? FontDesign.shipporiMincho : FontDesign.notoSerifJp,
    };
    reason(TasteStep.typeface, TasteChoice.typeface);
  }

  // 配置。
  if (a.chat != null) {
    plan.chat = a.chat;
    reason(TasteStep.chat, TasteChoice.chat);
  }
  if (steps.contains(TasteStep.layout)) {
    if (a.hand != null) {
      plan.chipAlignment = switch (a.hand!) {
        TasteHand.right => NavChipAlignment.end,
        TasteHand.left => NavChipAlignment.start,
        TasteHand.both => NavChipAlignment.center,
      };
      reason(TasteStep.layout, TasteChoice.hand);
    }
    if (a.listShape != null) {
      plan.talksList = switch (a.listShape!) {
        TasteListShape.split => TalksListLayoutStyle.iconSplit,
        TasteListShape.plain => TalksListLayoutStyle.standard,
      };
      reason(TasteStep.topics, TasteChoice.list);
    }
  }
  return plan;
}
