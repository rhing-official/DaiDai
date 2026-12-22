import 'package:cloud_firestore/cloud_firestore.dart';

/// 広場の通話で送れるリアクション（2026-12-22）。固定の数種類で、任意の絵文字は選べない。
const List<String> kCallReactions = ['👍', '❤️', '😂', '🎉', '👏', '😮'];

/// リアクションを、タイルの上に浮かせておく時間。
const Duration kCallReactionDuration = Duration(seconds: 3);

/// 受け取ったリアクションを出す、古さの上限。通話に入った直後に、前から有った古い
/// リアクションを、新しい物として出さないため。
const Duration kCallReactionFreshness = Duration(seconds: 10);

/// 手を挙げた人を、挙げた順に先頭へ寄せる。挙げていない人は、元の並びのまま後ろに続く。
List<T> orderByRaisedHand<T>(
  List<T> items, {
  required Timestamp? Function(T item) raisedAt,
}) {
  final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])];
  indexed.sort((a, b) {
    final ta = raisedAt(a.$2);
    final tb = raisedAt(b.$2);
    if (ta != null && tb != null) {
      final c = ta.compareTo(tb);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    }
    if (ta != null) return -1;
    if (tb != null) return 1;
    return a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
}

/// 参加者のリアクションを、今、浮かせるべきか。時刻が前の値から変わっていて、
/// かつ、[kCallReactionFreshness]以内のもの。
bool isNewReaction({
  required Timestamp? before,
  required Timestamp? current,
  required DateTime now,
}) {
  if (current == null || current == before) return false;
  return now.difference(current.toDate()) <= kCallReactionFreshness;
}
