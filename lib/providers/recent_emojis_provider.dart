import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _prefsKey = 'recentEmojiNames';

/// 最近使った絵文字の保持件数。
const kRecentEmojiLimit = 36;

/// 先頭に[name]を足した最近使った絵文字の名前（重複は先頭へ移動、上限は[kRecentEmojiLimit]）。
List<String> addRecentEmoji(List<String> current, String name) =>
    [name, ...current.where((n) => n != name)].take(kRecentEmojiLimit).toList();

/// 最近使った絵文字の名前（`:名前:`、新しい順、2026-12-02追加）。端末毎の
/// `SharedPreferences`保存で、Firestoreには同期しない。標準の絵文字も広場の絵文字も、
/// 名前で持つ（画像のパスは、表示の時に、その広場の名前→パスから引く）。
class RecentEmojisNotifier extends Notifier<List<String>> {
  @override
  List<String> build() {
    _load();
    return const [];
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_prefsKey);
    if (saved == null) return;
    var merged = saved;
    for (final n in state.reversed) {
      merged = addRecentEmoji(merged, n);
    }
    state = merged;
  }

  Future<void> record(String name) async {
    state = addRecentEmoji(state, name);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefsKey, state);
  }
}

final recentEmojisProvider =
    NotifierProvider<RecentEmojisNotifier, List<String>>(
      RecentEmojisNotifier.new,
    );
