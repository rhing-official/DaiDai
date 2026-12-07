import 'call_log.dart';
import 'audio_route.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../models/call.dart';
import '../../models/sound_preset.dart';
import '../../providers/bgm_preferences_provider.dart';
import 'bgm/bgm_queue.dart';
import '../../providers/join_video_camera_on_provider.dart';
import '../../providers/call_sound_enabled_provider.dart';
import '../../providers/calling_sound_provider.dart';
import '../../providers/chat_navigation_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/ringtone_sound_provider.dart';
import '../../repositories/call_repository.dart';
import 'rtc_config.dart';
import '../../repositories/group_call_repository.dart';
import 'webrtc_call_controller.dart';
import 'webrtc_group_call_controller.dart';

/// 進行中の通話1件（1対1/広場のどちらか）。従来は`CallScreen`/
/// `GroupCallScreen`が`initState`でコントローラーを生成し`dispose`で
/// 破棄していた（＝通話の寿命が画面のマウント状態に紐づいていた）が、
/// PC埋め込み表示・ピン留めミニ表示・モバイルのドック化に対応する為、
/// コントローラーの所有者をこの[activeCallSessionProvider]（画面をまたいで
/// 生存する）へ移した（2026-08-19、通話UIの再設計に伴う）。
///
/// 通話中の細かい状態（ミュート・映像on/off等）は[controllerListenable]
/// （実体は各コントローラー自身、`ChangeNotifier`）を`ListenableBuilder`で
/// 直接listenして拾う（Riverpodの`state`はセッションの生成/終了/ドック状態
/// だけを表し、ミュート等の変化のたびに再代入はしない）。
sealed class ActiveCallSession {
  const ActiveCallSession({
    required this.conversation,
    required this.minimized,
  });

  /// この通話がどの会話（一対/広場）に属するか。埋め込み表示・ピン留め
  /// ミニ表示が「今その会話を見ているか」を判定するのに使う。
  final ViewedConversation conversation;

  /// モバイルで下スワイプしてドック（ミニ化）したか。
  final bool minimized;

  Listenable get controllerListenable;

  /// 通話の実体（コントローラー）。ミニ表示の切り替え（[copyWithMinimized]）でセッションの
  /// オブジェクトは入れ替わるが、これは同じ通話の間は変わらない。同じ通話かの判定に使う。
  Object get controllerKey;
  bool get isVideoLocallyOn;
  bool get hasAnyRemoteVideoOn;
  bool get hasEnded;
  Future<void> endCall();
  ActiveCallSession copyWithMinimized(bool value);
}

class OneToOneCallSession extends ActiveCallSession {
  OneToOneCallSession({
    required this.controller,
    required this.call,
    required this.isCaller,
    bool minimized = false,
  }) : super(conversation: ViewedDm(call.dmId), minimized: minimized);

  final WebrtcCallController controller;
  final Call call;
  final bool isCaller;

  String get currentUserId => isCaller ? call.callerId : call.calleeId;

  @override
  Listenable get controllerListenable => controller;

  @override
  Object get controllerKey => controller;

  @override
  bool get isVideoLocallyOn => controller.isVideo;

  @override
  bool get hasAnyRemoteVideoOn => controller.remoteIsVideo;

  @override
  bool get hasEnded => controller.state == CallConnectionState.ended;

  @override
  Future<void> endCall() => controller.hangUp();

  @override
  OneToOneCallSession copyWithMinimized(bool value) => OneToOneCallSession(
    controller: controller,
    call: call,
    isCaller: isCaller,
    minimized: value,
  );
}

class GroupCallSession extends ActiveCallSession {
  GroupCallSession({
    required this.controller,
    required this.groupCallId,
    required this.groupId,
    bool minimized = false,
  }) : super(conversation: ViewedGroup(groupId), minimized: minimized);

  final WebrtcGroupCallController controller;
  final String groupCallId;
  final String groupId;

  @override
  Listenable get controllerListenable => controller;

  @override
  Object get controllerKey => controller;

