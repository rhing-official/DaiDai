import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _prefsKey = 'publicPlazaBrowseEnabled';

/// 公開の広場を探す（広場のタブの探すボタン・一覧の取得）を使うか（標準: オン、2026-12-04）。
/// オフの人には、ボタンを出さず、公開の広場の一覧をサーバーへ取りに行かない。
/// 端末ごとに保存し、アカウントでは同期しない（設定自体を、サーバーへ送らない為）。端末に
/// 保存されている値は`main()`で起動前に読み込んで渡す（未指定のテストでは標準のオン）。
final initialPublicPlazaBrowseEnabledProvider = Provider<bool>((ref) => true);

Future<bool> loadInitialPublicPlazaBrowseEnabled() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(_prefsKey) ?? true;
}

class PublicPlazaBrowseEnabledNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(initialPublicPlazaBrowseEnabledProvider);

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, enabled);
  }
}

final publicPlazaBrowseEnabledProvider =
    NotifierProvider<PublicPlazaBrowseEnabledNotifier, bool>(
      PublicPlazaBrowseEnabledNotifier.new,
    );
