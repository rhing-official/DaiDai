import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_user.dart';

import '../utils/kiwami.dart';
import 'user_providers.dart';

/// [userId]の住人が極みか（2026-10-17追加）。住人データの`subscriptionPlan`を
/// リアルタイムに参照する（付与・解除がすぐ反映される）。
///
/// 住人データを取り直している間（読み込み中・一時的な空・エラー）は、直前に分かった判定を
/// 保つ（2026-12-11、不具合報告）。極みなのに、定期的に判定が外れ、極み限定の書体で課金を
/// 求められた。取り直しの間の`null`を「極みでない」と読む作りが、原因の候補。契約の解除は、
/// 値の入った更新で届くので、その時は従来どおり外れる。
final isKiwamiProvider = Provider.family<bool, String>((ref, userId) {
  final async = ref.watch(watchedUserProvider(userId));
  final user = async.value;
  if (user == null) {
    _logKiwamiChange(
      userId,
      _lastKiwami[userId] ?? false,
      'null保持',
      async,
      ref,
    );
    return _lastKiwami[userId] ?? false;
  }
  final result = isKiwami(user);
  _logKiwamiChange(
    userId,
    result,
    user.userId == userId ? 'data' : 'data別人(${user.userId})',
    async,
    ref,
  );
  // 練習用の画面は、どのuidにも練習用の住人（極みでない）を返す。別人の値は、直前の判定として
  // 覚えない。覚えると、本物のuidの判定が「極みでない」で上書きされ、アプリ全体の書体が
  // 標準へ戻る（2026-12-11、不具合報告）。
  if (user.userId != userId) return result;
  _lastKiwami[userId] = result;
  return result;
});

/// 極みの判定が外れた時の診断（2026-12-11、開発中だけ出す）。外れた瞬間の、取得結果の
/// 状態と`subscriptionPlan`を、コンソールへ1行出す。
void _logKiwamiChange(
  String userId,
  bool result,
  String reason,
  AsyncValue<Object?> async,
  Ref ref,
) {
  if (!kDebugMode) return;
  final state = async.isLoading
      ? 'loading'
      : (async.hasError ? 'error' : 'data');
  final user = async.value;
  final plan = user is AppUser ? user.subscriptionPlan.name : 'なし';
  debugPrint(
    '[KIWAMI] ${DateTime.now().toIso8601String()} uid=$userId '
    'result=$result reason=$reason state=$state plan=$plan '
    'container=${identityHashCode(ref.container)}',
  );
}

final _lastKiwami = <String, bool>{};

/// [userId]の住人が極みを契約しているか。この端末での解禁可否に関わらない。
/// 他の参加者が既読を隠している設定を、iOSでも尊重する為に使う。
final hasKiwamiPlanProvider = Provider.family<bool, String>(
  (ref, userId) => hasKiwamiPlan(ref.watch(watchedUserProvider(userId)).value),
);

/// 会話の参加者（[idsKey]はuserIdをカンマで連ねた文字列、Familyのキーとして
/// 値比較出来るよう呼び出し側でソートして渡す）に、1人でも極みがいるか。
/// 既読機能の無効化は、極みの人がいる間だけ効く（2026-10-17）。
final conversationHasKiwamiProvider = Provider.family<bool, String>((
  ref,
  idsKey,
) {
  for (final id in idsKey.split(',')) {
    if (id.isEmpty) continue;
    if (ref.watch(hasKiwamiPlanProvider(id))) return true;
  }
  return false;
});