  @override
  bool get isVideoLocallyOn => controller.isVideo;

  @override
  bool get hasAnyRemoteVideoOn =>
      controller.remoteParticipants.any((p) => p.isVideo);

  @override
  bool get hasEnded => controller.state == GroupCallConnectionState.ended;

  @override
  Future<void> endCall() => controller.leave();

  @override
  GroupCallSession copyWithMinimized(bool value) => GroupCallSession(
    controller: controller,
    groupCallId: groupCallId,
    groupId: groupId,
    minimized: value,
  );
}

/// 2つのセッションが同じ通話か（コントローラーが同一か、2026-11-18）。ミニ表示にすると
/// セッションのオブジェクトが入れ替わる（[ActiveCallSession.copyWithMinimized]）ため、
/// オブジェクトの同一では判定できない。
bool isSameCallSession(ActiveCallSession? a, ActiveCallSession? b) =>
    a != null && b != null && identical(a.controllerKey, b.controllerKey);

class ActiveCallSessionNotifier extends Notifier<ActiveCallSession?> {
  CachedIceServersLoader? _iceServersLoader;

  /// TURNの認証情報を使い回す取得元（[CachedIceServersLoader]）。
  CachedIceServersLoader get _cachedLoader =>
      _iceServersLoader ??= CachedIceServersLoader(
        ref.read(turnCredentialsRepositoryProvider).fetchIceServers,
      );

  IceServersLoader get _loader => _cachedLoader.call;

  /// 通話の前にTURNの認証情報を取得しておく（2026-11-03）。以前は通話の開始時に初めて
  /// 取得していた為、Cloud Functionsの起動待ちの分だけ接続が遅れた。1時間は使い回す。
  /// 失敗は無視する（通話の開始時に改めて試し、取得できなければSTUNだけで続ける）。
  void _prefetchIceServers() {
    try {
      _cachedLoader.prefetch();
    } catch (_) {
      // 未ログイン等。通話の開始時に改めて試す。
    }
  }

  @override
  ActiveCallSession? build() {
    // 起動直後に呼ばれるのはここだけ（通話画面は後から`startOneToOne`/`startGroup`）。
    Future.microtask(_prefetchIceServers);
    // BGMの前回の状態（音量・再生順）を、通話の前に読み込んでおく。
    ref.read(bgmPreferencesProvider);
    return null;
  }

  /// 最後に再生していた曲と位置を、端末にだけ保存する（アカウントへは書かない）。
  void _saveBgmLastPlayed(BgmLastPlayed last) {
    ref.read(bgmPreferencesProvider.notifier).saveLastPlayed(last);
  }

  /// BGMの音量・再生順の変更を、端末とアカウントへ保存する。
  void _saveBgmPreferences(double volume, BgmPlayOrder order) {
    ref
        .read(bgmPreferencesProvider.notifier)
        .save(volume: volume, order: order);
  }

