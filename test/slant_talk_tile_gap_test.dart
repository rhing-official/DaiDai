import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daidai/features/chat/talks_tab.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';

/// 再発防止（2026-12-13）。斜陽の語らいの行は、寄合一覧と同じく、行の上下に3pxずつの余白を持つ。
void main() {
  for (final style in [AppUiStyle.flat, AppUiStyle.slant]) {
    testWidgets('${style.name}: 語らいの行の上下に余白が有る', (tester) async {
      const childKey = Key('child');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [initialAppUiStyleProvider.overrideWithValue(style)],
          child: const MaterialApp(
            home: Scaffold(
              body: BlockTalkTileWrap(
                selected: false,
                child: SizedBox(key: childKey, height: 56, width: 200),
              ),
            ),
          ),
        ),
      );
      final wrap = tester.getRect(find.byType(BlockTalkTileWrap));
      final child = tester.getRect(find.byKey(childKey));
      expect(child.top - wrap.top, 3);
      expect(wrap.bottom - child.bottom, 3);
    });
  }
}
