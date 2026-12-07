import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/app_user.dart';
import '../../models/direct_message.dart';
import '../../models/group.dart';
import '../../providers/chat_navigation_providers.dart';
import '../../providers/repository_providers.dart';
import '../../utils/notification_target.dart';
import '../../utils/open_conversation.dart';
import '../../router/back_stack.dart' show backStackControllerProvider;

/// プッシュ通知タップ時、`dmId`/`groupId`（＋任意の`roomId`）だけから
/// 該当の語らいを開くための解決役（2026-09-02追加）。
///
/// `app_router.dart`の既存の`/chat/dm`・`/chat/group`ルートは、TalksTab側で
/// 既に取得済みの`AppUser`・`DirectMessage`/`Group`オブジェクト一式を
/// `state.extra`で受け取る設計の為、通知タップ（cold start含む）のように
/// ID単体しか持たない場面では使えない。ここでは対象の一対/広場を取得し、
/// 寄合が有効か確認してから、語らいタブへ「この会話を開いて」と伝える
/// （[openDmInTalks]/[openGroupInTalks]）。以前はここで`DmChatPane`/
/// `GroupChatPane`を直接フルスクリーン表示していたが、設定した語らい
/// レイアウト（アイコン＋寄合一覧・左右分割）が無視される為、語らいタブ
/// 経由に変更した（2026-10-11）。取得出来ない会話（削除済み・自分が参加者で
/// ない）はホームへ戻す。
class NotificationChatOpener extends ConsumerStatefulWidget {
  const NotificationChatOpener({
    required this.currentUser,
    required this.isDm,
    required this.conversationId,
    required this.roomId,
    this.recipientId,
    super.key,
  });

  final AppUser currentUser;
  final bool isDm;
  final String conversationId;

  /// 通知ペイロード由来のroomId（無効・未指定なら語らいタブ側の既定
  /// ＝最後に開いた寄合（無ければ先頭）にフォールバック）。
  final String? roomId;

  /// 通知の宛先のアカウントのid（Webの通知クリックのURLの`recipientId`）。今のアカウントと
  /// 違う時は、宛先へ切り替えてから開く（2026-11-24）。古い通知には無い。
  final String? recipientId;

  @override
  ConsumerState<NotificationChatOpener> createState() =>
      _NotificationChatOpenerState();
}

class _NotificationChatOpenerState
    extends ConsumerState<NotificationChatOpener> {
  @override
  void initState() {
    super.initState();
    _redirect();
  }

  Future<void> _redirect() async {
    if (kDebugMode) {
      debugPrint(
        '[DIAG-TAP] opener isDm=${widget.isDm} id=${widget.conversationId} '
        'room=${widget.roomId}',
      );
    }
    // 使っていないアカウント宛ての通知（Web）。行き先を置いてホームへ戻り、
    // `PushNotificationBootstrap`が宛先へ切り替えてから開き直す。
    if (needsAccountSwitch(widget.recipientId, widget.currentUser.userId)) {
      pendingNotificationTarget.value = NotificationTarget(
        kind: NotificationTargetKind.chat,
        recipientId: widget.recipientId!,
        data: {
          'payload': jsonEncode({
            'isDm': widget.isDm,
            'conversationId': widget.conversationId,
            'roomId': widget.roomId,
            'recipientId': widget.recipientId,
          }),
        },
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      context.go('/');
      return;
    }
    if (widget.isDm) {
      final resolved = await _resolveDm();
      if (kDebugMode) {
        debugPrint('[DIAG-TAP] opener dm resolved=${resolved != null}');
      }
      if (!mounted) return;
      if (resolved == null) {
        context.go('/');
        return;
      }
      ref.read(backStackControllerProvider).bypassGuardsBriefly();
      // 一対のお触れの通知も、一対を開いた後、そのお触れを選ぶ（2026-12-07）。
      final dmNoticeRoomId = widget.roomId;
      if (dmNoticeRoomId != null && dmNoticeRoomId.startsWith('notice:')) {
        ref
            .read(pendingNoticeIdProvider.notifier)
            .set(dmNoticeRoomId.substring('notice:'.length));
      }
      await openDmInTalks(
        ref,
        resolved.dm,
        roomId: resolved.roomId,
        fullscreen: true,
      );
    } else {
      final resolved = await _resolveGroup();
      if (kDebugMode) {
        debugPrint('[DIAG-TAP] opener group resolved=${resolved != null}');
      }
      if (!mounted) return;
      if (resolved == null) {
        context.go('/');
        return;
      }
      ref.read(backStackControllerProvider).bypassGuardsBriefly();
      // お触れの通知（`roomId`が`notice:`＋お触れのid）は、広場を開いた後、そのお触れを選ぶ
      // （2026-12-02）。寄合ではないので、寄合としては開かない。
      final noticeRoomId = widget.roomId;
      if (noticeRoomId != null && noticeRoomId.startsWith('notice:')) {
        ref
            .read(pendingNoticeIdProvider.notifier)
            .set(noticeRoomId.substring('notice:'.length));
      }
      // 談論の返信の通知（`roomId`が`board:`＋談論のid）も同じく、広場を開いた後、その談論を選ぶ。
      if (noticeRoomId != null && noticeRoomId.startsWith('board:')) {
        ref
            .read(pendingBoardIdProvider.notifier)
            .set(noticeRoomId.substring('board:'.length));
      }
      await openGroupInTalks(
        ref,
        resolved.group,
        roomId: resolved.roomId,
        fullscreen: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // 解決が終わるまでの一瞬だけ表示される空の画面。
    return const Scaffold(body: SizedBox.shrink());
  }

  /// 通知で指定された寄合が実在する時だけその寄合を返す（無ければnull＝
  /// 語らいタブ側の既定に任せる）。
  String? _validRoomId(Iterable<String> roomIds) =>
      roomIds.firstWhereOrNull((id) => id == widget.roomId);

  Future<({DirectMessage dm, String? roomId})?> _resolveDm() async {
    final repository = ref.read(directMessageRepositoryProvider);
    final dm = await repository.getDirectMessage(widget.conversationId);
    if (dm == null || !dm.participants.contains(widget.currentUser.userId)) {
      return null;
    }
    final rooms = await repository
        .watchRooms(dmId: dm.dmId, userId: widget.currentUser.userId)
        .first;
    // 健全な一対は常に1件以上の寄合を持つ（`talks_tab.dart`の
    // `_openDirectMessage`と同じ理由）。
    if (rooms.isEmpty) return null;
    return (dm: dm, roomId: _validRoomId(rooms.map((r) => r.roomId)));
  }

  Future<({Group group, String? roomId})?> _resolveGroup() async {
    final repository = ref.read(groupRepositoryProvider);
    final group = await repository.getGroup(widget.conversationId);
    if (group == null || !group.memberIds.contains(widget.currentUser.userId)) {
      return null;
    }
    final rooms = await repository
        .watchRooms(groupId: group.groupId, userId: widget.currentUser.userId)
        .first;
    // [_resolveDm]と同じ理由。
    if (rooms.isEmpty) return null;
    return (group: group, roomId: _validRoomId(rooms.map((r) => r.roomId)));
  }
}
