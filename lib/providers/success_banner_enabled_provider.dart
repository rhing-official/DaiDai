import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/auto_dismiss_banner.dart';

const _prefsKey = 'successBannerEnabled';

/// 成功のお知らせ（通知バナー）を出すか（2026-12-07、標準: オン）。失敗は常に出す。
/// 端末ごとの設定で、アカウントへは同期しない。バナーを出す側は`BuildContext`だけで
/// 呼ぶので、値は[successBannersEnabled]へ写す。起動時に読み込めるよう、アプリの
/// 根で監視する。
class SuccessBannerEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    successBannersEnabled = true;
    _load();
    return true;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(_prefsKey);
    if (saved != null && saved != state) _apply(saved);
  }

  void _apply(bool enabled) {
    successBannersEnabled = enabled;
    state = enabled;
  }

  Future<void> setEnabled(bool enabled) async {
    _apply(enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, enabled);
  }
}

final successBannerEnabledProvider =
    NotifierProvider<SuccessBannerEnabledNotifier, bool>(
      SuccessBannerEnabledNotifier.new,
    );
