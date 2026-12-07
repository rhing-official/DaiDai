import 'audio_route.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../models/app_user.dart';
import '../../models/group_call.dart';
import '../../models/sound_preset.dart';
import '../../providers/call_answer_providers.dart';
import '../../providers/group_call_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/ring_launch_provider.dart';
import '../../providers/call_sound_enabled_provider.dart';
import '../../providers/ringtone_sound_provider.dart';
import '../../router/app_router.dart';
import '../../utils/auto_dismiss_banner.dart';
import '../../utils/platform_info.dart';
import '../../models/profile_card.dart' show ImageFocal;
import '../../widgets/focal_circle_avatar.dart';
import '../../widgets/nav_chip.dart';
import 'active_call_session.dart';
import 'urgent_call.dart';
import 'call_banner_card.dart';
import 'call_log.dart';
import 'call_ring_timeout.dart';
import 'call_sound_player.dart';
import '../../l10n/strings.dart';
import '../../l10n/vocabulary.dart';

/// アプリ全体で、自分がメンバーになっている広場の新規通話開始を監視し、
/// バナー表示＋着信音（3コールのみ）で知らせる。1対1の[IncomingCallListener]と
/// 異なり、グループ通話は「進行中の通話に途中から参加する」プル型設計で
/// 着信の概念自体が無い為、フルスクリーンの着信画面には遷移させず、
/// バナーをタップした時だけ確認無しでそのまま通話に参加する。
/// HomeScreenの上位でIncomingCallListenerと並べてラップして使う。
class GroupIncomingCallListener extends ConsumerStatefulWidget {
  const GroupIncomingCallListener({
    required this.currentUser,
    required this.child,
    super.key,
  });

  final AppUser currentUser;
  final Widget child;

  @override
  ConsumerState<GroupIncomingCallListener> createState() =>
      _GroupIncomingCallListenerState();
}

