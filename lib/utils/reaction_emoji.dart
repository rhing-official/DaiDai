import '../models/standard_emoji.dart';

/// リアクションの保存形式（2026-12-02）。標準の絵文字は絵文字の文字そのもの（従来の6種と同じ）、
/// 広場のカスタム絵文字は`:名前:`。絵文字ピッカーが返す名前と、名前→パスの表から決める。
String? reactionKeyFor(String name, Map<String, String> paths) {
  final path = paths[name];
  if (path == null) return null;
  if (!isBuiltinEmojiPath(path)) return ':$name:';
  final file = path.substring(path.lastIndexOf('/') + 1).replaceAll('.svg', '');
  final points = <int>[];
  for (final hex in file.split('-')) {
    final v = int.tryParse(hex, radix: 16);
    if (v == null) return null;
    points.add(v);
  }
  // ❤のような、1つの記号だけの絵文字は、従来の保存（❤️）と同じになるよう絵文字表示の指定を付ける。
  if (points.length == 1 && points.first < 0x1F000) points.add(0xFE0F);
  return String.fromCharCodes(points);
}

/// `:名前:`の形なら名前、そうでなければnull。
String? customReactionName(String key) =>
    key.length > 2 && key.startsWith(':') && key.endsWith(':')
    ? key.substring(1, key.length - 1)
    : null;

/// [emoji]のリアクションを付けた住人のid。[reactions]は住人id→付けた絵文字の一覧。
List<String> reactorsOf(Map<String, List<String>> reactions, String emoji) => [
  for (final entry in reactions.entries)
    if (entry.value.contains(emoji)) entry.key,
];
