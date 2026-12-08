import 'package:flutter/foundation.dart';

import '../../models/message.dart';

/// アップロード中の添付1回分。自分の画面にだけ、送信ボタンを押した位置へ枠を出す
/// （2026-12-08）。
class PendingUpload {
  PendingUpload({
    required this.senderId,
    required this.fileNames,
    required this.caption,
    required this.afterMessageId,
    required this.knownIds,
  });

  final String senderId;
  final List<String> fileNames;
  final String? caption;

  /// 押した時に一番新しかったメッセージ。枠はこの直後に置く。nullは、まだ何も無かった。
  final String? afterMessageId;

  /// 押した時にあったメッセージ。届いた添付と、前からある同じ名前の添付を区別する。
  final Set<String> knownIds;

  double progress = 0;

  /// この枠の添付が、メッセージとして届いたか。
  bool matches(Message m) =>
      m.senderId == senderId &&
      !knownIds.contains(m.messageId) &&
      (fileNames.length > 1
          ? m.contentType == 'multi' && m.attachments.length == fileNames.length
          : m.fileMetadata != null && m.content == fileNames.first);
}

final _byScope = <String, ValueNotifier<List<PendingUpload>>>{};

/// 画面ごとのアップロード中の一覧。寄合を切り替えて画面が作り直されても、戻れば枠が残る。
/// [scope]がnullなら、その画面だけのもの。
ValueNotifier<List<PendingUpload>> pendingUploadsFor(String? scope) =>
    scope == null
    ? ValueNotifier(const [])
    : _byScope.putIfAbsent(scope, () => ValueNotifier(const []));