  /// 1対1通話を開始/参加する。既に同じ通話にアタッチ済みならそのまま返す
  /// （冪等）。
  OneToOneCallSession startOneToOne({
    required Call call,
    required bool isCaller,
    required CallRepository callRepository,
  }) {
    _prefetchIceServers();
    final current = state;
    if (current is OneToOneCallSession && current.call.callId == call.callId) {
      return current;
    }
    // 別の通話が残っている時は、上書きして古いコントローラー（接続・購読）を漏らさず、
    // 先に終了させる。固まって`active`のまま残った通話の上に、同じ相手の新しい通話が
    // 来た時に二重通話になる不具合の対策（2026-11-13）。
    _endStaleSession(current);
    final controller = WebrtcCallController(
      call: call,
      isCaller: isCaller,
      callRepository: callRepository,
      iceServersLoader: _loader,
      joinWithCamera: ref.read(joinVideoCameraOnProvider),
      bgmPreferences: ref.read(bgmPreferencesProvider),
      onBgmPreferencesChanged: _saveBgmPreferences,
      onBgmLastPlayedChanged: _saveBgmLastPlayed,
    );
    final session = OneToOneCallSession(
      controller: controller,
      call: call,
      isCaller: isCaller,
    );
    controller.addListener(() => _onControllerChanged(session));
    controller.initialize();
    if (isCaller) {
      if (ref.read(callRingbackEnabledProvider)) {
        final callingSource = SoundCategory.calling.resolveSource(
          ref.read(callingSoundProvider),
        );
        controller.soundPlayer.startCallingLoop(callingSource);
      }
    } else if (ref.read(callRingtoneEnabledProvider)) {
      final ringtoneSource = SoundCategory.ringtone.resolveSource(
        ref.read(ringtoneSoundProvider),
      );
      // おやすみモード中の通常の発信は鳴らさない（2026-11-25）。
      callLog('1:1 incoming urgent=${call.urgent}');
      unawaited(() async {
        final ring = await shouldRingInApp(urgent: call.urgent);
        // 判定を待つ間に自動応答していたら鳴らさない。
        if (ring && !controller.accepting && !session.hasEnded) {
          await controller.soundPlayer.startRingtoneLoop(ringtoneSource);
        }
      }());
    }
    state = session;
    return session;
  }

  /// 広場通話を開始/参加する。既に同じ通話にアタッチ済みならそのまま返す。
  GroupCallSession startGroup({
    required String groupCallId,
    required String groupId,
    required AppUser currentUser,
    required bool isVideo,
    required GroupCallRepository groupCallRepository,
  }) {
    _prefetchIceServers();
    final current = state;
    if (current is GroupCallSession && current.groupCallId == groupCallId) {
      return current;
    }
    _endStaleSession(current);
    final controller = WebrtcGroupCallController(
      groupCallId: groupCallId,
      currentUser: currentUser,
      // 設定でカメラをオフにして入る場合は、音声のみで入る（通話中にオンに出来る）。
      isVideo: isVideo && ref.read(joinVideoCameraOnProvider),
      groupCallRepository: groupCallRepository,
      iceServersLoader: _loader,
      bgmPreferences: ref.read(bgmPreferencesProvider),
      onBgmPreferencesChanged: _saveBgmPreferences,
      onBgmLastPlayedChanged: _saveBgmLastPlayed,
    );
    final session = GroupCallSession(
      controller: controller,
      groupCallId: groupCallId,
      groupId: groupId,
    );
    controller.addListener(() => _onControllerChanged(session));
    controller.initialize();
    state = session;
    return session;
  }

  /// 新しい通話を始める前に、残っている別の通話を終了させる。終了は`ended`化を検知した
  /// [_onControllerChanged]が破棄まで行う（呼び出し側は待たない）。
  void _endStaleSession(ActiveCallSession? current) {
    if (current == null || current.hasEnded) return;
    unawaited(current.endCall());
    if (state == current) state = null;
  }

  /// 着信を受けてよいか。今の通話が無い、または同じ会話（相手）の古い通話なら受ける。
  /// 別の会話で通話中なら受けない（通話中の通話を切らない）。
  bool canAcceptIncomingOneToOne(Call call) {
    final current = state;
    if (current == null || current.hasEnded) return true;
    if (current is OneToOneCallSession) {
      // 同じ会話でも、別の寄合の通話は受けない（寄合ごとに別々で、同時に入れるのは1つだけ、
      // 2026-12-06）。同じ寄合の古い通話の上に来た新しい通話は受ける。
      return current.call.callId == call.callId ||
          (current.call.dmId == call.dmId &&
              current.call.roomId == call.roomId);
    }
    return false;
  }

  void _onControllerChanged(ActiveCallSession session) {
    // 通話が既に別のセッションへ入れ替わっている（＝このリスナーは古い
    // コントローラーのもの）場合は何もしない。
    if (!isSameCallSession(state, session)) return;
    if (session.hasEnded) _teardown(session);
  }

