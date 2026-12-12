import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/strings.dart';
import '../../providers/conversation_call_providers.dart';
import '../call/active_call_session.dart';
import '../../theme/slant/slant_theme.dart';
import '../call/pinned_call_overlay.dart' show reopenActiveCall;

/// 語らい一覧の箱・寄合一覧・寄合タブに出す「通話中」の標（2026-11-17）。通話中の電話/
/// ビデオのアイコンと、入っている人数（取得できている間だけ）。通話が無ければ何も出さない。
/// [conversationId]は一対のdmId・広場のgroupId。[label]を付けると文言も出す（寄合一覧用）。
class CallPresenceMark extends ConsumerWidget {
  const CallPresenceMark({
    required this.conversationId,
    required this.color,
    this.label = false,
    this.size = 16,
    this.roomId,
    this.unplacedAmong,
    this.fallbackRoomIds,
    this.tappable = true,
    this.badge = false,
    super.key,
  });

  /// 白い丸に黒いアイコン・人数で出す（語らいの箱・寄合のブロック・寄合タブ用、2026-11-18）。
  /// アクセントで塗られた選択中の面や、同じ色の面でも見えるようにする。[color]は使わない。
  final bool badge;

  final String conversationId;

  /// 指定すると、通話を始めた寄合がこの寄合の時だけ出す（寄合のブロック用、2026-11-18）。
  final String? roomId;

  /// 指定すると、通話を始めた寄合がこの一覧に無い（不明を含む）時だけ出す（寄合一覧の上部用、
  /// 2026-11-18）。通話を始めた寄合のブロックに標が出るため、そちらに出る時は出さない。
  final Set<String>? unplacedAmong;

  /// [roomId]と一緒に指定すると、通話を始めた寄合がこの並びに無い（不明を含む）時は、並びの
  /// 先頭の寄合のブロックに出す（標を、必ず寄合のブロックの中に出すため）。
  final List<String>? fallbackRoomIds;

  /// 自分が参加中の通話の標をタップして通話画面へ戻れるようにするか。
  final bool tappable;
  final Color color;
  final bool label;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 通話は寄合ごとに別々に持つ（2026-12-06）。寄合を指定した時は、その寄合の通話を選ぶ。
    final calls = ref.watch(conversationCallsProvider(conversationId));
    ConversationCallPresence? presence;
    if (roomId == null) {
      presence = calls
          .where(
            (p) => unplacedAmong == null || !unplacedAmong!.contains(p.roomId),
          )
          .firstOrNull;
    } else {
      presence = calls.where((p) => p.roomId == roomId).firstOrNull;
      final ids = fallbackRoomIds;
      if (presence == null &&
          ids != null &&
          ids.isNotEmpty &&
          ids.first == roomId) {
        // 寄合が不明・削除済みの通話は、並びの先頭の寄合に出す。
        presence = calls.where((p) => !ids.contains(p.roomId)).firstOrNull;
      }
    }
    if (presence == null) return const SizedBox.shrink();
    if (unplacedAmong != null && unplacedAmong!.contains(presence.roomId)) {
      return const SizedBox.shrink();
    }
    final strings = ref.watch(appStringsProvider);
    final count = presence.users.length;
    final session = ref.watch(activeCallSessionProvider);
    // 自分が参加中の通話なら、標のタップで通話画面へ戻る（ミニ表示を出さない設定でも戻れる、
    // 2026-11-18）。
    final canReopen =
        tappable && presence.isMine && session != null && !session.hasEnded;
    final fg = badge ? Colors.black : color;
    Widget mark = Tooltip(
      message: strings.callPresenceChipLabel,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            presence.isVideo ? Icons.videocam : Icons.call,
            size: size,
            color: fg,
          ),
          if (count > 0) ...[
            const SizedBox(width: 2),
            Text(
              '$count',
              style: TextStyle(
                color: fg,
                fontSize: size - 4,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
          if (label) ...[
            const SizedBox(width: 4),
            Text(
              strings.callPresenceChipLabel,
              style: TextStyle(color: fg, fontSize: size - 3),
            ),
          ],
        ],
      ),
    );
    if (badge) {
      mark = DecoratedBox(
        decoration: ShapeDecoration(
          color: Colors.white,
          shape: appStadium(
            context,
            side: BorderSide(color: Colors.black.withValues(alpha: 0.3)),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          child: mark,
        ),
      );
    }
    if (!canReopen) return mark;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => reopenActiveCall(ref.read, session),
      child: mark,
    );
  }
}

/// 寄合タブの下に出す、通話中の細い帯（2026-11-17）。寄合が不明・削除済みの通話は、
/// タブのどれにも付けられないため、バーとは別に1行で出す。通話が無ければ高さ0。
class CallPresenceBar extends ConsumerWidget {
  const CallPresenceBar({
    required this.conversationId,
    this.roomIds,
    super.key,
  });

  final String conversationId;

  /// 寄合タブに並ぶ寄合のid。通話を始めた寄合がここに含まれる時は、そのタブに標が出るため
  /// 帯は出さない（2026-11-18）。
  final Set<String>? roomIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calls = ref.watch(conversationCallsProvider(conversationId));
    final hasUnplaced = calls.any(
      (p) => roomIds == null || !roomIds!.contains(p.roomId),
    );
    if (!hasUnplaced) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Align(
        alignment: Alignment.centerRight,
        child: CallPresenceMark(
          conversationId: conversationId,
          color: Theme.of(context).colorScheme.onSurface,
          label: true,
          unplacedAmong: roomIds,
        ),
      ),
    );
  }
}
