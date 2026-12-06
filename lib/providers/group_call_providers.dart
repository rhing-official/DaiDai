import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/call/call_log.dart';
import '../models/group_call.dart';
import 'repository_providers.dart';

/// その範囲（[groupCallScopeId]、広場id＋寄合id）で現在進行中の通話（あれば1件）をリアルタイムに参照する。
/// 通話は寄合ごとに別々に同時進行できる（2026-12-06）。
/// `GroupChatPane`のAppBarで「新規に通話を始める」か「進行中の通話に
/// 参加する」かをボタン押下時に切り替える為に使う。
///
/// 退出処理が走らずに`active`のまま残った通話（タブを閉じた等）は、誰も生きて
/// 残っていなければ`null`として扱い、後始末（終了扱い）も行う（2026-10-22）。
final activeGroupCallProvider = Provider.family<AsyncValue<GroupCall?>, String>(
  (ref, scopeId) {
    final raw = ref.watch(_rawActiveGroupCallProvider(scopeId));
    final call = raw.value;
    if (call == null) return raw;
    // ハートビート切れは時間経過で成立する為、定期的に再評価する。
    ref.watch(_presenceTickProvider);
    final participants = ref
        .watch(_callParticipantsProvider(call.groupCallId))
        .value;
    if (participants == null) return raw;
    if (isGroupCallAbandoned(
      participants: participants,
      createdAt: call.createdAt,
      now: DateTime.now(),
    )) {
      final repository = ref.read(groupCallRepositoryProvider);
      Future.microtask(
        () => repository.endGroupCallIfAbandoned(call.groupCallId).ignore(),
      );
      return const AsyncData<GroupCall?>(null);
    }
    return raw;
  },
);

final _rawActiveGroupCallProvider = StreamProvider.family<GroupCall?, String>((
  ref,
  scopeId,
) {
  return _resubscribing(
    () => ref.read(groupCallRepositoryProvider).watchActiveGroupCall(scopeId),
  );
});

/// 購読がエラーで終わっても、少し待って張り直す（バナー・通話ボタンの状態が、一度の失敗で
/// 固まらないように、2026-11-16）。
Stream<GroupCall?> _resubscribing(Stream<GroupCall?> Function() open) async* {
  while (true) {
    try {
      yield* open();
    } catch (e) {
      callLog('active group call watch failed: $e');
    }
    await Future<void>.delayed(const Duration(seconds: 5));
  }
}

final _callParticipantsProvider =
    StreamProvider.family<List<CallParticipant>, String>((ref, groupCallId) {
      return ref
          .watch(groupCallRepositoryProvider)
          .watchParticipants(groupCallId);
    });

final _presenceTickProvider = StreamProvider<int>(
  (ref) => Stream.periodic(const Duration(seconds: 15), (i) => i),
);

/// 広場の通話の参加者（離脱扱いの人も含む生の一覧）。通話中の標・バナーの参加者表示に使う
/// （2026-11-17）。
final groupCallParticipantsProvider =
    Provider.family<AsyncValue<List<CallParticipant>>, String>(
      (ref, groupCallId) => ref.watch(_callParticipantsProvider(groupCallId)),
    );

/// 15秒ごとに進む。ハートビート切れの判定のやり直しに使う。
final callPresenceTickProvider = Provider<int>(
  (ref) => ref.watch(_presenceTickProvider).value ?? 0,
);

/// 自分がメンバーになっている広場全てを横断して、現在進行中の通話一覧を
/// 監視する。着信バナー（[GroupIncomingCallListener]）が新規に始まった
/// 通話を検知する為に使う。
final activeGroupCallsForUserProvider =
    StreamProvider.family<List<GroupCall>, String>((ref, userId) {
      return ref
          .watch(groupCallRepositoryProvider)
          .watchActiveGroupCallsForMember(userId);
    });

/// 進行中の広場通話の、今の参加人数（離脱扱いの人を除く）。通話ボタンの
/// バッジ表示に使う（2026-10-21）。ハートビート切れは時間経過で成立し、参加者の
/// スナップショットは届かない為、15秒ごとに数え直す（2026-11-17。以前は最後の1人が
/// 落ちても「1人」のまま固まっていた）。
final groupCallParticipantCountProvider =
    Provider.family<AsyncValue<int>, String>((ref, groupCallId) {
      ref.watch(_presenceTickProvider);
      return ref
          .watch(_callParticipantsProvider(groupCallId))
          .whenData(
            (participants) =>
                liveParticipantCount(participants, DateTime.now()),
          );
    });
