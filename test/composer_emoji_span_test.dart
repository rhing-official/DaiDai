import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/widgets/ime_highlight_controller.dart';

void main() {
  testWidgets('入力欄の:名前:は画像になり、文字数は本文と同じ', (tester) async {
    final c = ImeHighlightController()
      ..customEmojis = {'ねこ': 'groupEmojis/g/a.webp'};
    c.text = 'あ:ねこ:い :ない:';
    late TextSpan span;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              span = c.buildTextSpan(
                context: context,
                withComposing: false,
              );
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    final widgets = <WidgetSpan>[];
    span.visitChildren((s) {
      if (s is WidgetSpan) widgets.add(s);
      return true;
    });
    expect(widgets.length, 1);
    // WidgetSpanは1文字として数える。全体の文字数が本文と一致する。
    final buffer = StringBuffer();
    span.computeToPlainText(buffer, includePlaceholders: true);
    expect(buffer.length, c.text.length);
  });
}
