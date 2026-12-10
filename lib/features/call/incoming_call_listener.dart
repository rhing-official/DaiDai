import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/block_providers.dart';
import '../../providers/call_answer_providers.dart';
import '../../providers/repository_providers.dart';
import '../../models/call.dart';
import 'active_call_session.dart';
import 'call_log.dart';
import 'call_ring_timeout.dart';
import 'incoming_call_banner.dart';

/// アプリ全体で、自分宛の着信（呼び出し中の通話）を監視する。
/// モバイル実機では検知したら自動でCallScreenを開く。PC/Webでは
/// フルスクリーン画面を経由せず`activeCallSessionProvider`を直接開始し、
/// `PinnedCallOverlay`（右上ミニ表示）に着信中の表示・応答/拒否操作を委ね、
/// 応答すると`CallOverlay`が今の画面の上に通話画面を重ねる（2026-10-23）
/// （2026-09-12変更、発信側のPC分岐＝`talks_tab.dart`の`_startCall`と対称に
/// した。以前はPCでも着信は必ずフルスクリーンだった）。
/// HomeScreenの上位でラップして使う。
class IncomingCallListener extends ConsumerStatefulWidget {
  const IncomingCallListener({
    required this.currentUserId,
    required this.child,
    super.key,
  });

  final String currentUserId;
  final Widget child;

  @override
  ConsumerState<IncomingCallListener> createState() =>
      _IncomingCallListenerState();
}

class _IncomingCallListenerState extends ConsumerState<IncomingCallListener> {
  /// 既にセッションを始めた着信の通話id。Firestoreは同じ着信を続けて2回届けることがある（キャッシュと
  /// サーバーの通知など）ため、同じ通話の2回目は何もしない（2026-11-18、冪等だが、ログと無駄な処理が
  /// 二重になっていた）。着信が無くなったら（応答・終了）忘れる。
  String? _handledCallId;

  /// 通話中だと知らせて拒否済みの通話（同じ通話へ何度も書かない）。
  String? _busyDeclinedCallId;

  @override
  Widget build(BuildContext context) {
    // 応答の指示と通話のセッションは、どちらが先に揃うか決まっていないので、両方を見る。
    // 画面の描画を待たない為、マイクロタスクで呼ぶ。
    void answerPending() => scheduleMicrotask(() {
      if (mounted) answerPendingOneToOneCall(ref);
    });
    ref.listen(pendingCallAnswerProvider, (_, _) => answerPending());
    ref.listen(activeCallSessionProvider, (_, _) => answerPending());

    ref.listen(_incomingCallProvider(widget.currentUserId), (previous, next) {
      if (next.hasError) {
        callLog('incoming: watch error ${next.error}');
      }
      final call = next.asData?.value;
      if (call == null) {
        _handledCallId = null;
        return;
      }
      if (call.callId == _handledCallId) return;
      callLog('incoming: ringing call ${call.callId}');
      // ブロック中の相手からの着信は無視する（2026-10-11）。拒否は書き込先ず、
      // 発信側にはブロックが分からないまま呼び出し中として終わる。
      final blocked =
          ref.read(blockedUserIdsProvider(widget.currentUserId)).value ??
          const <String>{};
      if (blocked.contains(call.callerId)) {
        callLog('incoming: ignored (blocked caller)');
        return;
      }
      // 終了が書かれずに`ringing`のまま残った古い通話は鳴らさず、不在着信として片付ける
      // （2026-11-03、URLを開くと終わった通話の着信音が鳴る不具合）。
      if (!isCallRingFresh(createdAt: call.createdAt, now: DateTime.now())) {
        ref
            .read(callRepositoryProvider)
            .updateStatus(call.callId, CallStatus.missed)
            .catchError((_) {});
        callLog('incoming: stale ring, marked missed');
        return;
      }
      // 別の会話で通話中なら、その通話を切らずに着信は受けない（発信側は呼び出しの
      // タイムアウトで不在着信になる）。同じ相手の古い通話は終了して受ける（2026-11-13）。
      if (!ref
          .read(activeCallSessionProvider.notifier)
          .canAcceptIncomingOneToOne(call)) {
        callLog('incoming: busy (another call is active)');
        // 発信側へ通話中だと知らせる（2026-12-10）。同じ通話へは1回だけ。
        if (_busyDeclinedCallId != call.callId) {
          _busyDeclinedCallId = call.callId;
          ref
              .read(callRepositoryProvider)
              .declineBusy(call.callId)
              .catchError((_) {});
        }
        return;
      }
      // フルスクリーンを経由せず直接セッションを開始する（PC・Web・アプリ共通）。
      // 応答・拒否は`IncomingCallBannerOverlay`のバナーだけで行う（2026-11-03、
      // アプリも統一）。startOneToOne自体が同じ通話への重複アタッチを防ぐ
      // （active_call_session.dart参照）。
      callLog('incoming: startOneToOne');
      _handledCallId = call.callId;
      ref
          .read(activeCallSessionProvider.notifier)
          .startOneToOne(
            call: call,
            isCaller: false,
            callRepository: ref.read(callRepositoryProvider),
          );
    });

    return widget.child;
  }
}

final _incomingCallProvider = StreamProvider.family((ref, String userId) {
  return ref.watch(callRepositoryProvider).watchIncomingCall(userId);
});
