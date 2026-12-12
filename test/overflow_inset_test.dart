import 'package:daidai/widgets/overflow_inset.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// 配置を変えずに、切り抜く親の矩形だけを広げる（2026-12-12、揺らぎのラベルが、Web・iOSの
/// `PointerInterceptor`に切られない為）。
void main() {
  testWidgets('本体の位置と大きさは、余白を足しても変わらない', (tester) async {
    const bodyKey = Key('body');
    Widget app(bool inset) => Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.bottomLeft,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: inset
              ? OverflowInset(
                  inset: 40,
                  child: ClipRect(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: const SizedBox(
                        key: bodyKey,
                        width: 200,
                        height: 56,
                      ),
                    ),
                  ),
                )
              : const SizedBox(key: bodyKey, width: 200, height: 56),
        ),
      ),
    );
    await tester.pumpWidget(app(false));
    final plain = tester.getRect(find.byKey(bodyKey));
    await tester.pumpWidget(app(true));
    expect(tester.getRect(find.byKey(bodyKey)), plain);
    // 切り抜く親（`ClipRect`）の矩形は、余白の分だけ、本体より広い。
    final clip = tester.getRect(find.byType(ClipRect));
    expect(clip, plain.inflate(40));
  });
}
