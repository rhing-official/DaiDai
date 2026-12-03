import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/theme/backdrop_base.dart';

void main() {
  test('背景の層が有って画面の塗りが透明なら、ペインの塗りも透明', () {
    final theme = ThemeData(
      colorScheme: const ColorScheme.light(surface: Color(0xFFEEEEEE)),
      scaffoldBackgroundColor: Colors.transparent,
    );
    expect(theme.paneFillColor, Colors.transparent);
  });

  test('背景の層が無ければ、従来どおり面の色', () {
    final theme = ThemeData(
      colorScheme: const ColorScheme.light(surface: Color(0xFFEEEEEE)),
      scaffoldBackgroundColor: const Color(0xFFFFFFFF),
    );
    expect(theme.paneFillColor, const Color(0xFFEEEEEE));
  });
}
