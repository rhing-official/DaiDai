import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'repository_providers.dart';

const _prefsKey = 'tabSwitchUsesTransition';

/// メニューチップによるタブの切り替えにも、設定>画面遷移の動きを使うか（標準: オフ、2026-12-12）。
/// オフなら、チップのタップは即座に替わり、なぞり・横スワイプは指に追従する横スライドで動く。
/// オンなら、タップ・なぞり・スワイプの全てが、選んだ画面遷移の動きで切り替わる。
/// 端末に保存されている初期値は`main()`で起動前に読み込んで渡す。
final initialTabSwitchUsesTransitionProvider = Provider<bool>((ref) => false);

Future<bool> loadInitialTabSwitchUsesTransition() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(_prefsKey) ?? false;
}

class TabSwitchUsesTransitionNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(initialTabSwitchUsesTransitionProvider);

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, enabled);
    final userId = ref.read(authStateProvider).value?.uid;
    if (userId == null) return;
    await ref
        .read(userRepositoryProvider)
        .updateUserPreference(userId, 'tabSwitchUsesTransition', enabled);
  }

  /// ログイン時、Firestoreに保存されている値で端末側を上書きする。
  Future<void> syncFromRemote(bool enabled) async {
    state = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, enabled);
  }
}

final tabSwitchUsesTransitionProvider =
    NotifierProvider<TabSwitchUsesTransitionNotifier, bool>(
      TabSwitchUsesTransitionNotifier.new,
    );