class _GroupIncomingCallListenerState
    extends ConsumerState<GroupIncomingCallListener> {
  final _soundPlayer = CallSoundPlayer();
  Set<String> _knownCallIds = {};
  bool _seeded = false;
  Timer? _errorBannerTimer;

  /// バナー毎の「応答が無ければ自動で閉じる」タイマー（[kCallRingTimeout]）。
  final Map<String, Timer> _ringTimers = {};

  /// バナー毎の、通話の参加者の監視。自分のアカウントが別の端末で参加したら、この端末のバナーを閉じる。
  final Map<String, StreamSubscription<List<CallParticipant>>>
  _participantSubs = {};

  @override
  void initState() {
    super.initState();
    // バナー（最前面の[GroupCallBannerOverlay]）からの操作を受ける。
    // ビルド中にプロバイダーを書き換えないようフレーム後に登録する。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notifier = ref.read(groupCallBannersProvider.notifier);
      notifier.onJoin = _joinCall;
      notifier.onDismissed = () => unawaited(_soundPlayer.stopRingtone());
    });
  }

  @override
  void dispose() {
    for (final timer in _ringTimers.values) {
      timer.cancel();
    }
    _ringTimers.clear();
    for (final sub in _participantSubs.values) {
      unawaited(sub.cancel());
    }
    _participantSubs.clear();
    _soundPlayer.dispose();
    _errorBannerTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 着信通知の「参加」で開かれた時は、その広場の通話へ自動で参加する（2026-11-12）。
    // 通話の一覧が読み込まれていなければ、届いた時に参加する。
    void joinPendingAnswer(List<GroupCall> calls) {
      final pending = ref.read(pendingCallAnswerProvider);
      if (pending == null || !pending.isGroup) return;
      final match = calls.where((c) => c.groupCallId == pending.callId);
      callLog(
        'group answer: pending=${pending.callId} calls=${calls.length} '
        'matched=${match.isNotEmpty}',
      );
      if (match.isEmpty) return;
      ref.read(pendingCallAnswerProvider.notifier).clear();
      _joinCall(match.first);
    }

    // 着信の全画面（応答/拒否）が同じ広場通話を出している間は、バナーは要らない（2026-11-18）。
    // バナーが先に出ていたら外す。
    ref.listen(ringLaunchProvider, (previous, next) {
      if (next == null || !next.isGroup) return;
      _expireBanner(next.callId);
    });

    ref.listen(pendingCallAnswerProvider, (previous, next) {
      if (next == null || !next.isGroup) return;
      final calls = ref
          .read(activeGroupCallsForUserProvider(widget.currentUser.userId))
          .asData
          ?.value;
      if (calls != null) joinPendingAnswer(calls);
    });

    ref.listen(activeGroupCallsForUserProvider(widget.currentUser.userId), (
      previous,
      next,
    ) {
      // 読み込み中・エラーの間は何もしない。空の一覧を「初回」としてシードしてしまうと、
      // 実データが届いた時に、既に進行中の通話が全て「新しく始まった」扱いになり、
      // バナーと着信音が出た（2026-11-03）。
      final data = next.asData;
      if (data == null) return;
      final calls = data.value;
      joinPendingAnswer(calls);
      final currentIds = calls.map((c) => c.groupCallId).toSet();

      // 初回スナップショットは、既に進行中だった通話を「新規開始」と
      // 誤検知しないよう無音でシードする
      // （webrtc_group_call_controller.dartの_hasReceivedFirstSnapshotと同じ考え方）。
      if (!_seeded) {
        _seeded = true;
        _knownCallIds = currentIds;
        return;
      }

      final newIds = currentIds.difference(_knownCallIds);
      _knownCallIds = currentIds;

      final hadBanners = ref.read(groupCallBannersProvider).isNotEmpty;
      ref.read(groupCallBannersProvider.notifier).retainOnly(currentIds);
      // 通話が終わってバナーが消えたら、鳴りかけの着信音も止める。
      if (hadBanners && ref.read(groupCallBannersProvider).isEmpty) {
        unawaited(_soundPlayer.stopRingtone());
      }

      for (final call in calls) {
        if (!newIds.contains(call.groupCallId)) continue;
        if (call.initiatorId == widget.currentUser.userId) continue;
        // 始まってから時間が経った通話（放棄されて`active`のまま残ったもの等）は鳴らさない。
        if (!isCallRingFresh(createdAt: call.createdAt, now: DateTime.now())) {
          continue;
        }
        _handleNewCall(call);
      }
    });

    return widget.child;
  }

  /// 着信の全画面が、この通話を既に出している（バナーも着信音も要らない）か。
  bool _shownFullScreen(GroupCall call) =>
      ref.read(ringLaunchProvider)?.callId == call.groupCallId;

  Future<void> _handleNewCall(GroupCall call) async {
    if (_shownFullScreen(call)) return;
    final group = await ref
        .read(groupRepositoryProvider)
        .getGroup(call.groupId);
    if (!mounted || _shownFullScreen(call)) return;
    ref
        .read(groupCallBannersProvider.notifier)
        .add(
          PendingGroupCallBanner(
            call: call,
            groupName: group?.name ?? ref.read(vocabularyProvider).plaza,
            iconUrl: group?.profileCard?.iconUrl,
            iconFocal: group?.profileCard?.iconFocal,
          ),
        );
    _ringTimers[call.groupCallId]?.cancel();
    _ringTimers[call.groupCallId] = Timer(
      kCallRingTimeout,
      () => _expireBanner(call.groupCallId),
    );
    _participantSubs[call.groupCallId]?.cancel();
    _participantSubs[call.groupCallId] = ref
        .read(groupCallRepositoryProvider)
        .watchParticipants(call.groupCallId)
        .listen((participants) {
          if (participants.any((p) => p.userId == widget.currentUser.userId)) {
            _expireBanner(call.groupCallId);
          }
        }, onError: (_) {});
    if (ref.read(callRingtoneEnabledProvider)) {
      final ringtoneSource = SoundCategory.ringtone.resolveSource(
        ref.read(ringtoneSoundProvider),
      );
      // おやすみモード中の通常の発信は鳴らさない（2026-11-25）。
      unawaited(() async {
        if (!await shouldRingInApp(urgent: call.urgent)) return;
        // 判定を待つ間に、参加した・閉じた時は鳴らさない（2026-12-07）。
        if (!mounted ||
            !ref
                .read(groupCallBannersProvider)
                .any((b) => b.call.groupCallId == call.groupCallId)) {
          return;
        }
        await _soundPlayer.playRingtoneTimes(3, ringtoneSource);
      }());
    }
  }

  /// 応答が無今ま[kCallRingTimeout]が経ったバナーを閉じ、他に出ているバナーが
  /// 無ければ着信音も止める。
  void _expireBanner(String groupCallId) {
    _ringTimers.remove(groupCallId)?.cancel();
    unawaited(_participantSubs.remove(groupCallId)?.cancel());
    if (!mounted) return;
    final notifier = ref.read(groupCallBannersProvider.notifier);
    final wasShown = ref
        .read(groupCallBannersProvider)
        .any((b) => b.call.groupCallId == groupCallId);
    if (!wasShown) return;
    notifier.remove(groupCallId);
    if (ref.read(groupCallBannersProvider).isEmpty) {
      unawaited(_soundPlayer.stopRingtone());
    }
  }

  Future<void> _joinCall(GroupCall call) async {
    callLog('group join: start ${call.groupCallId} mounted=$mounted');
    // 同時に入れる通話は1つだけ（2026-12-06）。別の通話に入っている時は、黙って切らず、
    // 切り替える確認を出す。やめた時は、バナーを残す。
    final ongoing = ref.read(activeCallSessionProvider);
    if (ongoing != null &&
        !ongoing.hasEnded &&
        !(ongoing is GroupCallSession &&
            ongoing.groupCallId == call.groupCallId)) {
      final navContext = ref
          .read(goRouterProvider)
          .routerDelegate
          .navigatorKey
          .currentContext;
      if (navContext == null ||
          !await confirmSwitchCall(navContext, ref.read(appStringsProvider))) {
        return;
      }
      await ref.read(activeCallSessionProvider.notifier).endForSwitch(ongoing);
      if (!mounted) return;
    }
    // 参加（応答）したら着信音を止める（2026-10-13、以前は3回鳴り終わるまで
    // 鳴り続けていた）。
    ref.read(groupCallBannersProvider.notifier).remove(call.groupCallId);
    unawaited(_participantSubs.remove(call.groupCallId)?.cancel());
    unawaited(_soundPlayer.stopRingtone());

    final groupCallRepository = ref.read(groupCallRepositoryProvider);
    final participants = await groupCallRepository
        .watchParticipants(call.groupCallId)
        .first;
    callLog(
      'group join: participants=${participants.length}/${call.maxParticipants}',
    );
    if (participants.length >= call.maxParticipants) {
      if (mounted) {
        _errorBannerTimer = showAutoDismissBanner(
          context,
          message: ref
              .read(appStringsProvider)
              .callFullMessageTemplate(call.maxParticipants),
          previousTimer: _errorBannerTimer,
        );
      }
      return;
    }

    if (!mounted) return;
    // セッションは先に作っておく（2026-11-23、画面遷移の前。モバイルで
    // `/group-call`をpushした直後の`GroupCallScreen.initState`内で作ると、
    // ウィジェット構築中の書き込みになりRiverpodの「ビルド中にプロバイダーを
    // 変更しようとした」というエラーで落ちる。`startGroup`は同じ通話になら
    // 冪等なので、ここで作っておけば`initState`側は既存のセッションを
    // 読むだけになり安全）。
    ref
        .read(activeCallSessionProvider.notifier)
        .startGroup(
          groupCallId: call.groupCallId,
          groupId: call.groupId,
          currentUser: widget.currentUser,
          isVideo: call.isVideo,
          groupCallRepository: groupCallRepository,
        );
    // モバイルのみ全画面の/group-callへpushする。PCでは全画面ルートを
    // 使わず、通話セッションを直接開始するだけにする（2026-08-19変更）。
    // 参加と同時に`CallOverlay`が今の画面の上に通話画面を重ねて表示し、
    // 閉じると右上のミニ表示（`PinnedCallOverlay`）になる（2026-10-23）。
    if (isMobileCallPlatform) {
      ref
          .read(goRouterProvider)
          .push(
            '/group-call',
            extra: GroupCallArgs(
              groupCallId: call.groupCallId,
              groupId: call.groupId,
              currentUser: widget.currentUser,
              isVideo: call.isVideo,
            ),
          );
    }
  }
}

