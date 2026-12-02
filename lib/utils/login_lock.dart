import '../services/app_functions.dart';

/// ログインの失敗が続いて、サーバーが一時的に止めている時の、待つ時間（秒）。
/// そうでなければnull（2026-12-02、`functions`の`LoginGuard`が`resource-exhausted`と
/// `details.retryAfterSec`で返す）。
int? loginLockRetryAfterSec(Object error) {
  if (error is! AppFunctionsException || error.code != 'resource-exhausted') {
    return null;
  }
  final details = error.details;
  if (details is Map) {
    final value = details['retryAfterSec'];
    if (value is num && value > 0) return value.ceil();
  }
  return null;
}

/// 待つ時間（秒）を、画面に出す「分」にする。1分に満たなくても1分と出す。
int loginLockMinutes(int retryAfterSec) =>
    (retryAfterSec / 60).ceil().clamp(1, 1 << 20);
