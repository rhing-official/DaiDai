import 'package:daidai/widgets/ios_home_indicator_inset.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<double> _inset(WidgetTester tester, double bottom) async {
  late double result;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        padding: EdgeInsets.only(bottom: bottom),
        viewPadding: EdgeInsets.only(bottom: bottom),
      ),
      child: IosHomeIndicatorInset(
        child: Builder(
          builder: (context) {
            result = MediaQuery.paddingOf(context).bottom;
            return const SizedBox();
          },
        ),
      ),
    ),
  );
  return result;
}

void main() {
  testWidgets('iOSは下の余白を詰める', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(await _inset(tester, 34), kIosBottomInset);
    expect(await _inset(tester, 20), kIosBottomInset);
    expect(await _inset(tester, 0), 0);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Androidは変えない', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(await _inset(tester, 34), 34);
    debugDefaultTargetPlatformOverride = null;
  });
}