/// 参加を促すバナー1件（広場の通話の開始通知）。
class PendingGroupCallBanner {
  const PendingGroupCallBanner({
    required this.call,
    required this.groupName,
    this.iconUrl,
    this.iconFocal,
  });
  final GroupCall call;
  final String groupName;

  /// 広場のプロフィールカードのアイコン（未設定ならnull、2026-10-23）。
  final String? iconUrl;
  final ImageFocal? iconFocal;
}

/// 表示中の広場通話バナー（2026-10-13）。描画は`main.dart`の最前面
/// （[GroupCallBannerOverlay]）で行い、検知・着信音・参加の処理は
/// [GroupIncomingCallListener]が行う。バナーが語らい一覧のルートの中にあると、
/// 別のルートやボタンの下に隠れてしまっていた。
class GroupCallBannersNotifier extends Notifier<List<PendingGroupCallBanner>> {
  @override
  List<PendingGroupCallBanner> build() => const [];

  void add(PendingGroupCallBanner banner) => state = [...state, banner];

  void remove(String groupCallId) => state = [
    for (final b in state)
      if (b.call.groupCallId != groupCallId) b,
  ];

  void retainOnly(Set<String> groupCallIds) => state = [
    for (final b in state)
      if (groupCallIds.contains(b.call.groupCallId)) b,
  ];

