import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/widgets/nav_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 回帰テスト（2026-12-23、ユーザー報告）: チップは、押した時点で選択が替わる（ホームの帯と同じ
/// 作り）。その時にチップの中の木が作り直されると、タップの認識器が消えて、帯の横ドラッグが、指を
/// 動かさずに勝つ。衝撃の時だけ、画面遷移が打ち消されていた。
void main() {
  for (final motion in SelectionMotion.values) {
    testWidgets('押して離すだけでは、帯のドラッグは始まらない（${motion.name}）', (tester) async {
      var selected = false;
      var drags = 0;
      var taps = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
            initialAccentColorProvider.overrideWithValue(
              const Color(0xFF4FB6B8),
            ),
            initialSelectionMotionProvider.overrideWithValue(motion),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Center(
                child: StatefulBuilder(
                  builder: (context, setState) => Listener(
                    onPointerDown: (_) => setState(() => selected = true),
                    child: GestureDetector(
                      onHorizontalDragStart: (_) => drags++,
                      child: NavChip(
                        icon: Icons.settings,
                        iconSize: 28,
                        label: 'a',
                        selected: selected,
                        popped: false,
                        vertical: false,
                        onTap: () => taps++,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(NavChip).first),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.up();
      await tester.pump(const Duration(seconds: 1));
      expect(drags, 0, reason: '指を動かしていないのに、ドラッグが始まった');
      expect(taps, 1, reason: 'タップが成立しない');
    });
  }
}
