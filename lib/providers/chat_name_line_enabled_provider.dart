import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _prefsKey = 'chatNameLineEnabled';

/// メッセージ画面の上に、名前・人数・メンバーのアイコンの行を出すか（2026-12-07、標準: オン）。
/// 端末ごとの設定で、縦画面と横画面で共通。アカウントへは同期しない。起動後に端末の値を
/// 読み込む（読み込むまでは標準のオン）。
class ChatNameLineEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(_prefsKey);
    if (saved != null && saved != state) state = saved;
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, enabled);
  }
}

final chatNameLineEnabledProvider =
    NotifierProvider<ChatNameLineEnabledNotifier, bool>(
      ChatNameLineEnabledNotifier.new,
    );
