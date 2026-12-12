import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/theme/slant/slant_surface.dart';
import 'package:daidai/theme/style_shape_theme.dart';
import 'package:daidai/theme/style_shapes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

/// 独特の形（2026-12-12）を、スタイルごとに描いて、PNGへ書き出す。見た目を自分の目で確かめる道具。
/// `STYLE_SHAPE_DUMP_DIR`を指定した時だけ書き出す。
void main() {
  const dir = String.fromEnvironment('STYLE_SHAPE_DUMP_DIR');
  if (dir.isEmpty) return;
  const accent = Color(0xFFC10010);
  for (final style in AppUiStyle.values) {
    testWidgets('形を描いて書き出す（${style.name}）', (tester) async {
      final key = GlobalKey();
      await tester.binding.setSurfaceSize(const Size(520, 280));
      final kind = styleShapeKindOf(style);
      final theme = applyStyleShapes(themeForStyle(style, accent), kind);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialAppUiStyleProvider.overrideWithValue(style),
            initialAccentColorProvider.overrideWithValue(accent),
            initialGekigaBackgroundColorProvider.overrideWithValue(accent),
          ],
          child: MaterialApp(
            theme: theme,
            home: StyleShapeScope(
              kind: kind,
              child: Scaffold(
                body: RepaintBoundary(
                  key: key,
                  child: Container(
                    color: theme.scaffoldBackgroundColor,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            ElevatedButton(
                              onPressed: () {},
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(100, 40),
                              ),
                              child: const Text('Elevated'),
                            ),
                            FilledButton(
                              onPressed: () {},
                              child: const Text('Filled'),
                            ),
                            TextButton(
                              onPressed: () {},
                              child: const Text('Text'),
                            ),
                            OutlinedButton(
                              onPressed: () {},
                              child: const Text('Outlined'),
                            ),
                            const Chip(label: Text('Chip')),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Card(
                          child: SizedBox(
                            width: 240,
                            height: 56,
                            child: Center(child: Text('Card')),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: 280,
                          child: Builder(
                            builder: (context) => TextField(
                              decoration: InputDecoration(
                                labelText: 'Input',
                                border: appOutlineInputBorder(context),
                              ),
                            ),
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
      await tester.pump(const Duration(milliseconds: 600));
      await writePng(tester, key, '$dir/shape_${style.name}.png');
    });
  }
}
