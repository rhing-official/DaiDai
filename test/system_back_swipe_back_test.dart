import 'package:daidai/widgets/interactive_swipe_back.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Androidのシステムの戻る（3ボタンの戻る）が、右スワイプで戻ると同じ処理になることの検証
/// （2026-12-10）。`handlePopRoute`は、システムの戻るをアプリへ送る。
Widget _app({
  required VoidCallback onBack,
  bool Function()? consumeBack,
  bool handleSystemBack = true,
}) => MaterialApp.router(
  routerConfig: GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: InteractiveSwipeBackTransition(
            onBack: onBack,
            consumeBack: consumeBack,
            handleSystemBack: handleSystemBack,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    ],
  ),
);

void main() {
  testWidgets('システムの戻るで、onBackが1回だけ呼ばれる', (tester) async {
    var backed = 0;
    await tester.pumpWidget(_app(onBack: () => backed++));
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(backed, 1);
  });

  testWidgets('consumeBackが真の間は、onBackを呼ばない', (tester) async {
    var backed = 0;
    await tester.pumpWidget(
      _app(onBack: () => backed++, consumeBack: () => true),
    );
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(backed, 0);
  });

  testWidgets('上にダイアログが有る時は、ダイアログだけが閉じる', (tester) async {
    var backed = 0;
    await tester.pumpWidget(_app(onBack: () => backed++));
    final context = tester.element(find.byType(Scaffold));
    showDialog<void>(
      context: context,
      builder: (_) => const AlertDialog(content: Text('dialog')),
    );
    await tester.pumpAndSettle();
    expect(find.text('dialog'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('dialog'), findsNothing);
    expect(backed, 0);
  });

  testWidgets('handleSystemBackが偽なら、受けない', (tester) async {
    var backed = 0;
    await tester.pumpWidget(
      _app(onBack: () => backed++, handleSystemBack: false),
    );
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(backed, 0);
  });
}
