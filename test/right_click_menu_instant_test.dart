import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/models/slide_transition_style.dart';
import 'package:daidai/theme/motion.dart';
import 'package:daidai/widgets/transitioned_overlay.dart';

/// 右クリックのメニューは、出現の動き無しで開く（2026-12-14）。動き中は、項目が拡大・半透明で、
/// 押したままなぞってもポインターが指の形にならなかった（ポップで約0.2秒）。
Future<String> _cursorAt(
  WidgetTester tester, {
  required bool instant,
  required int ms,
}) async {
  activeSlideTransitionStyle = SlideTransitionStyle.pop;
  late BuildContext ctx;
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (c) {
            ctx = c;
            return Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) {
                if (e.buttons != kSecondaryButton) return;
                showTransitionedOverlayHandle(
                  Overlay.of(ctx),
                  transitionBuilder: instant ? (a, child) => child : null,
                  builder: (_, _) => Stack(
                    children: [
                      Positioned(
                        left: e.position.dx,
                        top: e.position.dy,
                        width: 160,
                        child: Column(
                          children: [
                            for (var i = 0; i < 3; i++)
                              MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {},
                                  child: const SizedBox(
                                    height: 48,
                                    width: double.infinity,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
              child: const SizedBox.expand(),
            );
          },
        ),
      ),
    ),
  );
  final gesture = await tester.startGesture(
    const Offset(100, 100),
    kind: PointerDeviceKind.mouse,
    buttons: kSecondaryButton,
  );
  await gesture.moveTo(const Offset(112, 130));
  await tester.pump(Duration(milliseconds: ms));
  final cursor = RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(
    1,
  );
  await gesture.up();
  await tester.pumpAndSettle();
  return cursor == SystemMouseCursors.click ? 'click' : 'arrow';
}

void main() {
  testWidgets('動き無しで開くと、最初のフレームから指の形になる', (tester) async {
    expect(await _cursorAt(tester, instant: true, ms: 0), 'click');
  });

  testWidgets('動き有りだと、出現の間は指の形にならない（動きを付けない理由）', (tester) async {
    expect(await _cursorAt(tester, instant: false, ms: 0), 'arrow');
  });

  test('吹き出しの右クリックは、動き無しで開く', () {
    final src = File('lib/features/chat/chat_screen.dart').readAsStringSync();
    final s = src.indexOf('void _onPointerDown(BuildContext context');
    final e = src.indexOf('void _onPointerMove', s);
    expect(src.substring(s, e), contains('instant: true'));
    expect(src, contains('transitionBuilder: instant'));
    expect(src, contains('immediate || _overlayInstant'));
  });
}
