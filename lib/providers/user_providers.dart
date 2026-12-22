import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_user.dart';
import '../utils/user_watch_log.dart';
import 'repository_providers.dart';

/// 他人のプロフィール（アクティブなニックネームなど）をリアルタイムに参照する。
/// 一対一覧・チャット画面のタイトルで、相手のRhing Seedの代わりに
/// アクティブなニックネームを表示する為に使う。
final watchedUserProvider = StreamProvider.family<AppUser?, String>((
  ref,
  userId,
) {
  // 診断（2026-12-22）: 一覧の行が相手の購読を作ったのに、購読が始まらない起動が有る。
  // 部品が作られたか、一時停止・再開・破棄されたかを、最初の数件だけ記録する（idは残さない）。
  final log = UserWatchLog.instance;
  log.record('provider create');
  ref.onCancel(() => log.record('provider cancel'));
  ref.onResume(() => log.record('provider resume'));
  ref.onDispose(() => log.record('provider dispose'));
  return ref.watch(userRepositoryProvider).watchUser(userId);
});

/// 広場のメンバー全員のプロフィールを一括で取得する（`@`メンション候補用、
/// 2026-10-11追加）。引数はFamilyのキーとして値比較出来るよう、userIdを
/// ソートしてカンマ区切りにした文字列で渡す。
final usersByIdsProvider = FutureProvider.family<List<AppUser>, String>((
  ref,
  joinedIds,
) {
  final ids = joinedIds.isEmpty ? <String>[] : joinedIds.split(',');
  return ref.read(userRepositoryProvider).getUsersByIds(ids);
});
