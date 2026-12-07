import 'dart:io';

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/widgets/app_text_context_menu.dart';
import 'package:daidai/widgets/clearable_text_field.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 切り取り・コピー・貼り付けのメニューは、UIスタイルごとの見た目にする（2026-12-08）。
/// 入力中の[ClearableTextField]は描き直しが続くので、`pumpAndSettle`は使えない。
Future<void> wait(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  for (final style in AppUiStyle.values) {
    testWidgets(
      '${style.name}: 独自の見た目のメニューが開き、全て選択できる',
      (tester) async {
        final controller = TextEditingController(text: 'abc');
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [initialAppUiStyleProvider.overrideWithValue(style)],
            child: MaterialApp(
              home: Scaffold(
                body: Center(child: ClearableTextField(controller: controller)),
              ),
            ),
          ),
        );
        if (defaultTargetPlatform == TargetPlatform.android) {
          await tester.longPress(find.byType(EditableText));
        } else {
          await tester.tap(
            find.byType(EditableText),
            buttons: kSecondaryButton,
          );
        }
        await wait(tester);
        expect(find.byType(AppTextSelectionToolbar), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Select all'));
        await wait(tester);
        expect(
          controller.selection,
          const TextSelection(baseOffset: 0, extentOffset: 3),
        );
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.linux,
        TargetPlatform.android,
      }),
    );
  }

  test('入力欄と選択できる文字は、全てメニューを指定している', () {
    final call = RegExp(
      r'(?<![A-Za-z_])(TextField|TextFormField|SelectableText)\(',
    );
    final missing = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final source = file.readAsStringSync();
      for (final m in call.allMatches(source)) {
        final lineStart = source.lastIndexOf('\n', m.start) + 1;
        if (source.substring(lineStart, m.start).trimLeft().startsWith('//')) {
          continue;
        }
        var depth = 0;
        var end = m.end - 1;
        for (; end < source.length; end++) {
          if (source[end] == '(') depth++;
          if (source[end] == ')' && --depth == 0) break;
        }
        if (!source.substring(m.start, end).contains('contextMenuBuilder')) {
          missing.add('${file.path}: ${m.group(0)} at ${m.start}');
        }
      }
    }
    expect(missing, isEmpty);
  });
}
