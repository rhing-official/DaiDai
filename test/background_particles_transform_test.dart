import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/widgets/background_particles.dart';

/// 画面遷移に粒子を巻き込まない（2026-12-14）。祖先が縮小しても、粒子は画面の同じ位置に描く。
void main() {
  testWidgets('祖先の縮小を受けても、粒子の中心は画面の同じ位置に出る', (tester) async {
    particleField.resize(const Size(400, 400));
    final key = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: key,
          child: SizedBox(
            width: 400,
            height: 400,
            child: Transform.scale(
              scale: 0.5,
              alignment: Alignment.topLeft,
              child: const SizedBox(
                width: 400,
                height: 400,
                child: BackgroundParticlesOverlay(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // 縮小された箱は、左上の200×200。粒子は画面全体の座標で、箱の内側に有るものだけが見える。
    final inside = particleField.particles
        .map(
          (p) => Offset((p as dynamic).x as double, (p as dynamic).y as double),
        )
        .where((o) => o.dx < 190 && o.dy < 190)
        .toList();
    expect(inside, isNotEmpty);

    final image = await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      return boundary.toImage();
    });
    final data = (await tester.runAsync(
      () => image!.toByteData(format: ui.ImageByteFormat.rawRgba),
    ))!;
    int alphaAt(Offset o) {
      final x = o.dx.round(), y = o.dy.round();
      return data.getUint8((y * image!.width + x) * 4 + 3);
    }

    for (final o in inside) {
      expect(alphaAt(o), greaterThan(0), reason: '粒子 $o が、画面の同じ位置に出ていない');
    }
  });
}
