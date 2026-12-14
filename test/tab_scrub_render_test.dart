import 'dart:io';
import 'dart:ui' as ui;

import 'package:daidai/models/slide_transition_style.dart';
import 'package:daidai/theme/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// ホームのタブの、指に追従する層の組み立て（下の層＋現れる層）を、画面遷移の種類ごとに描いて、
/// 進み具合に対して、現れる層が連続して増えることを、画素で測る（2026-12-13）。
const _size = Size(300, 400);
final _key = GlobalKey();

Widget _layers(Animation<double> progress) => MaterialApp(
  home: Center(
    child: RepaintBoundary(
      key: _key,
      child: SizedBox.fromSize(
        size: _size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Colors.red),
            buildDialogTransition(
              progress,
              const ColoredBox(color: Colors.blue),
              fitContent: false,
            ),
          ],
        ),
      ),
    ),
  ),
);

Future<double> _blueShare(WidgetTester tester) async {
  final boundary =
      _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    var blue = 0;
    var total = 0;
    for (var i = 0; i < data.lengthInBytes; i += 4 * 7) {
      total++;
      if (data.getUint8(i + 2) > data.getUint8(i) + 60) blue++;
    }
    return blue / total;
  }))!;
}

void main() {
  tearDown(() => activeSlideTransitionStyle = SlideTransitionStyle.pop);

  for (final style in SlideTransitionStyle.values) {
    testWidgets('$style: 進み具合を0から1へ動かすと、現れる層が、途切れず増えて全面になる', (tester) async {
      activeSlideTransitionStyle = style;
      final progress = AnimationController(
        vsync: const TestVSync(),
        animationBehavior: AnimationBehavior.preserve,
      );
      addTearDown(progress.dispose);
      await tester.pumpWidget(_layers(progress));
      final shares = <double>[];
      for (var i = 0; i <= 10; i++) {
        progress.value = i / 10;
        await tester.pump();
        shares.add(await _blueShare(tester));
      }
      if (Platform.environment.containsKey('TAB_SCRUB_DUMP')) {
        // ignore: avoid_print
        print('$style: ${shares.map((v) => v.toStringAsFixed(2)).join(' ')}');
      }
      // 0で、現れる層はほぼ見えず、1で全面。
      expect(shares.first, lessThan(0.05), reason: '進み具合0');
      expect(shares.last, greaterThan(0.95), reason: '進み具合1');
      // 引き返さない（戻ると減る向きは、同じ式の逆）。
      for (var i = 1; i < shares.length; i++) {
        expect(
          shares[i],
          greaterThanOrEqualTo(shares[i - 1] - 0.02),
          reason: '$i',
        );
      }
    });
  }

  // タップで、番号が減る向きに切り替える時は、今の画面が退く（2026-12-14）。再生中の動きの
  // 逆再生（`ReverseAnimation`）で、全面から、途切れず減って、無くなる。
  for (final style in SlideTransitionStyle.values) {
    testWidgets('$style: 退く向きは、全面から、途切れず減って無くなる', (tester) async {
      activeSlideTransitionStyle = style;
      final controller = AnimationController(
        vsync: const TestVSync(),
        animationBehavior: AnimationBehavior.preserve,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(_layers(ReverseAnimation(controller)));
      // 再生する側の値を0から1へ。退く側は、全面から無くなる（状態は「逆向き」になる）。
      final shares = <double>[];
      for (var i = 0; i <= 10; i++) {
        controller.value = i / 10;
        await tester.pump();
        shares.add(await _blueShare(tester));
      }
      expect(shares.first, greaterThan(0.95), reason: '始め');
      expect(shares.last, lessThan(0.05), reason: '終わり');
      for (var i = 1; i < shares.length; i++) {
        expect(
          shares[i],
          lessThanOrEqualTo(shares[i - 1] + 0.02),
          reason: '$i',
        );
      }
    });
  }
}