  Future<void> _teardown(ActiveCallSession session) async {
    if (isSameCallSession(state, session)) state = null;
    switch (session) {
      case OneToOneCallSession(:final controller):
        // 停止の完了を待ってから破棄する（2026-09-12変更）。以前は
        // stopRingtone()をawaitせずdispose()していた為、特にWebで
        // 停止要求が反映される前にプレイヤーごと破棄され、音が鳴り
        // 続けてしまう競合状態があった。
        await controller.soundPlayer.stopRingtone();
        // `notifyListeners`の最中（このリスナー自身がそれを監視している）に同期的に
        // disposeすると、リスナー一覧を反復中に空にしてしまい`RangeError`で通知が
        // 途中で止まる（広場側で2026-11-12に発見・修正した競合と同種、画面共有中の
        // 再ネゴシエーションで踏みやすいと判明した為、2026-11-23に1対1側にも対策）。
        await Future<void>.delayed(Duration.zero);
        controller.dispose();
      case GroupCallSession(:final controller):
        // `notifyListeners`の最中（`leave()`・終了の検知）にこの関数が呼ばれるため、その場で
        // `dispose`するとリスナーの一覧が通知の途中で空になり、リリース版では`RangeError`で
        // 画面へ通知が届かず、通話画面が閉じなくなる（2026-11-12）。通知が終わってから破棄する。
        await Future<void>.delayed(Duration.zero);
        controller.dispose();
    }
  }

  /// 通話を終了する（1対1: 切断、広場: 退出）。実際のセッション破棄は
  /// コントローラー側の状態がended化するのを検知した[_onControllerChanged]
  /// が行う。
  Future<void> endCall() async {
    final session = state;
    if (session == null) return;
    await session.endCall();
  }

  /// 別の通話へ切り替える為に終えた通話の実体。
  Object? _endedForSwitch;

  /// 別の通話へ切り替える為に[session]を終了する。この通話の終了では、寄合へ飛ばない
  /// （`CallEndJump`）。飛ぶと、切り替えの途中の画面や、新しい通話画面が閉じる（2026-12-07）。
  Future<void> endForSwitch(ActiveCallSession session) {
    _endedForSwitch = session.controllerKey;
    return session.endCall();
  }

  bool wasEndedForSwitch(ActiveCallSession session) =>
      identical(_endedForSwitch, session.controllerKey);

  void setMinimized(bool value) {
    final session = state;
    if (session == null || session.minimized == value) return;
    state = session.copyWithMinimized(value);
  }
}

/// 通話中の通知のタップで、通話画面を開き直すか（2026-11-18）。通話が続いていて、ミニ表示の間
/// だけ。通話画面が既に開いている時は、二重に開かない。
bool shouldReopenCallFromNotification(ActiveCallSession? session) =>
    session != null && !session.hasEnded && session.minimized;

final activeCallSessionProvider =
    NotifierProvider<ActiveCallSessionNotifier, ActiveCallSession?>(
      ActiveCallSessionNotifier.new,
    );

/// PC・Webで通話画面（`CallOverlay`、今の画面の上に重ねる層）を開いているか
/// （2026-10-23）。発信・広場への参加では通話の開始と同時に開き、1対1の着信は
/// 応答前はミニ表示の拒否/応答のままにして、応答した時に開く。閉じても通話は
/// 続き、右上のミニ表示になる。通話が終わる・別の通話に変わると初期値へ戻る。
class CallOverlayOpenNotifier extends Notifier<bool> {
  @override
  bool build() {
    // 通話が入れ替わった時だけ作り直す（ドック状態の変更では閉じ直さない）。
    ref.watch(activeCallSessionProvider.select((s) => s?.controllerListenable));
    final session = ref.read(activeCallSessionProvider);
    final incoming = session is OneToOneCallSession && !session.isCaller;
    return session != null && !incoming;
  }

  void open() => state = true;
  void close() => state = false;
}

final callOverlayOpenProvider = NotifierProvider<CallOverlayOpenNotifier, bool>(
  CallOverlayOpenNotifier.new,
);
