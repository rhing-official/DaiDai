import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _prefsKey = 'stickerPickerEmojiMode';

/// ぺったんのポップアップを、前回、絵文字側で開いていたか（2026-12-01）。語らいに関係なく、
/// 全体で1つだけ覚える。端末毎の`SharedPreferences`保存で、Firestoreには同期しない。
/// 読み込みは非同期で、読み込み前はぺったん側（false）。
class StickerPickerEmojiModeNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return false;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(_prefsKey);
    if (saved != null) state = saved;
  }

  Future<void> set(bool emojiMode) async {
    state = emojiMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, emojiMode);
  }
}

final stickerPickerEmojiModeProvider =
    NotifierProvider<StickerPickerEmojiModeNotifier, bool>(
      StickerPickerEmojiModeNotifier.new,
    );
