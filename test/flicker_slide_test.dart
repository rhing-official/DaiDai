import 'dart:io';
import 'dart:ui' as ui;

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/liquid_chip_highlight.dart';
import 'package:daidai/widgets/liquid_tile_group.dart';
import 'package:daidai/widgets/nav_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 揺らぎのラベルは、選択が変わると、前の項目から新しい項目へ、滑って移る（2026-12-13、ユーザー指示）。
// 以前は、各項目がラベルを持ち、選択が変わると、前の項目のラベルが消え、新しい項目に現れるだけだった。
void main() {
  const boundaryKey = ValueKey('boundary');

  Widget app(int selected) => ProviderScope(
    overrides: [
      initialSelectionMotionProvider.overrideWithValue(SelectionMotion.flicker),
      initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
    ],
    child: MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: boundaryKey,
            child: Container(
              color: Colors.white,
              width: 300,
              padding: const EdgeInsets.all(20),
              child: LiquidTileGroup(
                itemCount: 3,
                selectedIndex: selected,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < 3; i++)
                      LiquidTile(
                        index: i,
                        fill: true,
                        builder: (context, sel) => const SizedBox(height: 40),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// 色の付いた画素の縦の重心。何も無ければ null。
  Future<double?> centroidY(WidgetTester tester) async {
    final boundary =
        tester.renderObject(find.byKey(boundaryKey)) as RenderRepaintBoundary;
    return (await tester.runAsync<double?>(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      var sum = 0.0;
      var n = 0;
      for (var y = 0; y < image.height; y++) {
        for (var x = 0; x < image.width; x++) {
          final i = (y * image.width + x) * 4;
          final r = data!.getUint8(i);
          final g = data.getUint8(i + 1);
          final b = data.getUint8(i + 2);
          if (r < 245 || g < 245 || b < 245) {
            sum += y;
            n++;
          }
        }
      }
      return n == 0 ? null : sum / n;
    }));
  }

  testWidgets('選択が変わると、ラベルは、項目の間を滑って移る', (tester) async {
    await tester.pumpWidget(app(0));
    await tester.pumpAndSettle();
    final start = await centroidY(tester);
    // 項目の高さは40、上の余白は20。0番目の中心は40、2番目の中心は120。
    expect(start, isNotNull);
    expect(start!, inInclusiveRange(30, 55), reason: '最初は0番目の項目');

    await tester.pumpWidget(app(2));
    await tester.pump(); // 変わった最初のフレーム。
    final first = await centroidY(tester);
    expect(first!, lessThan(70), reason: '変わった直後に、すぐ2番目へ移らない（以前は瞬時に移っていた）');

    await tester.pump(const Duration(milliseconds: 210));
    final mid = await centroidY(tester);
    expect(mid!, inInclusiveRange(65, 100), reason: '半分の時間では、途中の項目の辺りを通る');

    await tester.pumpAndSettle();
    final end = await centroidY(tester);
    expect(end!, inInclusiveRange(105, 140), reason: '最後は2番目の項目');
  });

  testWidgets('項目は、自前のラベルを足さない（並びの1組だけ）', (tester) async {
    await tester.pumpWidget(app(1));
    await tester.pumpAndSettle();
    // 並びの外から見た、ラベルの層は1つだけ。
    expect(find.byType(CustomPaint), findsWidgets);
    final y = await centroidY(tester);
    // 1番目の中心は80。2つのラベルが重なると、重心は2倍にずれない。
    expect(y!, inInclusiveRange(65, 95));
  });

  // メニューチップの帯も、同じ。色の付いた（彩度の有る）画素だけを、ラベルとみなす（アイコンは無彩色）。
  testWidgets('メニューチップの帯でも、ラベルは、チップの間を滑って移る', (tester) async {
    final keys = [for (var i = 0; i < 3; i++) GlobalKey(debugLabel: 'chip$i')];
    Widget chips(int selected) => ProviderScope(
      overrides: [
        initialSelectionMotionProvider.overrideWithValue(
          SelectionMotion.flicker,
        ),
        initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
      ],
      child: MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Align(
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
              key: boundaryKey,
              child: Container(
                color: Colors.white,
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
                  selectedIndex: selected,
                  vertical: false,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < 3; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 24),
                          child: NavChip(
                            key: keys[i],
                            icon: Icons.circle_outlined,
                            iconSize: 20,
                            label: 'c$i',
                            selected: selected == i,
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
    );

    Future<double?> centroidX() async {
      final boundary =
          tester.renderObject(find.byKey(boundaryKey)) as RenderRepaintBoundary;
      return tester.runAsync<double?>(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        var sum = 0.0;
        var n = 0;
        for (var y = 0; y < image.height; y++) {
          for (var x = 0; x < image.width; x++) {
            final i = (y * image.width + x) * 4;
            final r = data!.getUint8(i);
            final g = data.getUint8(i + 1);
            final b = data.getUint8(i + 2);
            final hi = [r, g, b].reduce((a, b) => a > b ? a : b);
            final lo = [r, g, b].reduce((a, b) => a < b ? a : b);
            if (hi - lo > 40) {
              sum += x;
              n++;
            }
          }
        }
        return n == 0 ? null : sum / n;
      });
    }

    await tester.pumpWidget(chips(0));
    await tester.pumpAndSettle();
    final start = await centroidX();
    expect(start, isNotNull, reason: '最初のチップの後ろに、ラベルが有る');
    final end0 = tester.getCenter(find.byKey(keys[0])).dx;
    final end2 = tester.getCenter(find.byKey(keys[2])).dx;
    expect((start! - end0).abs(), lessThan(25));

    Future<void> dump(String name) async {
      const dir = String.fromEnvironment('FLICKER_SLIDE_DUMP');
      if (dir.isEmpty) return;
      final boundary =
          tester.renderObject(find.byKey(boundaryKey)) as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 3);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory(dir).createSync(recursive: true);
        File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    await dump('chips_0');
    await tester.pumpWidget(chips(2));
    await tester.pump();
    await dump('chips_1');
    final first = await centroidX();
    expect(
      first!,
      lessThan((end0 + end2) / 2 - 10),
      reason: '変わった直後に、すぐ最後のチップへ移らない',
    );
    await tester.pump(const Duration(milliseconds: 210));
    await dump('chips_2');
    final mid = await centroidX();
    expect(mid!, greaterThan(first), reason: '右へ滑っている');
    expect(mid, lessThan(end2 - 10), reason: 'まだ着いていない');

    await tester.pumpAndSettle();
    await dump('chips_3');
    final end = await centroidX();
    expect((end! - end2).abs(), lessThan(25), reason: '最後は、最後のチップ');
    // 各チップは、自前のラベルを足さない。層は、帯に1組だけ。
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is CustomPaint &&
            w.painter.runtimeType.toString() == 'FlickerPainter',
      ),
      findsNothing,
    );
  });
}
