import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/slide_transition_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/widgets/slide_transition_demo.dart';
import 'package:daidai/widgets/toggles/app_radio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 画面遷移の選択肢の箱が、劇画でも他のスタイルと同じく、実演の幅に縮む（2026-12-12）。
// 実演の`Align`が幅いっぱいに広がり、劇画の箱だけ横いっぱいになっていた。
void main() {
  setUpAll(() => SlideTransitionDemo.autoplay = false);

  Future<double> widthOf(WidgetTester tester, AppUiStyle style) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [initialAppUiStyleProvider.overrideWithValue(style)],
        child: MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 800,
                child: RadioGroup<int>(
                  groupValue: 0,
                  onChanged: (_) {},
                  child: AppRadioListTile<int>(
                    value: 0,
                    markInTitle: true,
                    title: const Text('スライド'),
                    subtitle: SlideTransitionDemo(
                      style: SlideTransitionStyle.slide,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final box = find
        .descendant(
          of: find.byType(AppRadioListTile<int>),
          matching: find.byType(InkWell),
        )
        .first;
    return tester.getSize(box).width;
  }

  testWidgets('劇画の箱の幅は、他のスタイルと同じく、横いっぱいに広がらない', (tester) async {
    // ガラスは、背景の設定など追加のproviderが要るので、ここでは測らない。
    for (final style in AppUiStyle.values.where((s) => s != AppUiStyle.glass)) {
      expect(await widthOf(tester, style), lessThan(400), reason: style.name);
    }
  });
}
