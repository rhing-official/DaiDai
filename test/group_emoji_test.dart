import 'package:daidai/models/group_emoji.dart';
import 'package:daidai/models/message.dart';
import 'package:daidai/widgets/linkified_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('名前の検証（2〜32文字の文字・数字・_、日本語も可）', () {
    for (final ok in [
      'ab',
      'smile_01',
      'A' * 32,
      'えがお',
      'ぺったん',
      'ニコニコ_2',
      '笑顔',
    ]) {
      expect(isValidEmojiName(ok), isTrue, reason: ok);
    }
    for (final ng in [
      'a',
      'A' * 33,
      'a b',
      'a-b',
      'あ',
      '笑 顔',
      '笑・顔',
      ':ab:',
      '',
    ]) {
      expect(isValidEmojiName(ng), isFalse, reason: ng);
    }
  });

  test('枠は、極みの人がいれば50、いなければ20', () {
    expect(emojiSlotLimit(anyMemberKiwami: false), 20);
    expect(emojiSlotLimit(anyMemberKiwami: true), 50);
  });

  test('本文の:名前:から、この広場の絵文字だけを写しにする（大文字小文字は区別しない）', () {
    final map = collectCustomEmojis('やった :Smile: と :nope: と :smile:', {
      'smile': 'groupEmojis/g/a.webp',
    });
    expect(map, {
      'Smile': 'groupEmojis/g/a.webp',
      'smile': 'groupEmojis/g/a.webp',
    });
  });

  test('日本語の名前も、本文の:名前:から引ける', () {
    expect(collectCustomEmojis('これ :えがお: です', {'えがお': 'p'}), {'えがお': 'p'});
    expect(singleCustomEmojiPath(':えがお:', {'えがお': 'p'}), 'p');
    final spans = textSpansWithCustomEmojis('a :えがお: b', null, {'えがお': 'p'});
    expect(spans.whereType<WidgetSpan>().length, 1);
  });

  test('絵文字だけのメッセージの判定（:名前:1個だけ）', () {
    const map = {'smile': 'p'};
    expect(singleCustomEmojiPath(':smile:', map), 'p');
    expect(singleCustomEmojiPath('  :SMILE:\n', map), 'p');
    expect(singleCustomEmojiPath(':smile::smile:', map), isNull);
    expect(singleCustomEmojiPath('a :smile:', map), isNull);
    expect(singleCustomEmojiPath(':other:', map), isNull);
    expect(singleCustomEmojiPath(':smile:', const {}), isNull);
  });

  test('入力中の:クエリを、カーソル直前から探す', () {
    expect(detectEmojiQuery(':sm', 3), (start: 0, query: 'sm'));
    expect(detectEmojiQuery('hello :sm', 9), (start: 6, query: 'sm'));
    expect(detectEmojiQuery('a:sm', 4), isNull); // 前が半角の英数字（時刻・URLの誤検出を避ける）
    expect(detectEmojiQuery('やった:え', 5), (
      start: 3,
      query: 'え',
    )); // 日本語の文のすぐ後ろでも出す
    expect(detectEmojiQuery(':smile: ', 8), isNull); // すでに閉じている
    expect(detectEmojiQuery('https://x', 9), isNull);
    expect(detectEmojiQuery(':', 1), isNull);
    expect(detectEmojiQuery('10:30', 5), isNull);
  });

  test('候補は、前方一致を先に、含むものを後に、最大12件', () {
    expect(filterEmojiNames(['big_smile', 'smile', 'sad', 'Smirk'], 'sm'), [
      'Smirk',
      'smile',
      'big_smile',
    ]);
    final many = [for (var i = 0; i < 30; i++) 'e$i'];
    expect(filterEmojiNames(many, 'e').length, 12);
  });

  test('メッセージのcustomEmojisは、保存して読み戻せる。無ければキーを持たない', () {
    final m = Message.fromJson('m', {
      'conversationId': 'c',
      'conversationType': 'room',
      'senderId': 'u',
      'senderRhingSeed': 's',
      'content': ':smile:',
      'contentType': 'text',
      'customEmojis': {'smile': 'groupEmojis/g/a.webp'},
    });
    expect(m.customEmojis, {'smile': 'groupEmojis/g/a.webp'});
    expect(m.toJson()['customEmojis'], {'smile': 'groupEmojis/g/a.webp'});
    final plain = Message.fromJson('m', {
      'conversationId': 'c',
      'conversationType': 'room',
      'senderId': 'u',
      'senderRhingSeed': 's',
      'content': 'hi',
      'contentType': 'text',
    });
    expect(plain.customEmojis, isEmpty);
    expect(plain.toJson().containsKey('customEmojis'), isFalse);
  });

  test('本文の:名前:は、画像（WidgetSpan）になる。無い名前は文字のまま', () {
    final spans = textSpansWithCustomEmojis(
      'a :smile: b :nope:',
      const TextStyle(fontSize: 14),
      const {'smile': 'groupEmojis/g/a.webp'},
    );
    expect(spans.whereType<WidgetSpan>().length, 1);
    final text = spans.whereType<TextSpan>().map((s) => s.text).join();
    expect(text, contains(':nope:'));
    expect(text, isNot(contains(':smile:')));
    // 絵文字が無ければ、従来どおり。
    expect(textSpansWithCustomEmojis(':smile:', null, const {}).length, 1);
  });
}
