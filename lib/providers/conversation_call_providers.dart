import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/call/active_call_session.dart';
import '../models/call.dart';
import '../models/group_call.dart';
import 'group_call_providers.dart';
import 'repository_providers.dart';

/// 通話に入っている1人（アイコンと呼び名を出すための最小限の情報）。
class CallPresenceUser {
  const CallPresenceUser({required this.userId, required this.rhingSeed});

  final String userId;
  final String rhingSeed;
}

/// ある語らい（一対・広場）で、今進行中の通話（2026-11-17）。語らい一覧の箱・寄合一覧・
/// 広場のバナーで「通話中」と誰が入っているかを出すために使う。通話は寄合ごとに別々に持つ（2026-12-06）。
class ConversationCallPresence {
  const ConversationCallPresence({
    required this.users,
    required this.isVideo,
    required this.isMine,
    this.roomId,
  });

  /// 通話に入っている人。読み込み中は空（通話があること自体は分かる）。
  final List<CallPresenceUser> users;
  final bool isVideo;

  /// 自分がこの通話に参加中か。
  final bool isMine;

  /// 通話を始めた寄合のid（2026-11-18）。変更前に始まった通話はnull。
  final String? roomId;
}

/// 自分が発信側・着信側で今つながっている一対の通話（別の端末で参加中のものを含む）。
final myActiveOneToOneCallsProvider = StreamProvider<List<Call>>((ref) {
  final userId = ref.watch(authStateProvider).value?.uid;
  if (userId == null) return Stream.value(const []);
  return ref.watch(callRepositoryProvider).watchMyActiveCalls(userId);
});

/// 会話id（一対はdmId、広場はgroupId）の、進行中の通話の全て（2026-12-06）。通話は寄合ごとに
/// 別々に同時進行できる為、寄合の数だけ有り得る。自分が参加中のものを先頭にする。
final conversationCallsProvider =
    Provider.family<List<ConversationCallPresence>, String>((
      ref,
      conversationId,
    ) {
      final session = ref.watch(activeCallSessionProvider);
      final sessionCallId = switch (session) {
        OneToOneCallSession(:final call) => call.callId,
        GroupCallSession(:final groupCallId) => groupCallId,
        _ => null,
      };
      final result = <ConversationCallPresence>[];

      // 広場。
      final userId = ref.watch(authStateProvider).value?.uid;
      if (userId != null) {
        final calls = ref.watch(activeGroupCallsForUserProvider(userId)).value;
        for (final call in (calls ?? const <GroupCall>[]).where(
          (c) => c.groupId == conversationId,
        )) {
          ref.watch(callPresenceTickProvider);
          final participants = ref
              .watch(groupCallParticipantsProvider(call.groupCallId))
              .value;
          final now = DateTime.now();
          if (participants != null &&
              isGroupCallAbandoned(
                participants: participants,
                createdAt: call.createdAt,
                now: now,
              )) {
            continue;
          }
          final live = participants == null
              ? const <CallParticipant>[]
              : liveParticipants(participants, now);
          result.add(
            ConversationCallPresence(
              users: [
                for (final p in live)
                  CallPresenceUser(userId: p.userId, rhingSeed: p.rhingSeed),
              ],
              isVideo: call.isVideo,
              roomId: call.roomId,
              isMine:
                  sessionCallId == call.groupCallId ||
                  live.any((p) => p.userId == userId),
            ),
          );
        }
      }

      // 一対。
      final dmCalls = <Call>[];
      if (session is OneToOneCallSession &&
          session.call.dmId == conversationId) {
        dmCalls.add(session.call);
      }
      // 終了が書かれずに残った通話は出さない（ハートビートが途絶えた／古すぎる、2026-11-17）。
      ref.watch(callPresenceTickProvider);
      final mine = ref.watch(myActiveOneToOneCallsProvider).value;
      final now = DateTime.now();
      for (final c in mine ?? const <Call>[]) {
        if (c.dmId == conversationId &&
            isOneToOneCallLive(c, now) &&
            !dmCalls.any((d) => d.callId == c.callId)) {
          dmCalls.add(c);
        }
      }
      for (final active in dmCalls) {
        result.add(
          ConversationCallPresence(
            users: [
              CallPresenceUser(
                userId: active.callerId,
                rhingSeed: active.callerRhingSeed,
              ),
              CallPresenceUser(
                userId: active.calleeId,
                rhingSeed: active.calleeRhingSeed,
              ),
            ],
            isVideo: active.isVideo,
            roomId: active.roomId,
            isMine: sessionCallId == active.callId,
          ),
        );
      }
      result.sort((a, b) => (b.isMine ? 1 : 0) - (a.isMine ? 1 : 0));
      return result;
    });

/// 会話id（一対はdmId、広場はgroupId）の進行中の通話。無ければnull。寄合が複数同時に通話中なら
/// 自分が参加中のものを優先して1件返す。寄合ごとに出したい時は[conversationCallsProvider]を使う。
final conversationCallProvider =
    Provider.family<ConversationCallPresence?, String>(
      (ref, conversationId) =>
          ref.watch(conversationCallsProvider(conversationId)).firstOrNull,
    );

/// 会話idと寄合idで絞った、進行中の通話（寄合ごとの通話の判定用、2026-12-06）。
/// 寄合idが無い（古い）通話は、どの寄合の問い合わせにも当てはめない。
final roomCallProvider =
    Provider.family<
      ConversationCallPresence?,
      ({String conversationId, String roomId})
    >(
      (ref, key) => ref
          .watch(conversationCallsProvider(key.conversationId))
          .where((p) => p.roomId == key.roomId)
          .firstOrNull,
    );
