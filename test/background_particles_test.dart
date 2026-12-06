import 'package:daidai/providers/background_particles_provider.dart';
import 'package:daidai/widgets/background_particles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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
