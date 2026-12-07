import 'package:daidai/features/chat/new_message_peek.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('名前と本文を出し、押すと呼び、下へ払うと消える', (tester) async {
    var tapped = 0;
    var dismissed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: dismissed
                  ? const SizedBox.shrink()
                  : NewMessagePeek(
                      messageId: 'm1',
                      avatar: const Icon(Icons.person),
                      name: 'Shinta',
                      body: 'そう\nどうやって',
                      surface: (child) => Material(child: child),
                      onTap: () => tapped++,
                      onDismiss: () => setState(() => dismissed = true),
                    ),
            ),
          ),
        ),
      ),
    );
    final text = find.textContaining('Shinta：そう どうやって', findRichText: true);
    expect(text, findsOneWidget);
    await tester.tap(text);
    expect(tapped, 1);
    await tester.drag(text, const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(dismissed, isTrue);
  });
}
