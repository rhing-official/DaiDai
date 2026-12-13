import 'dart:ui' as ui;

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/theme/gekiga/gekiga_colors.dart';
import 'package:daidai/widgets/gekiga/gekiga_panel_box.dart';
import 'package:daidai/widgets/impact_motion.dart';
import 'package:daidai/widgets/liquid_tile_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 劇画の箱の一覧でも、衝撃で、箱自体（面）が、文字と同じ量だけ動くこと（2026-12-13、ユーザー指示
/// 「メニューチップ同様、ブロック自体が動くように」）。
final _key = GlobalKey();

Future<(int, int)> _faceAndText(WidgetTester tester) async {
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final img = (await tester.runAsync(() => b.toImage(pixelRatio: 1)))!;
  final data = (await tester.runAsync(
    () => img.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  // 選ばれた2行目（上から2番目）の、中央の高さの行を左から走査する。背景（赤）でも文字でもない最初の
  // 白っぽい画素（箱の外枠）の位置と、文字の位置は、別に、テキストのウィジェットから取る。
  final y = tester.getCenter(find.text('行 1')).dy.round();
  // 面の左右の端の白い画素の、真ん中。選ばれた箱は、外枠が太いので、端ではなく真ん中で比べる。
  var first = -1;
  var last = -1;
  for (var x = 0; x < img.width; x++) {
    final i = (y * img.width + x) * 4;
    if (data.getUint8(i) > 200 &&
        data.getUint8(i + 1) > 200 &&
        data.getUint8(i + 2) > 200) {
      if (first < 0) first = x;
      last = x;
    }
  }
  final face = first < 0 ? -1 : (first + last) ~/ 2;
  return (face, tester.getTopLeft(find.text('行 1')).dx.round());
}

void main() {
  testWidgets('衝撃: 選ばれた箱の面が、文字と同じ量だけ蹴られ、元へ戻る', (tester) async {
    var selected = 0;
    late StateSetter set;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.gekiga),
          initialSelectionMotionProvider.overrideWithValue(
            SelectionMotion.impact,
          ),
          initialGekigaBackgroundColorProvider.overrideWithValue(
            const Color(0xFFC1272D),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            backgroundColor: const Color(0xFFC1272D),
            body: StatefulBuilder(
              builder: (context, setState) {
                set = setState;
                return RepaintBoundary(
                  key: _key,
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: SizedBox(
                      width: 300,
                      child: GekigaJointedTileList(
                        seeds: const [1, 2, 3],
                        selectedFlags: [
                          for (var i = 0; i < 3; i++) i == selected,
                        ],
                        children: [
                          for (var i = 0; i < 3; i++)
                            DrawSelectionTile(
                              selected: i == selected,
                              builder: (c, sel) => Padding(
                                padding: const EdgeInsets.all(14),
                                child: Text(
                                  '行 $i',
                                  style: TextStyle(
                                    color: sel
                                        ? Colors.black
                                        : GekigaColors.onPanel,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final (face0, text0) = await _faceAndText(tester);
    set(() => selected = 1);
    await tester.pump(const Duration(milliseconds: 1));
    final (face1, text1) = await _faceAndText(tester);
    // 止まった後の位置（右へ`kImpactRestShift`）と比べて、蹴りの最中は、面も文字も、右へ大きくずれる。
    // 選ばれた箱の面は、選ばれていない箱より外枠が太いので、面の位置は、選ばれた後の同士で比べる。
    await tester.pump(kImpactKickDuration + const Duration(milliseconds: 200));
    final (face2, text2) = await _faceAndText(tester);
    final faceShift = face1 - face2;
    final textShift = text1 - text2;
    expect(faceShift, greaterThan(10), reason: '面が動く');
    expect(
      (faceShift - textShift).abs(),
      lessThanOrEqualTo(2),
      reason: '面と文字は同じ量',
    );
    expect((text2 - text0 - kImpactRestShift).abs(), lessThanOrEqualTo(2));
    expect(face0, isNonNegative);
  });
}
