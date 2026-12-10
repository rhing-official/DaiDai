import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/custom_accent_colors_provider.dart';
import 'package:daidai/utils/color_presets.dart';
import 'package:daidai/providers/background_particles_provider.dart';
import 'package:daidai/widgets/background_particles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  particlePaletteTests();
  overlayTests();
  test('サイズが変わると、既存粒子は相対位置を保ったまま新サイズへ広がる', () {
    final field = ParticleField();
    field.resize(const Size(100, 100));
    field.particles.first.x = 50;
    field.particles.first.y = 25;
    field.resize(const Size(400, 200));
    expect(field.particles.first.x, closeTo(200, 0.001));
    expect(field.particles.first.y, closeTo(50, 0.001));
  });
  test('標準は表示する。保存した値を次の起動で読む', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await loadInitialBackgroundParticlesEnabled(), isTrue);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(backgroundParticlesEnabledProvider), isTrue);
    await container
        .read(backgroundParticlesEnabledProvider.notifier)
        .setEnabled(false);
    expect(container.read(backgroundParticlesEnabledProvider), isFalse);
    expect(await loadInitialBackgroundParticlesEnabled(), isFalse);
  });

  testWidgets('粒子は触れる操作を通し、時間が進んでも落ちない', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: [
            const Positioned.fill(child: BackgroundParticles()),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => tapped = true,
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tapAt(const Offset(100, 100));
    expect(tapped, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

void overlayTests() {
  testWidgets('横丁の上に重ねる層も、同じ粒子を描く', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: const [
            Positioned.fill(child: BackgroundParticles()),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 600,
              child: BackgroundParticlesOverlay(),
            ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(particleField.particles, isNotEmpty);
    final overlay = find.descendant(
      of: find.byType(BackgroundParticlesOverlay),
      matching: find.byType(CustomPaint),
    );
    expect(overlay, findsWidgets);
    expect(tester.renderObject(overlay.first), paints..circle());
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

// 粒子の点の色（2026-12-10）: 標準のプリセット・登録色・今のアクセントカラーを、重複なく並べる。
void particlePaletteTests() {
  test('点の色は、プリセット・登録色・今の色を、重複なく並べる', () {
    final container = ProviderContainer(
      overrides: [
        initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
        initialAccentColorProvider.overrideWithValue(const Color(0xCC123456)),
        initialCustomAccentColorsProvider.overrideWithValue(const [
          Color(0xCC654321),
          Color(0xFFFF0000),
        ]),
        initialAccentColorsByStyleProvider.overrideWithValue(const {}),
      ],
    );
    addTearDown(container.dispose);
    final palette = container.read(particlePaletteProvider);
    // プリセット9色＋新しい登録色1色（FF0000は重複）＋今の色。
    expect(palette.length, kDefaultColorPresets.length + 2);
    expect(palette.every((c) => c.a == 1), isTrue);
    expect(palette.last.toARGB32(), 0xFF123456);
    expect(palette.map((c) => c.toARGB32()).toSet().length, palette.length);
  });
}
