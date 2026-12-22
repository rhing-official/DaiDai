import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:daidai/features/call/call_hand_raise.dart';
import 'package:daidai/models/group_call.dart';
import 'package:flutter_test/flutter_test.dart';

Timestamp _at(int sec) => Timestamp.fromMillisecondsSinceEpoch(sec * 1000);

void main() {
  group('手を挙げた人の並び', () {
    test('挙げた順に先頭へ寄り、挙げていない人は元の順のまま続く', () {
      final items = <(String, Timestamp?)>[
        ('a', null),
        ('b', _at(30)),
        ('c', null),
        ('d', _at(10)),
        ('e', _at(20)),
      ];
      final ordered = orderByRaisedHand(items, raisedAt: (e) => e.$2);
      expect([for (final e in ordered) e.$1], ['d', 'e', 'b', 'a', 'c']);
    });

    test('誰も挙げていなければ、並びは変わらない', () {
      final items = <(String, Timestamp?)>[('a', null), ('b', null)];
      final ordered = orderByRaisedHand(items, raisedAt: (e) => e.$2);
      expect([for (final e in ordered) e.$1], ['a', 'b']);
    });

    test('同じ時刻なら、元の順を保つ', () {
      final items = <(String, Timestamp?)>[('a', _at(5)), ('b', _at(5))];
      final ordered = orderByRaisedHand(items, raisedAt: (e) => e.$2);
      expect([for (final e in ordered) e.$1], ['a', 'b']);
    });
  });

  group('新しいリアクションの判定', () {
    final now = DateTime.fromMillisecondsSinceEpoch(100 * 1000);

    test('時刻が変わり、10秒以内なら新しい', () {
      expect(
        isNewReaction(before: _at(80), current: _at(95), now: now),
        isTrue,
      );
      expect(isNewReaction(before: null, current: _at(95), now: now), isTrue);
    });

    test('時刻が同じ、または無ければ新しくない', () {
      expect(
        isNewReaction(before: _at(95), current: _at(95), now: now),
        isFalse,
      );
      expect(isNewReaction(before: null, current: null, now: now), isFalse);
    });

    test('古いリアクションは、通話に入った直後でも出さない', () {
      expect(isNewReaction(before: null, current: _at(60), now: now), isFalse);
    });
  });

  group('参加者の手とリアクション', () {
    test('古い参加者のデータは、手もリアクションも無しとして読む', () {
      final p = CallParticipant.fromJson('u1', {'rhingSeed': 'a'});
      expect(p.handRaisedAt, isNull);
      expect(p.reactionEmoji, isNull);
      expect(p.reactionAt, isNull);
    });

    test('手の時刻とリアクションを読む', () {
      final p = CallParticipant.fromJson('u1', {
        'rhingSeed': 'a',
        'handRaisedAt': _at(7),
        'reactionEmoji': '🎉',
        'reactionAt': _at(9),
      });
      expect(p.handRaisedAt, _at(7));
      expect(p.reactionEmoji, '🎉');
      expect(p.reactionAt, _at(9));
    });
  });

  test('送れるリアクションは固定の数種類で、重複しない', () {
    expect(kCallReactions.toSet().length, kCallReactions.length);
    expect(kCallReactions, isNotEmpty);
  });
}
