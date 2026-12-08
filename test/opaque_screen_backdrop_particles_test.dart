import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/providers/background_particles_provider.dart';
import 'package:daidai/widgets/background_particles.dart';
import 'package:daidai/widgets/slide_drilldown.dart';

/// 全画面のメッセージ画面と看板は、不透明な裏打ちの上に粒子を重ねる（2026-12-08）。
void main() {
  Future<void> pump(
    WidgetTester tester, {
    required bool particles,
    bool enabled = true,
    Color scaffold = Colors.transparent,
  }) => tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialBackgroundParticlesEnabledProvider.overrideWithValue(enabled),
      ],
      child: MaterialApp(
        theme: ThemeData(scaffoldBackgroundColor: scaffold),
        home: OpaqueScreenBackdrop(
          particles: particles,
          child: const Scaffold(body: SizedBox.expand()),
        ),
      ),
    ),
  );

  final overlay = find.byType(BackgroundParticlesOverlay);

  testWidgets('粒子の背景が有る時は、裏打ちの上に重ねる', (tester) async {
    await pump(tester, particles: true);
    expect(overlay, findsOneWidget);
    expect(tester.getSize(overlay), tester.getSize(find.byType(Scaffold)));
  });

  testWidgets('指定しない画面、粒子がオフ、塗りが不透明な時は重ねない', (tester) async {
    await pump(tester, particles: false);
    expect(overlay, findsNothing);
    await pump(tester, particles: true, enabled: false);
    expect(overlay, findsNothing);
    await tester.pumpWidget(const SizedBox());
    await pump(tester, particles: true, scaffold: Colors.white);
    expect(overlay, findsNothing);
  });
}