  /// バナーを押した時の参加処理（リスナーが登録）。
  void Function(GroupCall call)? onJoin;

  /// バナーを閉じた時の処理（リスナーが登録、着信音を止める）。
  void Function()? onDismissed;
}

final groupCallBannersProvider =
    NotifierProvider<GroupCallBannersNotifier, List<PendingGroupCallBanner>>(
      GroupCallBannersNotifier.new,
    );

/// 最前面に重ねる広場通話バナー。全ルート・ボタン・通話ミニ表示より上に出る。
/// 上スワイプ（又は×）で閉じ、閉じたら着信音も止める。
class GroupCallBannerOverlay extends ConsumerWidget {
  const GroupCallBannerOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banners = ref.watch(groupCallBannersProvider);
    if (banners.isEmpty) return const SizedBox.shrink();
    final notifier = ref.read(groupCallBannersProvider.notifier);
    final top = MediaQuery.paddingOf(context).top + 8;
    // コンピューターでは横いっぱいに広げず、左上に幅を絞って表示する
    // （2026-10-13）。スマホ・タブレットは従来どおり横幅いっぱい。
    final isComputer = classifyDevice(context) == DeviceClass.computer;
    return Positioned(
      top: top,
      // 左端のメニュー（ナビチップ）の列にかからないよう、その幅の分だけ右へ
      // ずらす（コンピューターのみ）。
      left: isComputer ? kNavChipSize + kNavChipMargin * 2 + 8 : 8,
      right: isComputer ? null : 8,
      width: isComputer ? 380 : null,
      child: PointerInterceptor(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final banner in banners)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Dismissible(
                  key: ValueKey('group-call-banner-${banner.call.groupCallId}'),
                  direction: DismissDirection.up,
                  onDismissed: (_) {
                    notifier.remove(banner.call.groupCallId);
                    notifier.onDismissed?.call();
                  },
                  child: _GroupCallBanner(
                    groupName: banner.groupName,
                    isVideo: banner.call.isVideo,
                    iconUrl: banner.iconUrl,
                    iconFocal: banner.iconFocal,
                    onTap: () => notifier.onJoin?.call(banner.call),
                    onDismiss: () {
                      notifier.remove(banner.call.groupCallId);
                      notifier.onDismissed?.call();
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 広場通話の参加バナー。見た目は一対の着信バナーと共通の[CallBannerCard]
/// （2026-10-23統一）。本体のタップで参加、×で閉じる。
class _GroupCallBanner extends ConsumerWidget {
  const _GroupCallBanner({
    required this.groupName,
    required this.isVideo,
    required this.onTap,
    required this.onDismiss,
    this.iconUrl,
    this.iconFocal,
  });

  final String groupName;
  final bool isVideo;
  final String? iconUrl;
  final ImageFocal? iconFocal;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CallBannerCard(
      isVideo: isVideo,
      onAccept: onTap,
      onDecline: onDismiss,
      avatarBuilder: (foreground) => FocalCircleAvatar(
        url: iconUrl,
        focal: iconFocal,
        radius: 20,
        foregroundColor: foreground,
        fallback: const Icon(Icons.groups),
      ),
      titleBuilder: (style) => Text(
        groupName,
        style: style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
