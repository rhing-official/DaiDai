import 'dart:math';

import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/utils/color_hex.dart';
import 'package:daidai/utils/color_presets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final presets = {for (final h in kDefaultColorPresets) tryParseHexColor(h)!};

  test('保存値が無ければ、プリセットのどれかになる', () async {
    SharedPreferences.setMockInitialValues({});
    for (var i = 0; i < 20; i++) {
      expect(
        presets,
        contains(await loadInitialAccentColor(random: Random(i))),
      );
    }
  });

  test('乱数が違えば、別の色になりうる', () async {
    SharedPreferences.setMockInitialValues({});
    final colors = {
      for (var i = 0; i < 30; i++)
        await loadInitialAccentColor(random: Random(i)),
    };
    expect(colors.length, greaterThan(1));
  });

  test('共通の保存値が有れば、その色', () async {
    SharedPreferences.setMockInitialValues({'accentColorArgb32': 0xFF123456});
    expect(await loadInitialAccentColor(), const Color(0xFF123456));
  });

  test('UIスタイル別の保存値だけが有っても、ランダムにしない', () async {
    SharedPreferences.setMockInitialValues({
      'accentColorArgb32_flat': 0xFF654321,
    });
    expect(await loadInitialAccentColor(), kDefaultAccentColor);
  });

  test('生成りの旧名（washi）の保存値だけが有っても、ランダムにしない', () async {
    SharedPreferences.setMockInitialValues({
      'accentColorArgb32_washi': 0xFF654321,
    });
    expect(await loadInitialAccentColor(), kDefaultAccentColor);
  });
}
