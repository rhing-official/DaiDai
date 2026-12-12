import '../../utils/media_cache.dart';
import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../models/call.dart';
import '../../models/group_call.dart';
import '../../providers/call_answer_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/ring_launch_provider.dart';
import '../../utils/notification_target.dart';
import 'active_call_session.dart';
import 'call_log.dart';
import 'call_ring_timeout.dart';
import 'incoming_call_banner.dart';
import '../../theme/slant/slant_theme.dart';

const _channel = MethodChannel('jp.rhing.daidai/call_action');

/// 着信の全画面インテント（Androidの着信通知、スリープ・ロック中）でアプリが開かれた時に、
/// 通話のセッションが始まる（Firestoreの着信を検知する）のを待たず、通知に載せた情報で、すぐ
/// 全画面の応答/拒否を出す層（2026-11-18）。待つ間、アプリの前回の画面が見えていたのを防ぐ。
/// セッションが同じ通話で始まったら、一対は[IncomingCallBannerOverlay]、広場は通常の通話開始の
/// 表示へ引き継ぐ。
/// 全画面の着信を、閉じるか（2026-11-18）。相手が応答前にキャンセルした、通話が終わった等で、
/// 着信がもう続いていない時にtrue。[seenActive]は、その通話が続いているのを一度見たか（読み込み前の
/// 「無い」を、終わったと誤判定しないため）。一対は[call]（通話の状態）、広場は[activeGroupCall]
/// （その広場の進行中の通話）で判断する。
bool shouldClearRingLaunch({
  required bool isGroup,
  required String callId,
  Call? call,
  GroupCall? activeGroupCall,
  required bool seenActive,
}) {
  if (!isGroup) {
    if (call != null) return call.status != CallStatus.ringing;
    return seenActive;
  }
  final active = activeGroupCall;
  if (active == null) return seenActive;
  return active.groupCallId != callId ||
      active.status != GroupCallStatus.active;
}

class RingLaunchOverlay extends ConsumerStatefulWidget {
  const RingLaunchOverlay({super.key});

  @override
  ConsumerState<RingLaunchOverlay> createState() => _RingLaunchOverlayState();
}

class _RingLaunchOverlayState extends ConsumerState<RingLaunchOverlay> {
  Timer? _timeout;
  String? _timeoutFor;
  bool _answered = false;

  /// OSの着信画面（CallKit）で応答した通話。DaiDaiの通話idからCallKitのidを引く。
  final Map<String, String> _callKitIds = {};
  final Map<String, StreamSubscription<Object?>> _callKitWatches = {};

  /// 全画面を出している着信の通話の状態の購読（キャンセル・終了で全画面を閉じる、2026-11-18）。
  StreamSubscription<Object?>? _watch;
  String? _watchFor;
  bool _seenActive = false;

  @override
  void initState() {
    super.initState();
    _takePending();
    _listenCallKitEvents();
  }

