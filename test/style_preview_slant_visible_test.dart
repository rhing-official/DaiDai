import 'dart:ui' as ui;

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/theme/app_theme.dart';
import 'package:daidai/widgets/ring_list_scope.dart';
import 'package:daidai/widgets/style_preview_scope.dart';
import 'package:daidai/widgets/toggles/app_radio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 今のスタイルが、明るい地の他のスタイルでも、設定>UIの斜陽の行（箱とラジオ）が地に溶けない
/// （2026-12-13、ユーザー報告）。
void main() {
  testWidgets('明るいフラットの中の斜陽の行は、黒い地に白い縁で見える', (tester) async {
    final key = GlobalKey();
    await tester.binding.setSurfaceSize(const Size(300, 120));
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(const Color(0xFFD80000)),
          home: RepaintBoundary(
            key: key,
            child: Container(
              color: Colors.white,
              alignment: Alignment.center,
              child: StylePreviewScope(
                style: AppUiStyle.slant,
                child: Builder(
                  builder: (context) => SizedBox(
                    width: 200,
                    height: 60,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: ringBlockBackground(context, AppUiStyle.slant),
                        ),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.only(left: 12),
                            child: AppRadioMark(selected: false),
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
    await tester.pump(const Duration(milliseconds: 500));
    final image = await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      return boundary.toImage();
    });
    final data = (await tester.runAsync(
      () => image!.toByteData(format: ui.ImageByteFormat.rawRgba),
    ))!;
    int px(int x, int y) {
      final o = (y * image!.width + x) * 4;
      return (data.getUint8(o) << 16) |
          (data.getUint8(o + 1) << 8) |
          data.getUint8(o + 2);
    }

    // 箱の中央は、黒に近い地（白ではない）。
    final mid = px(150, 60);
    final r = (mid >> 16) & 0xFF;
    expect(r, lessThan(80), reason: '箱の面が暗い地になっている');
    // 箱の中の、ラジオの外枠の近くに、明るい画素が有る。
    var bright = 0;
    for (var x = 50 - 12; x < 50 + 30; x++) {
      for (var y = 30; y < 90; y++) {
        if (((px(x, y) >> 16) & 0xFF) > 180) bright++;
      }
    }
    expect(bright, greaterThan(10), reason: 'ラジオの縁が見える');
  });
}
