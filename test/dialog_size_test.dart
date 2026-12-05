import 'package:daidai/utils/dialog_size.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('compactは常に400以下', () {
    expect(dialogMaxWidth(const Size(1920, 1080), DialogSize.compact), 400);
    expect(dialogMaxWidth(const Size(360, 800), DialogSize.compact), 280);
  });

  test('formは広い画面ほど広がり、狭い画面では画面に収まる', () {
    expect(dialogMaxWidth(const Size(1920, 1080), DialogSize.form), 720);
    expect(dialogMaxWidth(const Size(800, 1200), DialogSize.form), 560);
    expect(dialogMaxWidth(const Size(360, 800), DialogSize.form), 280);
    expect(dialogMaxWidth(const Size(500, 800), DialogSize.form), 420);
  });

  test('wideは広い画面で960まで', () {
    expect(dialogMaxWidth(const Size(1920, 1080), DialogSize.wide), 960);
    expect(dialogMaxWidth(const Size(700, 900), DialogSize.wide), 620);
  });

  testWidgets('高さの丸めと2列判定', (tester) async {
    late BuildContext captured;
    tester.view.physicalSize = const Size(2000, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(2000, 400)),
        child: Builder(
          builder: (c) {
            captured = c;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(dialogIsLow(captured), isTrue);
    expect(dialogFitsTwoColumns(captured), isFalse);
    expect(dialogHeightFor(captured, 520), 304);
  });
}
