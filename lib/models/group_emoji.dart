import 'package:cloud_firestore/cloud_firestore.dart';

/// 広場のカスタム絵文字（2026-12-01）。`groups/{groupId}/emojis/{emojiId}`。
/// 本文では`:name:`と書く。画像はURLではなくStorageのパス（[storagePath]）で持つ。
class GroupEmoji {
  const GroupEmoji({
    required this.emojiId,
    required this.groupId,
    required this.name,
    required this.storagePath,
    this.createdBy = '',
    this.createdAt,
  });

  final String emojiId;
  final String groupId;
  final String name;
  final String storagePath;
  final String createdBy;
  final DateTime? createdAt;

  factory GroupEmoji.fromJson(
    Map<String, dynamic> json, {
    required String emojiId,
    required String groupId,
  }) {
    final created = json['createdAt'];
    return GroupEmoji(
      emojiId: emojiId,
      groupId: groupId,
      name: json['name'] as String? ?? '',
      storagePath: json['storagePath'] as String? ?? '',
      createdBy: json['createdBy'] as String? ?? '',
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}

/// 絵文字の名前（`:名前:`）の長さと文字（文字・数字・`_`、日本語も可、2026-12-01）。
/// `functions/src/groupEmoji.ts`と一致させる。
const kEmojiNameMinLength = 2;
const kEmojiNameMaxLength = 32;
final RegExp _emojiNamePattern = RegExp(
  r'^[\p{L}\p{N}\p{M}_]+$',
  unicode: true,
);

bool isValidEmojiName(String name) =>
    name.length >= kEmojiNameMinLength &&
    name.length <= kEmojiNameMaxLength &&
    _emojiNamePattern.hasMatch(name);

/// 無料の広場の枠・広場に極みの人が1人でもいる時の枠（`functions/src/groupEmoji.ts`と一致）。
const kEmojiFreeSlots = 20;
const kEmojiKiwamiSlots = 50;

int emojiSlotLimit({required bool anyMemberKiwami}) =>
    anyMemberKiwami ? kEmojiKiwamiSlots : kEmojiFreeSlots;

/// 本文中の`:名前:`（文字・数字・`_`、2〜32文字）。
final RegExp kEmojiTokenPattern = RegExp(
  r':([\p{L}\p{N}\p{M}_]{2,32}):',
  unicode: true,
);

/// [text]の`:名前:`のうち、[available]（名前→パス、名前の大文字小文字は区別しない）に有るものを、
/// 本文に出てきた名前の綴りのまま、パスへ引いた写しにする。メッセージの`customEmojis`に入れる。
Map<String, String> collectCustomEmojis(
  String text,
  Map<String, String> available,
) {
  final lower = {for (final e in available.entries) e.key.toLowerCase(): e};
  final result = <String, String>{};
  for (final m in kEmojiTokenPattern.allMatches(text)) {
    final name = m.group(1)!;
    final hit = lower[name.toLowerCase()];
    if (hit != null) result[name] = hit.value;
  }
  return result;
}

/// [text]が、前後の空白を除いて`:名前:`ちょうど1個で、それが[customEmojis]に有れば、そのパス
/// （絵文字だけのメッセージを大きく出す判定に使う、2026-12-01）。
String? singleCustomEmojiPath(String text, Map<String, String> customEmojis) {
  if (customEmojis.isEmpty) return null;
  final trimmed = text.trim();
  final match = kEmojiTokenPattern.matchAsPrefix(trimmed);
  if (match == null || match.end != trimmed.length) return null;
  final name = match.group(1)!.toLowerCase();
  for (final e in customEmojis.entries) {
    if (e.key.toLowerCase() == name) return e.value;
  }
  return null;
}

/// 入力中の`:クエリ`（カーソルの直前）。[start]は`:`の位置。
typedef EmojiQuery = ({int start, String query});

/// カーソル直前の`:クエリ`（`:`の前が半角の英数字でなく、クエリは文字・数字・`_`の1〜32文字）。無ければnull
/// （入力中のカスタム絵文字の候補を出す判定、2026-12-01）。すでに`:名前:`で閉じたものは対象外。
EmojiQuery? detectEmojiQuery(String text, int cursor) {
  if (cursor < 2 || cursor > text.length) return null;
  final before = text.substring(0, cursor);
  // `:`の前が半角の英数字だと、時刻（10:30）やURL（https://）なので、候補を出さない。
  final match = RegExp(
    r'(?<![A-Za-z0-9]):([\p{L}\p{N}\p{M}_]{1,32})$',
    unicode: true,
  ).firstMatch(before);
  if (match == null) return null;
  return (start: cursor - match.group(1)!.length - 1, query: match.group(1)!);
}

/// [query]を名前に含む絵文字の名前（前方一致を先に、大文字小文字は区別しない）。最大[limit]件。
List<String> filterEmojiNames(
  Iterable<String> names,
  String query, {
  int limit = 12,
}) {
  final q = query.toLowerCase();
  final starts = <String>[];
  final contains = <String>[];
  for (final name in names) {
    final lower = name.toLowerCase();
    if (lower.startsWith(q)) {
      starts.add(name);
    } else if (lower.contains(q)) {
      contains.add(name);
    }
  }
  starts.sort();
  contains.sort();
  return [...starts, ...contains].take(limit).toList();
}
