import 'package:daidai/widgets/clearable_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// メニューの指定が無い入力欄にも、標準の貼り付けメニューが有る（2026-12-08）。
void main() {
  testWidgets('指定が無ければ、TextFieldの標準のメニューを持つ', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ClearableTextField())),
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.contextMenuBuilder, isNotNull);
  });
}
