import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/utils/system_overlay.dart';

void main() {
  test('明るい背景は黒い文字、暗い背景は白い文字', () {
    final light = systemOverlayStyleForBackground(Colors.white);
    expect(light.statusBarIconBrightness, Brightness.dark);
    expect(light.statusBarBrightness, Brightness.light);
    final dark = systemOverlayStyleForBackground(Colors.black);
    expect(dark.statusBarIconBrightness, Brightness.light);
    expect(dark.statusBarBrightness, Brightness.dark);
  });

  test('透明でも、渡した色で判定する（AppBarの透明の誤判定を避ける）', () {
    final s = systemOverlayStyleForBackground(const Color(0xFFF5F5F5));
    expect(s.statusBarIconBrightness, Brightness.dark);
  });

  test('中間色の境界', () {
    expect(
      systemOverlayStyleForBackground(
        const Color(0xFFB0B0B0),
      ).statusBarIconBrightness,
      Brightness.dark,
    );
    expect(
      systemOverlayStyleForBackground(
        const Color(0xFF404040),
      ).statusBarIconBrightness,
      Brightness.light,
    );
  });
}
