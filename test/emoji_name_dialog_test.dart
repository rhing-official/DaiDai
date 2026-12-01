import 'package:daidai/features/chat/group_emoji_manage_popup.dart';
import 'package:daidai/l10n/strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  String initial,
  ValueChanged<String?> onClosed,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => onClosed(
              await showDialog<String>(
                context: context,
                builder: (_) => EmojiNameDialog(
                  strings: Strings.ja,
                  title: '追加',
                  initial: initial,
                ),
              ),
            ),
            child: const Text('開く'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('開く'));
  // 入力欄が最初からフォーカスを持つ（カーソルが点滅し続ける）ので、決まった時間だけ進める。
  await tester.pump(const Duration(milliseconds: 400));
}

FilledButton _save(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byType(FilledButton));

void main() {
  testWidgets('半角の英数字を打つと、保存が押せて、名前が返る', (tester) async {
    String? result;
    await _pump(tester, '', (v) => result = v);
    expect(_save(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'smile_01');
    await tester.pump();
    expect(_save(tester).onPressed, isNotNull);
    expect(find.text(Strings.ja.emojiNameInvalid), findsNothing);

    await tester.tap(find.byType(FilledButton));
    await tester.pump(const Duration(milliseconds: 400));
    expect(result, 'smile_01');
  });

  testWidgets('日本語の名前も保存できる', (tester) async {
    String? result;
    await _pump(tester, '', (v) => result = v);
    await tester.enterText(find.byType(TextField), 'えがお');
    await tester.pump();
    expect(_save(tester).onPressed, isNotNull);
    expect(find.text(Strings.ja.emojiNameInvalid), findsNothing);
    await tester.tap(find.byType(FilledButton));
    await tester.pump(const Duration(milliseconds: 400));
    expect(result, 'えがお');
  });

  testWidgets('使えない文字（空白・記号）は保存できず、理由が出る', (tester) async {
    await _pump(tester, '', (_) {});
    await tester.enterText(find.byType(TextField), 'え が お!');
    await tester.pump();
    expect(_save(tester).onPressed, isNull);
    expect(find.text(Strings.ja.emojiNameInvalid), findsOneWidget);
  });

  testWidgets('説明・エラーの文は、途切れずに全部出る', (tester) async {
    await _pump(tester, '', (_) {});
    await tester.enterText(find.byType(TextField), 'え が お!');
    await tester.pump();
    for (final text in [Strings.ja.emojiNameInvalid]) {
      final render = tester.renderObject<RenderParagraph>(find.text(text));
      expect(render.didExceedMaxLines, isFalse, reason: text);
    }
  });

  testWidgets('初期値が使える名前なら、最初から保存できる。×で消すと押せなくなる', (tester) async {
    await _pump(tester, 'image', (_) {});
    expect(_save(tester).onPressed, isNotNull);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(_save(tester).onPressed, isNull);
  });
}
