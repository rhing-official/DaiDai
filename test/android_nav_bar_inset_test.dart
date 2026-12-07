import 'package:daidai/widgets/android_nav_bar_inset.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<(double, double)> measure(
    WidgetTester tester, {
    required EdgeInsets gestures,
    double keyboard = 0,
  }) async {
    late MediaQueryData inner;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(
            size: const Size(800, 600),
            viewPadding: const EdgeInsets.only(bottom: 48),
            viewInsets: EdgeInsets.only(bottom: keyboard),
            systemGestureInsets: gestures,
          ),
          child: AndroidNavBarInset(
            child: Builder(
              builder: (context) {
                inner = MediaQuery.of(context);
                return const SizedBox.expand(key: Key('body'));
              },
            ),
          ),
        ),
      ),
    );
    return (
      tester.getSize(find.byKey(const Key('body'))).height,
      inner.viewInsets.bottom,
    );
  }

  testWidgets('3ボタンは下を空け、ジェスチャーは空けない', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(await measure(tester, gestures: EdgeInsets.zero), (552, 0));
    expect(await measure(tester, gestures: EdgeInsets.zero, keyboard: 300), (
      552,
      252,
    ));
    expect(
      await measure(
        tester,
        gestures: const EdgeInsets.symmetric(horizontal: 30),
      ),
      (600, 0),
    );
    debugDefaultTargetPlatformOverride = null;
  });
}
