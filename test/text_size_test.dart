import 'package:daidai/providers/text_size_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('倍率は特小90%・小100%・中125%・大150%・特大175%', () {
    expect(AppTextSize.xsmall.scale, 0.9);
    expect(AppTextSize.xlarge.scale, 1.75);
    expect(AppTextSize.small.scale, 1.0);
    expect(AppTextSize.medium.scale, 1.25);
    expect(AppTextSize.large.scale, 1.5);
  });

  test('保存値が不明・未保存なら中になる', () {
    expect(AppTextSize.fromName(null), AppTextSize.medium);
    expect(AppTextSize.fromName('huge'), AppTextSize.medium);
    expect(AppTextSize.fromName('large'), AppTextSize.large);
    expect(AppTextSize.fromName('xlarge'), AppTextSize.xlarge);
  });

  testWidgets('段階を変えると、今の倍率が約0.35秒で動き、アニメーションの設定は見ない', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(animatedTextScaleProvider, (_, _) {});
    expect(container.read(animatedTextScaleProvider), 1.0);
    container.read(appTextSizeProvider.notifier).setSize(AppTextSize.xlarge);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final mid = container.read(animatedTextScaleProvider);
    expect(mid, greaterThan(1.0));
    expect(mid, lessThan(1.75));
    await tester.pump(const Duration(milliseconds: 500));
    expect(container.read(animatedTextScaleProvider), 1.75);
  });

  testWidgets('バーに触れている間は倍率が動かず、離すと新しい倍率へ動く', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(animatedTextScaleProvider, (_, _) {});
    container.read(textSizeHoldProvider.notifier).set(true);
    container.read(appTextSizeProvider.notifier).setSize(AppTextSize.xlarge);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(container.read(animatedTextScaleProvider), 1.0);
    container.read(appTextSizeProvider.notifier).setSize(AppTextSize.large);
    await tester.pump(const Duration(milliseconds: 500));
    expect(container.read(animatedTextScaleProvider), 1.0);
    container.read(textSizeHoldProvider.notifier).set(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final mid = container.read(animatedTextScaleProvider);
    expect(mid, greaterThan(1.0));
    expect(mid, lessThan(1.5));
    await tester.pump(const Duration(milliseconds: 500));
    expect(container.read(animatedTextScaleProvider), 1.5);
  });

  test('選んだフォントサイズは端末に保存され、次回の起動で復元される', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(appTextSizeProvider), AppTextSize.small);
    await container
        .read(appTextSizeProvider.notifier)
        .setSize(AppTextSize.large);
    expect(container.read(appTextSizeProvider), AppTextSize.large);
    expect(await loadInitialAppTextSize(), AppTextSize.large);
  });
}
