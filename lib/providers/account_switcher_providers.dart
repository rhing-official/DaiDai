import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/saved_account.dart';
import '../repositories/saved_accounts_store.dart';
import '../repositories/switch_session_repository.dart';
import '../services/account_switcher.dart';
import '../utils/account_local_state.dart';
import '../utils/page_reload/page_reload.dart';
import 'repository_providers.dart';

/// 複数アカウントの切り替え（2026-11-11）のプロバイダー。

final switchSessionRepositoryProvider = Provider<SwitchSessionRepository>(
  (ref) => FirebaseSwitchSessionRepository(),
);

final savedAccountsStoreProvider = Provider<SavedAccountsStore>(
  (ref) => SecureSavedAccountsStore(),
);

final accountSwitcherProvider = Provider<AccountSwitcher>(
  (ref) => AccountSwitcher(
    sessions: ref.watch(switchSessionRepositoryProvider),
    store: ref.watch(savedAccountsStoreProvider),
    auth: ref.watch(authRepositoryProvider),
    resetLocalState: swapLocalStateTo,
    reloadPage: reloadPage,
  ),
);

/// この端末に保存したアカウント一覧。追加・取り外しの後は`ref.invalidate`で読み直す。
final savedAccountsProvider = FutureProvider.autoDispose<List<SavedAccount>>(
  (ref) => ref.watch(accountSwitcherProvider).accounts(),
);

/// 「他のアカウントの通知も、この端末で受け取る」（2026-12-01）。端末ごとの設定で、既定は
/// オン（保存した全アカウントの通知が届く）。オフなら、今使っているアカウントだけが受け取る。
/// 読み込みは非同期で、読み込み前はオン。サーバーへの反映は[PushNotificationRepository.claimDevice]。
class NotifyOtherAccountsNotifier extends Notifier<bool> {
  static const prefsKey = 'notifyOtherAccountsOnDevice';

  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool(prefsKey) ?? true;
  }

  Future<void> set(bool value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prefsKey, value);
  }
}

final notifyOtherAccountsProvider =
    NotifierProvider<NotifyOtherAccountsNotifier, bool>(
      NotifyOtherAccountsNotifier.new,
    );

/// このセッション（起動してから）でアカウントの追加を始めたか（2026-11-14）。再起動・
/// リロードで消える。保留（保存済み）があるのにこれが立っていなければ、追加の途中で
/// アプリが終わったので、元のアカウントへ戻す。
class AddStartedThisSessionNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void mark() => state = true;
}

final addStartedThisSessionProvider =
    NotifierProvider<AddStartedThisSessionNotifier, bool>(
      AddStartedThisSessionNotifier.new,
    );

/// アカウントを追加している途中か（ログイン画面に案内を出す）。
final hasPendingAccountAddProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(accountSwitcherProvider).hasPendingAdd(),
);

/// 4つ目のメニューチップ「アカウント」を出すか（2026-11-11）。Webで、この端末に保存した
/// アカウントが2つ以上ある時だけ。
final accountTabVisibleProvider = Provider<bool>((ref) {
  final saved = ref.watch(savedAccountsProvider).value ?? const [];
  return saved.length >= 2;
});
