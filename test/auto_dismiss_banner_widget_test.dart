import 'package:daidai/utils/auto_dismiss_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late OverlayState overlay;

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            overlay = Overlay.of(context);
            return const SizedBox.expand();
          },
        ),
      ),
    );
  }

  tearDown(() => successBannersEnabled = true);

  testWidgets('呼び出し元がTimerを取り消しても、失敗は4秒で消える', (tester) async {
    await pump(tester);
    showAutoDismissBannerIn(overlay, message: 'x').cancel();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('x'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('x'), findsNothing);
  });

  testWidgets('成功は2秒で消え、設定がオフなら出ない', (tester) async {
    await pump(tester);
    showAutoDismissBannerIn(overlay, message: 'ok', kind: BannerKind.success);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1900));
    expect(find.text('ok'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('ok'), findsNothing);

    successBannersEnabled = false;
    showAutoDismissBannerIn(overlay, message: 'ok', kind: BannerKind.success);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('ok'), findsNothing);
  });

  testWidgets('上へ払うと消える', (tester) async {
    await pump(tester);
    showAutoDismissBannerIn(overlay, message: 'swipe');
    await tester.pump();
    await tester.fling(find.text('swipe'), const Offset(0, -200), 1000);
    await tester.pumpAndSettle();
    expect(find.text('swipe'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });
}
