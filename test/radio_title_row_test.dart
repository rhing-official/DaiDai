import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/widgets/toggles/app_radio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 名前の下にデモが付く項目で、ラジオが名前の行の高さに揃う（2026-12-10）。
void main() {
  for (final style in [
    AppUiStyle.flat,
    AppUiStyle.kinari,
    AppUiStyle.slant,
    AppUiStyle.block,
  ]) {
    testWidgets('ラジオの中心と名前の中心の高さが揃う（${style.name}）', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [initialAppUiStyleProvider.overrideWithValue(style)],
          child: MaterialApp(
            home: Scaffold(
              body: RadioGroup<int>(
                groupValue: 0,
                onChanged: (_) {},
                child: const AppRadioListTile<int>(
                  value: 0,
                  markInTitle: true,
                  title: Text('液体'),
                  subtitle: SizedBox(width: 200, height: 64),
                ),
              ),
            ),
          ),
        ),
      );
      final radio = tester.getCenter(find.byType(AppRadioMark)).dy;
      final title = tester.getCenter(find.text('液体')).dy;
      expect((radio - title).abs(), lessThan(1));
    });
  }
}
