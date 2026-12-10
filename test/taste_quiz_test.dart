import 'dart:math' as math;

import 'package:daidai/features/setup/taste_quiz.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/dark_variant.dart';
import 'package:daidai/providers/appearance_colors_provider.dart';
import 'package:daidai/theme/glass/glass_colors.dart';
import 'package:daidai/utils/platform_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TasteContext _ctx({
  AppUiStyle style = AppUiStyle.flat,
  bool kiwami = false,
  DeviceClass device = DeviceClass.phone,
  ThemeMode mode = ThemeMode.system,
}) => TasteContext(
  currentStyle: style,
  currentThemeMode: mode,
  currentVariant: DarkVariant.standard,
  currentAccent: const Color(0xFFF08567),
  kiwami: kiwami,
  device: device,
);

TasteAnswers _answers(Map<TasteChoice, int> picks) {
  final a = TasteAnswers();
  picks.forEach(a.pick);
  return a;
}

Color _slotBackground(AppearanceSlot slot) => switch (slot) {
  AppearanceSlot.light => GlassColors.lightBackground,
  AppearanceSlot.standard => DarkVariant.standard.background,
  AppearanceSlot.soft => DarkVariant.soft.background,
  AppearanceSlot.black => DarkVariant.black.background,
};

void main() {
  group('質問の分岐', () {
    test('何も答えていない時は、今のスタイルに合わせた並びになる', () {
      final steps = tasteStepsFor(TasteAnswers(), _ctx());
      expect(steps.first, TasteStep.feel);
      expect(steps, contains(TasteStep.brightness));
      expect(steps, contains(TasteStep.textColor));
      expect(steps, contains(TasteStep.textSize));
      expect(steps, isNot(contains(TasteStep.depth)));
      expect(steps, isNot(contains(TasteStep.tint)));
    });

    test('劇画を選ぶと、明るさ・色の系統と強さ・文字の色を飛ばす', () {
      final steps = tasteStepsFor(
        _answers({TasteChoice.feel: TasteFeel.manga.index}),
        _ctx(),
      );
      expect(steps, isNot(contains(TasteStep.brightness)));
      expect(steps, isNot(contains(TasteStep.hue)));
      expect(steps, isNot(contains(TasteStep.intensity)));
      expect(steps, isNot(contains(TasteStep.textColor)));
      expect(steps, contains(TasteStep.lively));
    });

    test('チョークと紙肌は、明るさと文字の色を飛ばし、アクセントは聞く', () {
      for (final feel in [TasteFeel.chalk, TasteFeel.paper]) {
        final steps = tasteStepsFor(
          _answers({TasteChoice.feel: feel.index}),
          _ctx(),
        );
        expect(steps, isNot(contains(TasteStep.brightness)));
        expect(steps, isNot(contains(TasteStep.textColor)));
        expect(steps, contains(TasteStep.hue));
        expect(steps, contains(TasteStep.intensity));
      }
    });

    test('暗いを選んだ時だけ、暗さの深さを聞く', () {
      final dark = tasteStepsFor(
        _answers({TasteChoice.brightness: TasteBrightness.dark.index}),
        _ctx(),
      );
      expect(dark, contains(TasteStep.depth));
      final bright = tasteStepsFor(
        _answers({TasteChoice.brightness: TasteBrightness.bright.index}),
        _ctx(),
      );
      expect(bright, isNot(contains(TasteStep.depth)));
    });

    test('コンピューターでは、持ち方と一覧の質問を出さない', () {
      expect(
        tasteStepsFor(TasteAnswers(), _ctx(device: DeviceClass.computer)),
        isNot(contains(TasteStep.layout)),
      );
      expect(
        tasteStepsFor(TasteAnswers(), _ctx(device: DeviceClass.computer)),
        isNot(contains(TasteStep.topics)),
      );
      // 持ち方の次に、話題ごとの分け方を、別の画面で聞く。
      final phone = tasteStepsFor(
        TasteAnswers(),
        _ctx(device: DeviceClass.phone),
      );
      expect(
        phone.indexOf(TasteStep.topics),
        phone.indexOf(TasteStep.layout) + 1,
      );
      expect(
        tasteStepsFor(TasteAnswers(), _ctx(device: DeviceClass.phone)),
        contains(TasteStep.layout),
      );
      expect(
        tasteStepsFor(TasteAnswers(), _ctx(device: DeviceClass.tablet)),
        contains(TasteStep.layout),
      );
    });

    test('背景の色味の質問は、極みで、明るさに答えた時だけ出す', () {
      final brightAnswer = {
        TasteChoice.brightness: TasteBrightness.bright.index,
      };
      expect(
        tasteStepsFor(_answers(brightAnswer), _ctx(kiwami: true)),
        contains(TasteStep.tint),
      );
      expect(
        tasteStepsFor(_answers(brightAnswer), _ctx()),
        isNot(contains(TasteStep.tint)),
      );
      expect(
        tasteStepsFor(
          _answers({TasteChoice.brightness: TasteBrightness.system.index}),
          _ctx(kiwami: true),
        ),
        isNot(contains(TasteStep.tint)),
      );
      expect(
        tasteStepsFor(
          _answers({...brightAnswer, TasteChoice.feel: TasteFeel.chalk.index}),
          _ctx(kiwami: true),
        ),
        isNot(contains(TasteStep.tint)),
      );
    });

    test('全ての質問が、答えの種類と選択肢の数を持つ', () {
      for (final step in TasteStep.values) {
        if (step == TasteStep.textSize) {
          expect(tasteChoicesOf(step), isEmpty);
          continue;
        }
        expect(tasteChoicesOf(step), isNotEmpty);
      }
      for (final choice in TasteChoice.values) {
        expect(tasteOptionCount(choice), greaterThan(1));
      }
    });
  });

  group('答えから設定への対応', () {
    test('何も答えなければ、何も決まらない', () {
      expect(resolveTaste(TasteAnswers(), _ctx()).isEmpty, isTrue);
    });

    test('「どちらでもない」は、その設定を今の値のままにする', () {
      final plan = resolveTaste(
        _answers({for (final c in TasteChoice.values) c: TasteAnswers.neutral}),
        _ctx(),
      );
      expect(plan.isEmpty, isTrue);
    });

    test('賑やかさの対応', () {
      final calm = resolveTaste(
        _answers({TasteChoice.lively: TasteLively.calm.index}),
        _ctx(),
      );
      expect(calm.particles, isFalse);
      final lively = resolveTaste(
        _answers({TasteChoice.lively: TasteLively.lively.index}),
        _ctx(),
      );
      expect(lively.particles, isTrue);
      expect(lively.selectionMotion, isNotNull);
      expect(lively.transition, isNotNull);
    });

    test('明るさに答えると、カスタムの背景を切る', () {
      final plan = resolveTaste(
        _answers({TasteChoice.brightness: TasteBrightness.bright.index}),
        _ctx(),
      );
      expect(plan.themeMode, ThemeMode.light);
      expect(plan.disableCustomBackground, isTrue);
    });

    test('暗い・深い黒は、漆黒になる', () {
      final plan = resolveTaste(
        _answers({
          TasteChoice.brightness: TasteBrightness.dark.index,
          TasteChoice.depth: TasteDepth.deep.index,
        }),
        _ctx(),
      );
      expect(plan.themeMode, ThemeMode.dark);
      expect(plan.darkVariant, DarkVariant.black);
    });

    test('系統だけ答えた時は控えめ、強さだけ答えた時はアクセントを決めない', () {
      final hueOnly = resolveTaste(
        _answers({TasteChoice.hue: TasteHue.cool.index}),
        _ctx(),
      );
      expect(
        hueOnly.accent,
        kTasteAccents[(TasteHue.cool, TasteIntensity.muted)],
      );
      final intensityOnly = resolveTaste(
        _answers({TasteChoice.intensity: TasteIntensity.bold.index}),
        _ctx(),
      );
      expect(intensityOnly.accent, isNull);
    });

    test('無料の人の結果に、極み限定のものは入らない', () {
      for (final typeface in TasteTypeface.values) {
        final plan = resolveTaste(
          _answers({TasteChoice.typeface: typeface.index}),
          _ctx(),
        );
        expect(plan.fontDesign!.isKiwamiExclusive, isFalse);
      }
      final plan = resolveTaste(
        _answers({
          TasteChoice.brightness: TasteBrightness.bright.index,
          TasteChoice.tint: 0,
        }),
        _ctx(),
      );
      expect(plan.tintBackground, isNull);
    });

    test('極みの人は、限定フォントと背景の色味まで届く', () {
      final round = resolveTaste(
        _answers({TasteChoice.typeface: TasteTypeface.round.index}),
        _ctx(kiwami: true),
      );
      expect(round.fontDesign!.isKiwamiExclusive, isTrue);
      final tinted = resolveTaste(
        _answers({
          TasteChoice.brightness: TasteBrightness.dark.index,
          TasteChoice.tint: 0,
        }),
        _ctx(kiwami: true),
      );
      expect(tinted.tintBackground, isNotNull);
      expect(tinted.disableCustomBackground, isFalse);
    });

    test('手触りで劇画を選んでも、劇画の間は文字の色を書かない', () {
      final plan = resolveTaste(
        _answers({
          TasteChoice.feel: TasteFeel.manga.index,
          TasteChoice.textColor: TasteTextColor.crisp.index,
        }),
        _ctx(),
      );
      expect(plan.textColors, isEmpty);
    });

    test('持ち方とチップの揃え、一覧の形', () {
      final plan = resolveTaste(
        _answers({
          TasteChoice.hand: TasteHand.left.index,
          TasteChoice.list: TasteListShape.plain.index,
        }),
        _ctx(),
      );
      expect(plan.chipAlignment!.name, 'start');
      expect(plan.talksList!.name, 'standard');
    });

    test('端末に合わせる時は、ライトと今のダークの両方へ文字の色を書く', () {
      final plan = resolveTaste(
        _answers({
          TasteChoice.brightness: TasteBrightness.system.index,
          TasteChoice.textColor: TasteTextColor.crisp.index,
        }),
        _ctx(),
      );
      expect(plan.textColors.keys, {
        AppearanceSlot.light,
        AppearanceSlot.standard,
      });
    });
  });

  group('色の対比', () {
    test('アクセントの表は、アクセント上の標準の文字色との対比が3対1以上', () {
      expect(kTasteAccents.length, 6);
      for (final e in kTasteAccents.entries) {
        expect(
          tasteContrast(e.value, kDefaultOnAccentColor),
          greaterThanOrEqualTo(3.0),
          reason: '${e.key}',
        );
      }
    });

    test('背景になじむ文字色は、全ての区分の背景で、本文の対比4.5対1以上', () {
      for (final slot in AppearanceSlot.values) {
        for (final accent in kTasteAccents.values) {
          final bg = _slotBackground(slot);
          final c = tasteBlendTextColor(background: bg, hueSource: accent);
          expect(
            tasteContrast(c, bg),
            greaterThanOrEqualTo(kTasteMinTextContrast),
            reason: '$slot $accent',
          );
        }
      }
    });

    test('くっきりした文字色は、全ての区分の背景で、本文の対比4.5対1以上', () {
      for (final slot in AppearanceSlot.values) {
        final bg = _slotBackground(slot);
        expect(
          tasteContrast(tasteCrispTextColor(bg), bg),
          greaterThanOrEqualTo(kTasteMinTextContrast),
        );
      }
    });

    test('背景の色味に対しても、文字の色は4.5対1以上', () {
      for (final accent in kTasteAccents.values) {
        for (final dark in [false, true]) {
          final bg = tasteTintBackground(accent: accent, dark: dark);
          // 純黒を避ける。
          expect(bg.computeLuminance(), greaterThan(0.002));
          final c = tasteBlendTextColor(background: bg, hueSource: accent);
          expect(
            tasteContrast(c, bg),
            greaterThanOrEqualTo(kTasteMinTextContrast),
          );
        }
      }
    });
  });

  test('答えの組み合わせを無作為に選んでも、決めた設定は必ず有効で、読める', () {
    final rng = math.Random(20261210);
    for (var n = 0; n < 4000; n++) {
      final a = TasteAnswers();
      for (final choice in TasteChoice.values) {
        // 未回答、どちらでもない、各選択肢を、同じ確率で選ぶ。
        final count = tasteOptionCount(choice);
        final r = rng.nextInt(count + 2);
        if (r == count) {
          a.pick(choice, TasteAnswers.neutral);
        } else if (r < count) {
          a.pick(choice, r);
        }
      }
      final kiwami = rng.nextBool();
      final style = AppUiStyle.values[rng.nextInt(AppUiStyle.values.length)];
      final ctx = _ctx(
        style: style,
        kiwami: kiwami,
        device: DeviceClass.values[rng.nextInt(3)],
      );
      final plan = resolveTaste(a, ctx);
      if (!kiwami) {
        expect(plan.tintBackground, isNull);
        final f = plan.fontDesign;
        if (f != null) expect(f.isKiwamiExclusive, isFalse);
      }
      final accent = plan.accent;
      if (accent != null) expect(kTasteAccents.values, contains(accent));
      for (final e in plan.textColors.entries) {
        final color = e.value;
        if (color == null) continue;
        final bg = plan.tintBackground ?? _slotBackground(e.key);
        expect(
          tasteContrast(color, bg),
          greaterThanOrEqualTo(kTasteMinTextContrast),
          reason: '$a ${e.key}',
        );
      }
      // 理由は、出した質問の答えだけから作る。
      final steps = tasteStepsFor(a, ctx);
      for (final r in plan.reasons) {
        expect(steps, contains(r.step));
      }
    }
  });
}
