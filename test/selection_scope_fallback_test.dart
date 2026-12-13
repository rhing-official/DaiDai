import 'dart:io';

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/flicker_motion.dart';
import 'package:daidai/widgets/impact_motion.dart';
import 'package:daidai/widgets/liquid_tile_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 並びの外の行（劇画の箱の一覧、友達申請の行）にも、衝撃・揺らぎが届くこと（2026-12-13、ユーザー指示。
/// 他の選択の動きと同じ範囲にする）。
Future<void> _pump(WidgetTester tester, SelectionMotion motion) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialAppUiStyleProvider.overrideWithValue(AppUiStyle.gekiga),
        initialSelectionMotionProvider.overrideWithValue(motion),
        initialGekigaBackgroundColorProvider.overrideWithValue(
          const Color(0xFFC1272D),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: DrawSelectionTile(
            selected: true,
            builder: (c, sel) => Text(sel ? '選択' : '通常'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('衝撃: 並びの外の行も、蹴られる部品で包む', (tester) async {
    await _pump(tester, SelectionMotion.impact);
    expect(find.byType(ImpactTile), findsOneWidget);
  });

  testWidgets('揺らぎ: 並びの外の行も、選択前の見た目で描き、ラベルを敷く', (tester) async {
    await _pump(tester, SelectionMotion.flicker);
    expect(find.byType(FlickerOverlay), findsOneWidget);
    expect(find.text('通常'), findsOneWidget);
  });

  testWidgets('液体・無しでは、何も足さない', (tester) async {
    for (final m in [SelectionMotion.liquid, SelectionMotion.none]) {
      await _pump(tester, m);
      expect(find.byType(ImpactTile), findsNothing, reason: m.name);
      expect(find.byType(FlickerOverlay), findsNothing, reason: m.name);
      expect(find.text('選択'), findsOneWidget, reason: m.name);
    }
  });

  test('劇画の箱の一覧は、衝撃の知らせを受け、並びの外の箱の一覧は、揺らぎで面を消す', () {
    expect(
      File('lib/widgets/gekiga/gekiga_panel_box.dart').readAsStringSync(),
      contains('ImpactReportScope('),
    );
    for (final f in [
      'lib/features/chat/talks_tab.dart',
      'lib/features/chat/room_list_pane.dart',
    ]) {
      expect(
        File(f).readAsStringSync(),
        contains('FlickerFaceHidden('),
        reason: f,
      );
    }
  });
}
