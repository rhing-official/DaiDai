import 'package:daidai/features/chat/keyboard_dismiss_tap_area.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// 縦画面で、メッセージ一覧の短いタップだけがキーボード（入力欄のフォーカス）を閉じることの確認。
final _focus = FocusNode();
var _childTaps = 0;

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(400, 800),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  _childTaps = 0;
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: KeyboardDismissTapArea(
                focusNode: _focus,
                child: ListView(
                  physics: const ClampingScrollPhysics(),
                  children: [
                    GestureDetector(
                      onLongPress: () {},
                      child: const SizedBox(height: 60, child: Text('bubble')),
                    ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _childTaps++,
                      child: const SizedBox(height: 60, child: Text('link')),
                    ),
                    for (var i = 0; i < 40; i++)
                      SizedBox(height: 60, child: Text('row $i')),
                  ],
                ),
              ),
            ),
            TextField(focusNode: _focus),
          ],
        ),
      ),
    ),
  );
  _focus.requestFocus();
  await tester.pump();
  expect(_focus.hasFocus, isTrue);
}

void main() {
  testWidgets('余白の短いタップで閉じる', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('row 2'));
    await tester.pump();
    expect(_focus.hasFocus, isFalse);
  });

  testWidgets('長押しだけを持つ吹き出しの短いタップで閉じる', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('bubble'));
    await tester.pump();
    expect(_focus.hasFocus, isFalse);
  });

  testWidgets('タップを持つ子は、操作だけして閉じない', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('link'));
    await tester.pump();
    expect(_childTaps, 1);
    expect(_focus.hasFocus, isTrue);
  });

  testWidgets('スクロールでは閉じない', (tester) async {
    await _pump(tester);
    await tester.drag(find.text('row 5'), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(_focus.hasFocus, isTrue);
  });

  testWidgets('標準ならタップになる12pxの移動でも閉じない', (tester) async {
    await _pump(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('row 2')),
    );
    await gesture.moveBy(const Offset(0, -12));
    await gesture.moveBy(const Offset(0, 12));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(_focus.hasFocus, isTrue);
  });

  testWidgets('300msを超える押し続けでは閉じない', (tester) async {
    await _pump(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('row 2')),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await gesture.up(timeStamp: const Duration(milliseconds: 400));
    await tester.pump();
    expect(_focus.hasFocus, isTrue);
  });

  testWidgets('流れているスクロールを止めるタップでは閉じない', (tester) async {
    await _pump(tester);
    await tester.fling(find.text('row 5'), const Offset(0, -300), 2000);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.tapAt(const Offset(200, 300));
    await tester.pumpAndSettle();
    expect(_focus.hasFocus, isTrue);

    // 止まった後のタップでは閉じる。
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tapAt(const Offset(200, 300));
    await tester.pump();
    expect(_focus.hasFocus, isFalse);
  });

  testWidgets('2本指では閉じない', (tester) async {
    await _pump(tester);
    final first = await tester.startGesture(const Offset(200, 300));
    final second = await tester.startGesture(const Offset(250, 350));
    await second.up();
    await first.up();
    await tester.pump();
    expect(_focus.hasFocus, isTrue);
  });

  testWidgets('横画面では閉じない', (tester) async {
    await _pump(tester, size: const Size(800, 400));
    await tester.tap(find.text('row 0'), warnIfMissed: false);
    await tester.pump();
    expect(_focus.hasFocus, isTrue);
  });

  testWidgets('コンピューターは、縦長でも標準の動きのまま（クリックで閉じる）', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('row 2'), kind: PointerDeviceKind.mouse);
    await tester.pump();
    expect(_focus.hasFocus, isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
}
