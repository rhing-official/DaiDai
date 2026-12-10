import 'package:daidai/widgets/slide_drilldown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 設定の縦画面の上の余白は、外側の`Padding`でなく、スクロールの先頭の余白として取る（2026-12-10）。
// 余白を自分で取らない階層（居住地・お便りなど）は、上へ張り付かないよう、外側で余白を取る。
void main() {
  Future<void> pump(WidgetTester tester, {required bool aware}) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SlideDrilldownStack(
              topInset: 56,
              base: const SizedBox.expand(),
              layers: [
                DrilldownLayer(
                  key: 'a',
                  insetAware: aware,
                  onBack: () {},
                  child: Builder(
                    builder: (c) => ListView(
                      padding: aware
                          ? withTopInset(c, EdgeInsets.zero)
                          : EdgeInsets.zero,
                      children: const [SizedBox(height: 60, child: Text('先頭'))],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('余白を自分で取る階層は、先頭の余白として取る', (tester) async {
    await pump(tester, aware: true);
    expect(tester.getTopLeft(find.text('先頭')).dy, greaterThanOrEqualTo(56));
    // スクロールの領域は、上端から始まる（滲みを上端近くから掛ける為）。
    expect(tester.getTopLeft(find.byType(ListView)).dy, 0);
  });

  testWidgets('余白を自分で取らない階層は、外側で余白を取る', (tester) async {
    await pump(tester, aware: false);
    expect(tester.getTopLeft(find.byType(ListView)).dy, 56);
  });
}
