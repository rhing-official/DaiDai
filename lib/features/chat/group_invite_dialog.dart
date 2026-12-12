import '../../utils/auto_dismiss_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../l10n/invite_link_strings.dart';
import '../../l10n/strings.dart';
import '../../models/app_ui_style.dart';
import '../../models/group.dart';
import '../../models/group_invite_link.dart';
import '../../models/group_role.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/repository_providers.dart';
import '../../utils/group_permissions.dart';
import '../../utils/web_link.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/copy_link_row.dart';
import '../../widgets/dialog_keyboard_shortcuts.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../theme/slant/slant_theme.dart';

/// 広場の招待リンク・QRコードを管理するダイアログ（2026-12-04に、固定の1本から、
/// 期限・使用回数・無効化を持つ複数のリンクへ変更）。リンクごとに`groupInviteLinks`の
/// tokenを持ち、URLは`/g/:token`。外部SNSのカード表示（OGP）は、Workerがtokenから
/// 広場を引いて、`groupInvites/{groupId}`の公開プレビューを使う。
/// 承認の要否は広場の設定に従う。リンクで承認は迂回しない。
class GroupInviteDialog extends ConsumerStatefulWidget {
  const GroupInviteDialog({
    required this.group,
    required this.currentUserId,
    super.key,
  });

  final Group group;
  final String currentUserId;

  static Future<void> show(
    BuildContext context,
    Group group,
    String currentUserId,
  ) {
    return showAppDialog<void>(
      context: context,
      builder: (_) =>
          GroupInviteDialog(group: group, currentUserId: currentUserId),
    );
  }

  @override
  ConsumerState<GroupInviteDialog> createState() => _GroupInviteDialogState();
}

class _GroupInviteDialogState extends ConsumerState<GroupInviteDialog> {
  /// 初期値は、7日・回数の上限なし。
  int? _expiryDays = 7;
  int? _maxUses;
  bool _creating = false;
  late final Stream<List<GroupInviteLink>> _links = ref
      .read(groupRepositoryProvider)
      .watchInviteLinks(widget.group.groupId);

  Future<void> _create() async {
    setState(() => _creating = true);
    try {
      await ref
          .read(groupRepositoryProvider)
          .createInviteLink(
            groupId: widget.group.groupId,
            expiryDays: _expiryDays,
            maxUses: _maxUses,
          );
    } catch (_) {
      if (!mounted) return;
      _showMessage(ref.read(inviteLinkStringsProvider).createFailed);
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _revoke(GroupInviteLink link) async {
    final linkStrings = ref.read(inviteLinkStringsProvider);
    final strings = ref.read(appStringsProvider);
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(linkStrings.revokeConfirmTitle),
        content: Text(linkStrings.revokeConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(linkStrings.revoke),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(groupRepositoryProvider).revokeInviteLink(link.token);
    } catch (_) {
      if (!mounted) return;
      _showMessage(linkStrings.revokeFailed);
    }
  }

  void _showMessage(String text) {
    showAutoDismissBanner(context, message: text);
  }

  bool _canRevoke(GroupInviteLink link) =>
      link.createdBy == widget.currentUserId ||
      hasGroupPermission(
        group: widget.group,
        userId: widget.currentUserId,
        permission: GroupPermission.manageRoles,
      );

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final linkStrings = ref.watch(inviteLinkStringsProvider);
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final theme = Theme.of(context);

    final title = Text(strings.groupInviteDialogTitle);
    final content = SizedBox(
      width: 340,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.group.requiresApproval
                  ? strings.groupInviteDialogDescription
                  : linkStrings.descriptionFree,
            ),
            const SizedBox(height: 16),
            Text(linkStrings.newLinkHeading, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: AppDropdown<int?>(
                    label: linkStrings.expiryLabel,
                    items: [
                      for (final days in kInviteExpiryDaysOptions)
                        AppDropdownItem(
                          value: days,
                          label: linkStrings.expiryOption(days),
                        ),
                    ],
                    value: _expiryDays,
                    onChanged: (value) => setState(() => _expiryDays = value),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppDropdown<int?>(
                    label: linkStrings.maxUsesLabel,
                    items: [
                      for (final uses in kInviteMaxUsesOptions)
                        AppDropdownItem(
                          value: uses,
                          label: linkStrings.maxUsesOption(uses),
                        ),
                    ],
                    value: _maxUses,
                    onChanged: (value) => setState(() => _maxUses = value),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: _creating ? null : _create,
                child: Text(linkStrings.createButton),
              ),
            ),
            const SizedBox(height: 16),
            Text(linkStrings.listHeading, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            StreamBuilder<List<GroupInviteLink>>(
              stream: _links,
              builder: (context, snapshot) {
                final links = snapshot.data ?? const <GroupInviteLink>[];
                if (links.isEmpty) {
                  return Text(
                    linkStrings.empty,
                    style: theme.textTheme.bodySmall,
                  );
                }
                return Column(
                  children: [
                    for (final link in links)
                      _InviteLinkTile(
                        key: ValueKey(link.token),
                        link: link,
                        canRevoke: _canRevoke(link),
                        onRevoke: () => _revoke(link),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
    return isGlass
        ? GlassAlertDialog(title: title, content: content)
        : KeyboardAlertDialog(title: title, content: content);
  }
}

class _InviteLinkTile extends ConsumerStatefulWidget {
  const _InviteLinkTile({
    required this.link,
    required this.canRevoke,
    required this.onRevoke,
    super.key,
  });

  final GroupInviteLink link;
  final bool canRevoke;
  final VoidCallback onRevoke;

  @override
  ConsumerState<_InviteLinkTile> createState() => _InviteLinkTileState();
}

class _InviteLinkTileState extends ConsumerState<_InviteLinkTile> {
  bool _showQr = false;

  @override
  Widget build(BuildContext context) {
    final linkStrings = ref.watch(inviteLinkStringsProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final link = widget.link;
    final status = link.statusAt(DateTime.now());
    final active = status == GroupInviteLinkStatus.active;
    final localizations = MaterialLocalizations.of(context);
    final expires = link.expiresAt;
    final remaining = link.remainingUses;
    final summary = [
      expires == null
          ? linkStrings.noExpiry
          : linkStrings.expiresOn(localizations.formatShortDate(expires)),
      remaining == null
          ? linkStrings.usesUnlimited
          : linkStrings.usesLeft(remaining),
    ].join(' / ');
    final statusText = switch (status) {
      GroupInviteLinkStatus.active => null,
      GroupInviteLinkStatus.revoked => linkStrings.statusRevoked,
      GroupInviteLinkStatus.expired => linkStrings.statusExpired,
      GroupInviteLinkStatus.exhausted => linkStrings.statusExhausted,
    };
    final url = buildWebLink('/g/${link.token}');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: appBoxDecoration(
        context,
        border: Border.all(color: colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  statusText == null ? summary : '$statusText / $summary',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: active
                        ? colorScheme.onSurfaceVariant
                        : colorScheme.onSurface,
                  ),
                ),
              ),
              if (active)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.qr_code_2),
                  onPressed: () => setState(() => _showQr = !_showQr),
                ),
              if (active && widget.canRevoke)
                TextButton(
                  onPressed: widget.onRevoke,
                  child: Text(linkStrings.revoke),
                ),
            ],
          ),
          if (active) ...[
            const SizedBox(height: 4),
            CopyLinkRow(link: url),
            if (_showQr) ...[
              const SizedBox(height: 12),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: appBoxDecoration(
                    context,
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: QrImageView(data: url, size: 180),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
