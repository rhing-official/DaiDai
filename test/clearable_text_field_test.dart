import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/widgets/clearable_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 切り取り・貼り付けのメニューは、UIスタイルを読むので、アプリと同じく`ProviderScope`で包む。
Widget _wrap(Widget child) => ProviderScope(
  overrides: [initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat)],
  child: MaterialApp(
    home: Scaffold(
      body: Center(child: SizedBox(width: 300, child: child)),
    ),
  ),
);

void main() {
  balanceTest();
  final clear = find.byIcon(Icons.close);

  testWidgets('フォーカスが有り、文字が有る時だけ×が出る', (tester) async {
    final controller = TextEditingController();
    await tester.pumpWidget(_wrap(ClearableTextField(controller: controller)));
    expect(clear, findsNothing); // 空・フォーカスなし

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(clear, findsNothing); // フォーカスは有るが、空

    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump();
    expect(clear, findsOneWidget);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    expect(clear, findsNothing); // フォーカスが外れた
  });

  testWidgets('×を押すと消え、onChangedが空で呼ばれ、フォーカスは残る', (tester) async {
    final controller = TextEditingController(text: 'hello');
    final changes = <String>[];
    await tester.pumpWidget(
      _wrap(ClearableTextField(controller: controller, onChanged: changes.add)),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.tap(clear);
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(changes, ['']);
    expect(clear, findsNothing);
    // フォーカスが残っているので、続けて入力できる。
    await tester.enterText(find.byType(TextField), 'x');
    await tester.pump();
    expect(controller.text, 'x');
    expect(clear, findsOneWidget);
  });

  testWidgets('複数行・読み取り専用・パスワード系・無効では出ない', (tester) async {
    for (final field in <Widget>[
      ClearableTextField(
        controller: TextEditingController(text: 'a'),
        maxLines: null,
      ),
      ClearableTextField(
        controller: TextEditingController(text: 'a'),
        maxLines: 3,
      ),
      ClearableTextField(
        controller: TextEditingController(text: 'a'),
        minLines: 2,
        maxLines: 4,
      ),
      ClearableTextField(
        controller: TextEditingController(text: 'a'),
        readOnly: true,
      ),
      ClearableTextField(
        controller: TextEditingController(text: 'a'),
        obscureText: true,
      ),
      ClearableTextField(
        controller: TextEditingController(text: 'a'),
        enabled: false,
      ),
    ]) {
      await tester.pumpWidget(_wrap(field));
      await tester.tap(find.byType(TextField), warnIfMissed: false);
      await tester.pump();
      expect(clear, findsNothing);
    }
  });

  testWidgets('既存のsuffixIconが有っても、両方出る', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ClearableTextField(
          controller: TextEditingController(text: 'a'),
          decoration: const InputDecoration(suffixIcon: Icon(Icons.search)),
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(clear, findsOneWidget);
    expect(find.byIcon(Icons.search), findsOneWidget);
  });

  testWidgets('controllerもfocusNodeも渡さなくても動く', (tester) async {
    await tester.pumpWidget(_wrap(const ClearableTextField()));
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump();
    expect(clear, findsOneWidget);
    await tester.tap(clear);
    await tester.pump();
    expect(find.text('abc'), findsNothing);
  });
}

void balanceTest() {
  final cases = <String, InputDecoration>{
    'outline16': const InputDecoration(
      border: OutlineInputBorder(),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    ),
    'outline標準': const InputDecoration(border: OutlineInputBorder()),
    'underline標準': const InputDecoration(),
    'filled12': const InputDecoration(
      filled: true,
      border: InputBorder.none,
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    ),
  };
  for (final entry in cases.entries) {
    testWidgets('×の右の余白は、文字の左の余白と同じ（${entry.key}）', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                child: ClearableTextField(
                  controller: TextEditingController(text: 'abc'),
                  decoration: entry.value,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.pump(); // 測って揃えた後の再構築
      final field = tester.getRect(find.byType(TextField));
      final icon = tester.getRect(find.byIcon(Icons.close));
      final text = tester.getTopLeft(find.byType(EditableText));
      // 左の余白が無い（下線だけの）入力欄では、×が端に付かないよう、ボタン内の余白5が下限。
      final left = text.dx - field.left;
      expect(field.right - icon.right, closeTo(left < 5 ? 5 : left, 1.0));
    });
  }
}
