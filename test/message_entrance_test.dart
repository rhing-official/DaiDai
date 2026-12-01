import 'package:daidai/features/chat/message_entrance.dart';
import 'package:daidai/models/slide_transition_style.dart';
import 'package:daidai/theme/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

({String id, DateTime? sentAt}) m(String id, int minute) =>
    (id: id, sentAt: DateTime(2026, 12, 1, 12, minute));

void main() {
  group('detectNewMessages', () {
    test('最初の表示は、全て既知にして、新着は無し', () {
      final r = detectNewMessages(
        known: null,
        newest: null,
        messages: [m('b', 2), m('a', 1)],
      );
      expect(r.fresh, isEmpty);
      expect(r.known, {'a', 'b'});
      expect(r.newest, DateTime(2026, 12, 1, 12, 2));
    });

    test('新しい側の未知のidだけが新着。既知は新着にならない', () {
      final r = detectNewMessages(
        known: {'a', 'b'},
        newest: DateTime(2026, 12, 1, 12, 2),
        messages: [m('c', 3), m('b', 2), m('a', 1)],
      );
      expect(r.fresh, ['c']);
      expect(r.known, {'a', 'b', 'c'});
      expect(r.newest, DateTime(2026, 12, 1, 12, 3));
    });

    test('過去ログの読み込みで増えた古い側は、新着にしない', () {
      final r = detectNewMessages(
        known: {'b'},
        newest: DateTime(2026, 12, 1, 12, 2),
        messages: [m('b', 2), m('old', 0)],
      );
      expect(r.fresh, isEmpty);
      expect(r.known, {'b', 'old'});
    });

    test('送信時刻がまだ無いもの（確定前）は、新着にする', () {
      final r = detectNewMessages(
        known: {'a'},
        newest: DateTime(2026, 12, 1, 12, 1),
        messages: [(id: 'pending', sentAt: null), m('a', 1)],
      );
      expect(r.fresh, ['pending']);
    });

    test('同じ内容で2回呼んでも、2回目は新着が無い', () {
      final first = detectNewMessages(
        known: {'a'},
        newest: DateTime(2026, 12, 1, 12, 1),
        messages: [m('b', 2), m('a', 1)],
      );
      final second = detectNewMessages(
        known: first.known,
        newest: first.newest,
        messages: [m('b', 2), m('a', 1)],
      );
      expect(second.fresh, isEmpty);
    });
  });

  group('MessageEntrance', () {
    Future<void> pumpEntrance(
      WidgetTester tester, {
      required bool play,
      required bool fromRight,
      VoidCallback? onDone,
    }) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: MessageEntrance(
              play: play,
              fromRight: fromRight,
              onDone: onDone,
              child: const SizedBox(key: Key('bubble'), width: 100, height: 40),
            ),
          ),
        ),
      ),
    );

    for (final style in SlideTransitionStyle.values) {
      testWidgets('$style: 動き終わると原位置・不透明・等倍になり、完了を通知する', (tester) async {
        final saved = activeSlideTransitionStyle;
        activeSlideTransitionStyle = style;
        addTearDown(() => activeSlideTransitionStyle = saved);
        var done = 0;
        await pumpEntrance(
          tester,
          play: true,
          fromRight: true,
          onDone: () => done++,
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(done, 0);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(done, 1);
        final rect = tester.getRect(find.byKey(const Key('bubble')));
        expect(rect.left, closeTo(0, 0.01));
        expect(rect.width, closeTo(100, 0.01));
        expect(rect.height, closeTo(40, 0.01));
      });
    }

    testWidgets('play: false は、動かず包まない', (tester) async {
      var done = 0;
      await pumpEntrance(
        tester,
        play: false,
        fromRight: false,
        onDone: () => done++,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(done, 0);
      expect(find.byType(RepaintBoundary), findsWidgets);
      expect(
        find.descendant(
          of: find.byType(MessageEntrance),
          matching: find.byType(AnimatedBuilder),
        ),
        findsNothing,
      );
    });

    testWidgets('スライドは、動き始めに、向きの側へずれている', (tester) async {
      final saved = activeSlideTransitionStyle;
      activeSlideTransitionStyle = SlideTransitionStyle.slide;
      addTearDown(() => activeSlideTransitionStyle = saved);
      await pumpEntrance(tester, play: true, fromRight: true);
      await tester.pump(const Duration(milliseconds: 20));
      expect(
        tester.getRect(find.byKey(const Key('bubble'))).left,
        greaterThan(0),
      );
      await tester.pump(const Duration(seconds: 1));
      await pumpEntrance(tester, play: true, fromRight: false);
      await tester.pump(const Duration(seconds: 1));
    });
  });
}
