import '../../utils/media_cache.dart';
import '../../providers/contact_alias_providers.dart';
import '../../utils/contact_alias.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../widgets/style_choice_chip.dart';

import '../../models/app_user.dart';
import '../../theme/slant/slant_theme.dart';

/// 出欠回答・日程調整回答で共通して使う、独立したピル型のチップ
/// （2026-09-04追加、2026-09-05に`calendar_event_detail_dialog.dart`から
/// 切り出して`schedule_coordination_detail_dialog.dart`とも共有）。
/// 見た目はアプリ共通の[StylePill]（2026-12-07）。
Widget calendarChoiceChip(
  BuildContext context, {
  required String label,
  IconData? icon,
  required bool selected,
  required ValueChanged<bool>? onSelected,
}) {
  return StylePill(
    label: label,
    leading: icon == null ? null : (fg) => Icon(icon, size: 16, color: fg),
    selected: selected,
    onTap: onSelected == null ? null : () => onSelected(!selected),
  );
}

/// 回答グループ1件分（見出し＋対象住人のチップ一覧、2026-09-02追加・
/// 2026-09-05に共有化）。対象が0人なら何も描画しない。
class CalendarResponseGroup extends ConsumerWidget {
  const CalendarResponseGroup({
    required this.label,
    required this.users,
    required this.conversationId,
    super.key,
  });

  final String label;
  final List<AppUser> users;
  final String conversationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (users.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label (${users.length})',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final user in users) _memberChip(context, ref, user),
            ],
          ),
        ],
      ),
    );
  }

  /// 自分が指定した呼び名があれば優先する（2026-11-06）。
  String _displayName(WidgetRef ref, AppUser user) => resolveDisplayName(
    alias: aliasOf(ref.watch(myContactAliasesProvider).value, user.userId),
    nickname: user.effectiveNicknameFor(conversationId)?.text,
    rhingSeed: user.rhingSeed,
  );

  Widget _memberChip(BuildContext context, WidgetRef ref, AppUser user) {
    final iconUrl = user.effectiveIconFor(conversationId)?.url;
    return StylePill(
      label: _displayName(ref, user),
      leading: (fg) => appCircleAvatar(
        context,
        radius: 11,
        backgroundImage: iconUrl != null ? cachedNetworkImage(iconUrl) : null,
        child: iconUrl == null ? const Icon(Icons.person, size: 14) : null,
      ),
    );
  }
}
