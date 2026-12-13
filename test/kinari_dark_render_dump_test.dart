import 'package:daidai/theme/kinari/kinari_theme.dart';
import 'package:daidai/widgets/kinari_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

/// 暗い背景の紙肌を描いて、PNGへ書き出す（2026-12-13）。`KINARI_DUMP_DIR`を指定した時だけ書く。
void main() {
  const dir = String.fromEnvironment('KINARI_DUMP_DIR');
  if (dir.isEmpty) return;
  const accent = Color(0xFFEE7800);
  final backgrounds = {
    'black': const Color(0xFF000000),
    'dark': const Color(0xFF121212),
    'navy': const Color(0xFF101828),
    'light': null,
  };
  for (final e in backgrounds.entries) {
    testWidgets('紙肌を描く（${e.key}）', (tester) async {
      await loadJapaneseFont();
      final key = GlobalKey();
      final theme = KinariTheme.build(
        accent,
        'NotoSansJP',
        background: e.value,
      );
      await tester.binding.setSurfaceSize(const Size(420, 360));
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: RepaintBoundary(
            key: key,
            child: Builder(
              builder: (context) => Scaffold(
                backgroundColor: theme.colorScheme.surfaceContainerLowest,
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      KinariTileFrame(
                        selected: false,
                        child: const ListTile(title: Text('語らい')),
                      ),
                      const SizedBox(height: 12),
                      KinariTileFrame(
                        selected: true,
                        child: ListTile(
                          title: Text(
                            '選択中',
                            style: TextStyle(
                              color: theme.colorScheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Card(
                        child: SizedBox(
                          width: double.infinity,
                          height: 80,
                          child: Center(child: Text('カード')),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const KinariIconBadge(icon: Icons.chat),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await writePng(tester, key, '$dir/kinari_${e.key}.png');
    });
  }
}
