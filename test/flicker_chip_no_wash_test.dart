import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/liquid_chip_highlight.dart';
import 'package:daidai/widgets/nav_chip.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 揺らぎのメニューチップは面を持たない。波紋・ホバー・押している間の薄い丸を出さない
// （2026-12-14、ユーザー報告。語らいのチップにだけ、半透明の丸が出ていた）。
void main() {
  const boundaryKey = ValueKey('boundary');

  Future<Uint8List> capture(WidgetTester tester) async {
    final b =
        tester.renderObject(find.byKey(boundaryKey)) as RenderRepaintBoundary;
    return (await tester.runAsync<Uint8List>(() async {
      final img = await b.toImage();
      final d = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      return d!.buffer.asUint8List();
    }))!;
  }

  testWidgets('揺らぎのチップは、ホバー・押している間も、見た目が変わらない', (tester) async {
    final keys = [for (var i = 0; i < 2; i++) GlobalKey()];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialSelectionMotionProvider.overrideWithValue(
            SelectionMotion.flicker,
          ),
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
        ],
        child: MaterialApp(
          theme: ThemeData(brightness: Brightness.dark),
          home: Scaffold(
            backgroundColor: Colors.black,
            body: Align(
              alignment: Alignment.topLeft,
              child: RepaintBoundary(
                key: boundaryKey,
                child: Container(
                  color: Colors.black,
                  padding: const EdgeInsets.all(20),
                  child: LiquidChipStrip(
                    entries: [
                      for (final k in keys)
                        LiquidChipEntry(
                          chipKey: k,
                          icon: Icons.circle_outlined,
                          iconSize: 20,
                        ),
                    ],
                    selectedIndex: 0,
                    vertical: false,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < 2; i++)
                          Padding(
                            padding: const EdgeInsets.only(right: 24),
                            child: NavChip(
                              key: keys[i],
                              icon: Icons.circle_outlined,
                              iconSize: 20,
                              label: 'c$i',
                              selected: i == 0,
                              popped: false,
                              vertical: false,
                              onTap: () {},
                              liquid: true,
                              ringIndex: i,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final rest = await capture(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byKey(keys[0])));
    await tester.pump(const Duration(milliseconds: 300));
    expect(await capture(tester), rest, reason: 'ホバー');
    await mouse.down(tester.getCenter(find.byKey(keys[0])));
    await tester.pump(const Duration(milliseconds: 300));
    expect(await capture(tester), rest, reason: '押している間');
    await mouse.up();
  });
}
