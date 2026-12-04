import 'dart:convert';

/// 会話通知（Androidの`MessagingStyle`）に並べる、直近のメッセージの記録（2026-12-04）。
///
/// 通知は届くたびに、バックグラウンドのisolateで作り直される。OSの通知からは中身の
/// メッセージ列を読み戻せないため、会話ごとに直近の分を端末へ保存して、組み立て直す。
/// Flutterにもプラグインにも依存しない純粋な処理で、単体テストできる。

/// 1会話に残すメッセージの上限。通知の見た目が長くなりすぎないようにする。
const kNotificationHistoryMax = 5;

class NotificationHistoryEntry {
  const NotificationHistoryEntry({
    required this.name,
    required this.text,
    required this.sentAtMs,
    this.iconUrl,
    this.messageId,
    this.isSelf = false,
    this.imageUrl,
  });

  /// 送信者の呼び名。
  final String name;
  final String text;
  final int sentAtMs;
  final String? iconUrl;

  /// 送信取消で、この1件だけを通知から外すための目印。自分の返信には無い。
  final String? messageId;

  /// 通知からの返信で、自分が送った分。
  final bool isSelf;

  /// 通知に画像で載せるもの（ぺったん）のURL。
  final String? imageUrl;

  Map<String, dynamic> toJson() => {
    'n': name,
    't': text,
    'ts': sentAtMs,
    if (iconUrl != null && iconUrl!.isNotEmpty) 'u': iconUrl,
    if (messageId != null && messageId!.isNotEmpty) 'm': messageId,
    if (isSelf) 'me': true,
    if (imageUrl != null && imageUrl!.isNotEmpty) 'img': imageUrl,
  };

  static NotificationHistoryEntry? fromJson(Object? json) {
    if (json is! Map) return null;
    final name = json['n'];
    final text = json['t'];
    final ts = json['ts'];
    if (name is! String || text is! String || ts is! num) return null;
    return NotificationHistoryEntry(
      name: name,
      text: text,
      sentAtMs: ts.toInt(),
      iconUrl: json['u'] as String?,
      messageId: json['m'] as String?,
      isSelf: json['me'] == true,
      imageUrl: json['img'] as String?,
    );
  }
}

/// 保存した文字列を読む。壊れていたり空だったりした時は、空の一覧にする。
List<NotificationHistoryEntry> decodeNotificationHistory(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final list = jsonDecode(raw);
    if (list is! List) return const [];
    return [for (final item in list) ?NotificationHistoryEntry.fromJson(item)];
  } catch (_) {
    return const [];
  }
}

String encodeNotificationHistory(List<NotificationHistoryEntry> entries) =>
    jsonEncode([for (final e in entries) e.toJson()]);

/// [entry]を末尾に足し、古い分を[max]件まで切り捨てる。同じ`messageId`が既に有る時は、
/// 二重に通知が届いた場合として、足さない。
List<NotificationHistoryEntry> appendNotificationHistory(
  List<NotificationHistoryEntry> entries,
  NotificationHistoryEntry entry, {
  int max = kNotificationHistoryMax,
}) {
  final id = entry.messageId;
  if (id != null && id.isNotEmpty && entries.any((e) => e.messageId == id)) {
    return entries;
  }
  final next = [...entries, entry];
  return next.length > max ? next.sublist(next.length - max) : next;
}

/// 送信取消された[messageId]の分を外す。
List<NotificationHistoryEntry> removeNotificationHistoryMessage(
  List<NotificationHistoryEntry> entries,
  String messageId,
) => [
  for (final e in entries)
    if (e.messageId != messageId) e,
];

/// 会話の通知の、端末内の保存キー。
String notificationHistoryKey(String tag) => 'notificationHistory:$tag';

/// 会話の通知のid。同じ会話は、新着が来ても同じidで置き換える。
int conversationNotificationId(String tag) {
  // `String.hashCode`は実行ごとに変わり得るため、安定した値を自分で計算する。
  var hash = 0x811c9dc5;
  for (final unit in tag.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
  }
  return hash;
}
