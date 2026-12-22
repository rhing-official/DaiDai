import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:daidai/features/board/boards_popup.dart';
import 'package:daidai/l10n/board_strings.dart';
import 'package:daidai/models/board.dart';
import 'package:flutter_test/flutter_test.dart';

BoardCard _card(Map<String, dynamic> extra) => BoardCard.fromJson('c1', 'b1', {
  'columnId': 'todo',
  'title': '見積もり',
  'order': 1,
  'createdBy': 'u1',
  'createdAt': Timestamp.fromMillisecondsSinceEpoch(0),
  ...extra,
});

void main() {
  group('BoardCard の期限と完了', () {
    test('古いカードは、期限なし・未完了として読む', () {
      final card = _card({});
      expect(card.dueAt, isNull);
      expect(card.done, isFalse);
      expect(card.dueNotifiedFor, isNull);
    });

    test('期限と完了を書き出し、読み戻せる', () {
      final due = Timestamp.fromDate(DateTime(2026, 12, 25, 17));
      final card = _card({'dueAt': due, 'done': true});
      expect(card.dueAt, due);
      expect(card.done, isTrue);
      final json = card.toJson();
      expect(json['dueAt'], due);
      expect(json['done'], isTrue);
    });

    test('通知済みの印は、クライアントから書き出さない', () {
      final card = _card({
        'dueNotifiedFor': Timestamp.fromDate(DateTime(2026, 12, 25)),
      });
      expect(card.dueNotifiedFor, isNotNull);
      expect(card.toJson().containsKey('dueNotifiedFor'), isFalse);
    });
  });

  group('BoardCard の担当者', () {
    test('古いカードは、担当者なしとして読む', () {
      expect(_card({}).assigneeIds, isEmpty);
    });

    test('担当者を書き出し、読み戻せる。文字列でない値は無視する', () {
      final card = _card({
        'assigneeIds': ['u1', 3, 'u2'],
      });
      expect(card.assigneeIds, ['u1', 'u2']);
      expect(card.toJson()['assigneeIds'], ['u1', 'u2']);
    });

    test('変えた本人の印は、モデルから書き出さない', () {
      final card = _card({
        'assigneeIds': ['u1'],
        'assignedBy': 'u1',
      });
      expect(card.toJson().containsKey('assignedBy'), isFalse);
    });
  });

  group('期限切れの判定', () {
    final now = DateTime(2026, 12, 25, 12);

    test('期限を過ぎて未完了なら期限切れ', () {
      final card = _card({
        'dueAt': Timestamp.fromDate(DateTime(2026, 12, 25, 9)),
      });
      expect(isCardOverdue(card, now), isTrue);
    });

    test('完了していれば、過ぎていても期限切れではない', () {
      final card = _card({
        'dueAt': Timestamp.fromDate(DateTime(2026, 12, 25, 9)),
        'done': true,
      });
      expect(isCardOverdue(card, now), isFalse);
    });

    test('期限が先、または無ければ期限切れではない', () {
      final future = _card({
        'dueAt': Timestamp.fromDate(DateTime(2026, 12, 26)),
      });
      expect(isCardOverdue(future, now), isFalse);
      expect(isCardOverdue(_card({}), now), isFalse);
    });
  });

  group('期限の文言', () {
    final due = DateTime(2026, 12, 5, 7, 3);

    test('日本語は月日、英語とフランス語は日月の順で出す', () {
      expect(BoardStrings.japanese.dueLabel(due), '期限 12/5 07:03');
      expect(BoardStrings.english.dueLabel(due), 'Due 5/12 07:03');
      expect(BoardStrings.french.dueLabel(due), 'Échéance 5/12 07:03');
    });
  });
}
