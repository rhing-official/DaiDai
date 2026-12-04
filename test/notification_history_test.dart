import 'package:daidai/utils/notification_history.dart';
import 'package:flutter_test/flutter_test.dart';

NotificationHistoryEntry _e(String text, {String? id, bool self = false}) =>
    NotificationHistoryEntry(
      name: '新',
      text: text,
      sentAtMs: 1,
      messageId: id,
      isSelf: self,
    );

void main() {
  test('末尾に足し、上限を超えた古い分を捨てる', () {
    var list = <NotificationHistoryEntry>[];
    for (var i = 0; i < 10; i++) {
      list = appendNotificationHistory(list, _e('m$i', id: 'id$i'));
    }
    expect(list.length, kNotificationHistoryMax);
    expect(list.first.text, 'm5');
    expect(list.last.text, 'm9');
  });

  test('画像のURLも保存して読み戻せる', () {
    final back = decodeNotificationHistory(
      encodeNotificationHistory([
        const NotificationHistoryEntry(
          name: '新',
          text: '[ぺったん]',
          sentAtMs: 1,
          imageUrl: 'https://example.com/a.png',
        ),
      ]),
    );
    expect(back.single.imageUrl, 'https://example.com/a.png');
  });

  test('同じメッセージidは二重に足さない', () {
    final list = appendNotificationHistory([
      _e('a', id: 'x'),
    ], _e('a', id: 'x'));
    expect(list.length, 1);
  });

  test('保存して読み戻せる。壊れた文字列は空になる', () {
    final list = [_e('こんにちは😀', id: 'x'), _e('返信', self: true)];
    final back = decodeNotificationHistory(encodeNotificationHistory(list));
    expect(back.map((e) => e.text), ['こんにちは😀', '返信']);
    expect(back.last.isSelf, isTrue);
    expect(decodeNotificationHistory('{broken'), isEmpty);
    expect(decodeNotificationHistory(null), isEmpty);
  });

  test('送信取消の分だけ外す', () {
    final list = removeNotificationHistoryMessage([
      _e('a', id: '1'),
      _e('b', id: '2'),
    ], '1');
    expect(list.map((e) => e.text), ['b']);
  });

  test('会話の通知idは安定していて、会話ごとに違う', () {
    expect(
      conversationNotificationId('room:a:b'),
      conversationNotificationId('room:a:b'),
    );
    expect(
      conversationNotificationId('room:a:b'),
      isNot(conversationNotificationId('room:a:c')),
    );
    expect(conversationNotificationId('room:a:b'), isNonNegative);
  });
}