  /// アプリが起動した時に溜まっている着信の情報（早い段階で、ログイン前でも受け取る）。
  Future<void> _takePending() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      final pending = await _channel.invokeMethod<Object?>('takePendingRing');
      final ring = RingLaunch.fromChannel(pending);
      if (ring != null && mounted) {
        ref.read(ringLaunchProvider.notifier).set(ring);
      }
    } on MissingPluginException {
      // 想定外の環境。何もしない。
    } on PlatformException {
      // 同上。
    }
  }

  /// iOSの着信表示（CallKit）の応答・拒否・終了の受け取り（2026-12-06、`RingLaunchOverlay`が
  /// ログイン確認・パスコードロックより前段（`lib/main.dart`でルーター直下）に置かれている
  /// ことを利用し、このクラスへ集約した。以前は`PushNotificationBootstrap`（ログイン確認・
  /// パスコードロックの内側）が受け取っていたが、パスコードロックが有効な状態でロック画面
  /// から応答すると、そのクラス自体が生成されておらず応答処理が一切走らなかった
  /// （2026-12-06判明。「ロック状態で応答しても実際には繋がらない」不具合の原因）。
  /// 応答は`_acceptFromCallKit`（Androidの`takePendingRing`→[_accept]と同じ役割）で
  /// [pendingCallAnswerProvider]へ渡し、その先のWebRTC接続・画面表示は無改造の既存の流れ
  /// （[IncomingCallBannerOverlay]・`GroupIncomingCallListener`）に任せる。
  Future<void> _listenCallKitEvents() async {
    if (kIsWeb || !Platform.isIOS) return;
    _registerVoipTokenIfNeeded();
    // DaiDaiの通話が終わる・抜ける時に、システムの通話も閉じる（2026-12-07）。ロック中は
    // 画面が描画されないので、`build`ではなくここで購読する。
    ref.listenManual(activeCallSessionProvider, (previous, next) {
      final before = _sessionCallId(previous);
      if (before != null && before != _sessionCallId(next)) {
        _closeCallKitCall(before);
      }
    });
    FlutterCallkitIncoming.onEvent.listen((event) {
      if (!mounted || event == null) return;
      switch (event) {
        case CallEventActionCallAccept(:final callKitParams):
          _acceptFromCallKit(callKitParams);
        case CallEventActionCallDecline(:final callKitParams):
          _updateCallKitCallStatus(callKitParams.extra, CallStatus.declined);
        case CallEventActionCallEnded(:final callKitParams):
          _updateCallKitCallStatus(callKitParams.extra, CallStatus.ended);
        case CallEventActionDidUpdateDevicePushTokenVoip():
          _registerVoipTokenIfNeeded();
        default:
          break;
      }
    });
    // ロック画面・アプリ終了状態からの応答は、CallKit側の応答操作（スライドで応答）が
    // 上のイベント購読の開始より先に処理され、ACTION_CALL_ACCEPTイベントを取りこぼす
    // ことがある。取りこぼしたイベントは再送されないため、購読を始めた直後に、
    // 既に応答済みの通話が無いか確認して拾う。
    _checkMissedCallKitAccept();
  }

  Future<void> _checkMissedCallKitAccept() async {
    try {
      final calls = await FlutterCallkitIncoming.activeCalls();
      for (final call in calls) {
        if (call.isAccepted) _acceptFromCallKit(call);
      }
    } catch (_) {
      // 次のイベント・起動時に改めて拾われる。
    }
  }

  /// VoIPプッシュのペイロード（`functions/src/index.ts`の`sendVoipPush`呼び出し箇所参照）の
  /// `extra`から、[pendingCallAnswerProvider]へ渡す。使っていないアカウント宛ての着信は、
  /// [_accept]と同じく宛先へ切り替えてから応答する（2026-11-24の仕組みを踏襲）。
  void _acceptFromCallKit(CallKitParams params) {
    if (!mounted) return;
    final extra = params.extra;
    final callId = extra?['callId'] as String?;
    if (callId == null || callId.isEmpty) return;
    final kind = extra?['type'] == 'incoming_group_call' ? 'group' : 'dm';
    final groupId = extra?['groupId'] as String?;
    final recipientId = extra?['recipientId'] as String?;
    _callKitIds[callId] = params.id;
    if (needsAccountSwitch(recipientId, signedInAccountId)) {
      pendingNotificationTarget.value = NotificationTarget(
        kind: NotificationTargetKind.callAnswer,
        recipientId: recipientId!,
        data: {'kind': kind, 'callId': callId, 'groupId': groupId},
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      return;
    }
    _watchCallKitCall(callId, isGroup: kind == 'group');
    ref
        .read(pendingCallAnswerProvider.notifier)
        .set(PendingCallAnswer(kind: kind, callId: callId, groupId: groupId));
  }

  /// 通話のセッションが始まる前に通話が終わった場合（応答と同時に相手が切った等）にも、
  /// システムの通話を残さない。
  void _watchCallKitCall(String callId, {required bool isGroup}) {
    if (_callKitWatches.containsKey(callId)) return;
    _callKitWatches[callId] = isGroup
        ? ref.read(groupCallRepositoryProvider).watchGroupCall(callId).listen((
            call,
          ) {
            if (call == null) _closeCallKitCall(callId);
          }, onError: (_) {})
        : ref.read(callRepositoryProvider).watchCall(callId).listen((call) {
            if (call == null) return;
            if (call.status == CallStatus.ended ||
                call.status == CallStatus.declined ||
                call.status == CallStatus.missed) {
              _closeCallKitCall(callId);
            }
          }, onError: (_) {});
  }

  String? _sessionCallId(ActiveCallSession? session) => switch (session) {
    OneToOneCallSession(:final call) => call.callId,
    GroupCallSession(:final groupCallId) => groupCallId,
    null => null,
  };

  void _closeCallKitCall(String callId) {
    unawaited(_callKitWatches.remove(callId)?.cancel());
    final callKitId = _callKitIds.remove(callId);
    if (callKitId == null) return;
    unawaited(
      FlutterCallkitIncoming.endCallRemotely(callKitId).catchError((Object e) {
        callLog('callkit: close failed $e');
      }),
    );
  }

  /// 一対の通話をCallKitの画面から拒否・終了した時、Firestoreへ反映する
  /// （`WebrtcCallController.decline()`/`hangUp()`と同じ書き込み）。広場（pull型の参加）には
  /// 拒否・終了の概念が無いため対象外。
  Future<void> _updateCallKitCallStatus(
    Map<String, dynamic>? extra,
    CallStatus status,
  ) async {
    if (extra?['type'] != 'incoming_call') return;
    final callId = extra?['callId'] as String?;
    if (callId == null || callId.isEmpty) return;
    try {
      await ref.read(callRepositoryProvider).updateStatus(callId, status);
    } catch (_) {
      // 既に終わっている等の失敗は無視してよい（CallKit側の表示は既に消えている）。
    }
  }

  Future<void> _registerVoipTokenIfNeeded() async {
    if (kIsWeb || !Platform.isIOS) return;
    final userId = signedInAccountId;
    if (userId == null) return;
    try {
      final token = await FlutterCallkitIncoming.getDevicePushTokenVoIP();
      if (token != null && token.isNotEmpty && mounted) {
        await ref
            .read(pushNotificationRepositoryProvider)
            .registerVoipToken(userId, token);
      }
    } catch (_) {
      // ログイン後、`PushNotificationBootstrap`側からも改めて試みる。
    }
  }

  @override
  void dispose() {
    _watch?.cancel();
    _timeout?.cancel();
    for (final sub in _callKitWatches.values) {
      unawaited(sub.cancel());
    }
    super.dispose();
  }

  /// 通話のセッションが始まらないまま呼び出しの時間が過ぎたら（発信側が先に切った等）、閉じる。
  void _armTimeout(RingLaunch ring) {
    if (_timeoutFor == ring.callId) return;
    _timeout?.cancel();
    _timeoutFor = ring.callId;
    _answered = false;
    _timeout = Timer(kCallRingTimeout + const Duration(seconds: 5), () {
      if (!mounted) return;
      if (ref.read(ringLaunchProvider)?.callId == ring.callId) {
        callLog('ring launch: timed out without a session');
        ref.read(ringLaunchProvider.notifier).clear();
      }
    });
  }

  bool _takenOver(RingLaunch ring, ActiveCallSession? session) {
    if (session is OneToOneCallSession) {
      return session.call.callId == ring.callId;
    }
    if (session is GroupCallSession) {
      return session.groupCallId == ring.callId;
    }
    return false;
  }

  /// この着信の通話の状態を見て、続いていなければ全画面を閉じる。
  void _watchCall(RingLaunch ring) {
    if (_watchFor == ring.callId) return;
    _watch?.cancel();
    _watchFor = ring.callId;
    _seenActive = false;
    void check({Call? call, GroupCall? group}) {
      if (!mounted || ref.read(ringLaunchProvider)?.callId != ring.callId) {
        return;
      }
      if (shouldClearRingLaunch(
        isGroup: ring.isGroup,
        callId: ring.callId,
        call: call,
        activeGroupCall: group,
        seenActive: _seenActive,
      )) {
        callLog('ring launch: call no longer ringing; closing');
        ref.read(ringLaunchProvider.notifier).clear();
        return;
      }
      if (call != null || group != null) _seenActive = true;
    }

    if (ring.isGroup) {
      // 通話は寄合ごとに別々の為、広場のidではなく通話のidで購読する（2026-12-06）。
      _watch = ref
          .read(groupCallRepositoryProvider)
          .watchGroupCall(ring.callId)
          .listen((g) => check(group: g), onError: (_) {});
    } else {
      _watch = ref
          .read(callRepositoryProvider)
          .watchCall(ring.callId)
          .listen((c) => check(call: c), onError: (_) {});
    }
  }

  void _accept(RingLaunch ring) {
    setState(() => _answered = true);
    // 使っていないアカウント宛ての着信は、宛先へ切り替えてから応答する（2026-11-24、
    // `PushNotificationBootstrap`が切り替える）。
    if (needsAccountSwitch(ring.recipientId, signedInAccountId)) {
      pendingNotificationTarget.value = NotificationTarget(
        kind: NotificationTargetKind.callAnswer,
        recipientId: ring.recipientId!,
        data: {
          'kind': ring.kind,
          'callId': ring.callId,
          'groupId': ring.groupId,
        },
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      return;
    }
    // セッションが始まり次第、既存の仕組み（着信通知の「応答」と同じ）が自動で応答する。
    ref
        .read(pendingCallAnswerProvider.notifier)
        .set(
          PendingCallAnswer(
            kind: ring.kind,
            callId: ring.callId,
            groupId: ring.groupId,
          ),
        );
  }

  void _decline(RingLaunch ring) {
    // 使っていないアカウント宛ての着信は、今のアカウントの権限では拒否を書き込めない
    // （通話の状態を更新できるのは当事者だけ）。全画面を閉じるだけにする（2026-11-24）。
    final otherAccount = needsAccountSwitch(
      ring.recipientId,
      signedInAccountId,
    );
    if (!ring.isGroup && !otherAccount) {
      // セッションが無いまま拒否する時は、通話の状態を直接書き換える。
      ref
          .read(callRepositoryProvider)
          .updateStatus(ring.callId, CallStatus.declined)
          .catchError((_) {});
    }
    ref.read(ringLaunchProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final ring = ref.watch(ringLaunchProvider);
    final session = ref.watch(activeCallSessionProvider);
    // 引き継いだ通話のセッションが終わった（キャンセル等）ら、全画面を出し直さず閉じる。
    ref.listen(activeCallSessionProvider, (previous, next) {
      final current = ref.read(ringLaunchProvider);
      if (current != null && next == null && _takenOver(current, previous)) {
        ref.read(ringLaunchProvider.notifier).clear();
      }
    });
    if (ring == null) {
      _timeoutFor = null;
      _watch?.cancel();
      _watch = null;
      _watchFor = null;
      return const SizedBox.shrink();
    }
    _armTimeout(ring);
    _watchCall(ring);
    // 同じ通話のセッションが始まったら、そちらの表示へ引き継ぐ。
    if (_takenOver(ring, session)) return const SizedBox.shrink();
    return Positioned.fill(
      child: PointerInterceptor(
        child: IncomingCallFullScreen(
          avatar: _RingAvatar(name: ring.callerName, iconUrl: ring.iconUrl),
          title: Text(
            ring.callerName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          isVideo: ring.isVideo,
          onDecline: () => _decline(ring),
          onAccept: _answered ? null : () => _accept(ring),
        ),
      ),
    );
  }
}

/// 通知に載っていたアイコンと呼び名から作る、相手のアイコン（半径64）。
class _RingAvatar extends StatelessWidget {
  const _RingAvatar({required this.name, required this.iconUrl});

  final String name;
  final String? iconUrl;

  @override
  Widget build(BuildContext context) {
    final url = iconUrl;
    return appCircleAvatar(
      context,
      radius: 64,
      backgroundColor: Colors.grey.shade800,
      foregroundImage: url == null || url.isEmpty
          ? null
          : cachedNetworkImage(url),
      child: Text(
        name.isEmpty ? '?' : name.characters.first,
        style: const TextStyle(color: Colors.white, fontSize: 44),
      ),
    );
  }
}
