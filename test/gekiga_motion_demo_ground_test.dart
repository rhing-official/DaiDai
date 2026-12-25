import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/theme/gekiga/gekiga_theme.dart';
import 'package:daidai/widgets/selection_motion_demo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

/// 回帰テスト（2026-12-25）: 劇画の「選択の動き」の見本は、チップの外側の縁が白黒の箱と
/// 同化していた。見本の下には、実際のメニューチップと同じ背景色を敷く。
void main() {
  testWidgets('劇画の選択の動きの見本は、背景色の下地を持つ', (tester) async {
    const background = Color(0xFFC1272D);
    final key = GlobalKey();
    await pumpSettingsTab(
      tester,
      uiStyle: AppUiStyle.gekiga,
      theme: GekigaTheme.build(background),
      boundaryKey: key,
      size: const Size(1400, 2600),
      extraOverrides: [
        initialSelectionMotionProvider.overrideWithValue(SelectionMotion.none),
      ],
    );
    await tester.tap(find.text('使い心地').first);
    for (var i = 0; i < 14; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    while (tester.takeException() != null) {}

    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    late ui.Image image;
    late ByteData data;
    await tester.runAsync(() async {
      image = await boundary.toImage();
      data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    });
    Color pixel(Offset p) {
      final i = (p.dy.round() * image.width + p.dx.round()) * 4;
      return Color.fromARGB(
        255,
        data.getUint8(i),
        data.getUint8(i + 1),
        data.getUint8(i + 2),
      );
    }

    final demos = find.byType(SelectionMotionDemo);
    expect(demos, findsWidgets);
    for (var i = 0; i < demos.evaluate().length; i++) {
      final rect = tester.getRect(demos.at(i));
      if (rect.bottom > image.height) continue;
      for (final p in [
        rect.topLeft + const Offset(2, 2),
        rect.bottomRight - const Offset(3, 3),
      ]) {
        expect(pixel(p), background, reason: '$i $p $rect');
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
