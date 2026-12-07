import '../models/message.dart';
import 'mention_suggestion.dart';

/// アプリ内でコピーしたメッセージの宛先を覚え、入力欄への貼り付けで引き継ぐ。
/// クリップボードは文字しか持てない為、端末のメモリ上だけで持ち、保存しない。
class CopiedMentions {
  CopiedMentions._();

  static String? _text;
  static Message? _source;

  /// [copiedText]は、クリップボードへ入れた文字。[source]はコピー元。
  /// メンションの無いコピーなら、記録を消す。
  static void remember(String copiedText, Message? source) {
    if (source == null || source.mentionLabels.isEmpty) {
      _text = null;
      _source = null;
      return;
    }
    _text = _normalize(copiedText);
    _source = source;
  }

  /// [oldText]から[newText]への変化が、覚えた文字の貼り付けなら、引き継ぐ宛先を返す。
  /// 貼り付け先の候補[candidates]に居ない相手は返さない。
  static List<MentionCandidate> pastedInto(
    String oldText,
    String newText,
    List<MentionCandidate> candidates,
  ) {
    final copied = _text;
    final source = _source;
    if (copied == null || copied.isEmpty || source == null) return const [];
    if (copied.allMatches(_normalize(newText)).length <=
        copied.allMatches(_normalize(oldText)).length) {
      return const [];
    }
    return [
      for (final c in candidates)
        if (source.mentionLabels.contains(c.insertText) &&
            copied.contains(c.insertText) &&
            switch (c.kind) {
              MentionKind.user => source.mentionedUserIds.contains(c.id),
              MentionKind.role => source.mentionedRoleIds.contains(c.id),
              MentionKind.everyone => source.mentionEveryone,
            })
          c,
    ];
  }

  static String _normalize(String text) => text.replaceAll('\r\n', '\n');
}
