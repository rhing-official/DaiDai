import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/widgets/toggles/toggle_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// トグルの色の組が、スタイル・明暗・アクセントを問わず読めること（2026-12-10）。
Future<ToggleColors> colorsOf(
  WidgetTester tester,
  AppUiStyle style,
  Color accent,
  Brightness brightness,
) async {
  late ToggleColors result;
  late ColorScheme scheme;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [initialAppUiStyleProvider.overrideWithValue(style)],
      child: MaterialApp(
        theme: ThemeData(
          colorScheme:
              ColorScheme.fromSeed(
                seedColor: accent,
                brightness: brightness,
              ).copyWith(
                primary: accent,
                // オンのつまみは「アクセント上」の色。アプリの既定と同じく、読める白黒にする。
                onPrimary: toggleReadableOn(accent),
              ),
        ),
        home: Consumer(
          builder: (context, ref, _) {
            scheme = Theme.of(context).colorScheme;
            result = ToggleColors.of(context, ref);
            return const SizedBox();
          },
        ),
      ),
    ),
  );
  expect(scheme.primary, accent);
  return result;
}

void main() {
  const accents = <String, Color>{
    '既定': Color(0xFF3D2EE0),
    '黄': Color(0xFFFFE600),
    '白に近い': Color(0xFFF4F4F4),
    '黒に近い': Color(0xFF111111),
    '赤': Color(0xFFD32F2F),
    '橙': Color(0xFFEE7800),
  };
  for (final style in AppUiStyle.values) {
    for (final brightness in Brightness.values) {
      for (final entry in accents.entries) {
        testWidgets('${style.name}・${brightness.name}・${entry.key}', (
          tester,
        ) async {
          final c = await colorsOf(tester, style, entry.value, brightness);
          final surface = Theme.of(
            tester.element(find.byType(SizedBox)),
          ).colorScheme.surface;
          Color solid(Color x, Color under) => Color.alphaBlend(x, under);
          final onFill = solid(c.onFill, surface);
          final offFill = solid(c.offFill, surface);
          final onThumb = solid(c.onThumb, onFill);
          final offThumb = solid(c.offThumb, offFill);
          // スイッチ: オンのつまみ上のチェックと、つまみとトラックの境。
          expect(
            toggleContrast(c.check, onThumb),
            greaterThanOrEqualTo(3),
            reason: 'チェック対つまみ',
          );
          // チェックボックス: オンの面の上のチェック。
          expect(
            toggleContrast(c.checkOnFill ?? c.onThumb, onFill),
            greaterThanOrEqualTo(3),
            reason: 'チェック対オンの面',
          );
          // オフのつまみは、オフの溝の上で見える。
          // 紙肌は、溝もつまみも紙色に近い、へこみの表現。差は、内側の影と枠で補うので、
          // 比は低めに許す。
          expect(
            toggleContrast(offThumb, offFill),
            greaterThanOrEqualTo(style == AppUiStyle.kinari ? 1.45 : 3),
            reason: 'オフのつまみ対溝',
          );
          // オンのつまみは、オンのトラックの上で見える。劇画の枠など、
          // 枠線で補えるものは、枠線との差でも良い。
          final thumbVsTrack = toggleContrast(onThumb, onFill);
          final borderVsTrack = toggleContrast(
            solid(c.border, surface),
            onFill,
          );
          expect(
            thumbVsTrack >= 3 || borderVsTrack >= 3,
            isTrue,
            reason: 'オンのつまみ対トラック $thumbVsTrack',
          );
        });
      }
    }
  }
}
