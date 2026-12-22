import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/strings.dart';
import '../../models/app_ui_style.dart';
import '../../models/group.dart';
import '../../models/group_role.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../theme/slant/slant_theme.dart';
import '../../widgets/press_drag_menu.dart';

/// ロールごとの、この寄合への投稿の上書き（2026-12-22追加）。
enum RolePostSetting { inherit, allow, deny }

/// 寄合ごとの投稿の上書きを、ロールごとに「指定なし・許可・禁止」から選ぶダイアログ。
/// 基準ロール（全員）は[kEveryonePostOverrideId]として扱う。保存する値は
/// `GroupRepository.setRoomPostOverrides`へ渡す。判定の規則は`canPostInRoom`
/// （lib/utils/group_permissions.dart）。
class GroupRoomPostOverrideDialog extends StatefulWidget {
  const GroupRoomPostOverrideDialog({
    required this.roles,
    required this.denyRoleIds,
    required this.allowRoleIds,
    required this.onSave,
    this.onReset,
    super.key,
  });

  /// 基準ロールを先頭に、その後を優先順位順に並べたロール。
  final List<GroupRole> roles;
  final List<String> denyRoleIds;
  final List<String> allowRoleIds;
  final void Function(List<String> deny, List<String> allow) onSave;

  /// 非nullなら、上書きを全て消す「広場全体の設定に戻す」ボタンを出す。
  final VoidCallback? onReset;

  static Future<void> show(
    BuildContext context, {
    required List<GroupRole> roles,
    required List<String> denyRoleIds,
    required List<String> allowRoleIds,
    required void Function(List<String> deny, List<String> allow) onSave,
    VoidCallback? onReset,
  }) {
    return showAppDialog<void>(
      context: context,
      builder: (_) => GroupRoomPostOverrideDialog(
        roles: roles,
        denyRoleIds: denyRoleIds,
        allowRoleIds: allowRoleIds,
        onSave: onSave,
        onReset: onReset,
      ),
    );
  }

  @override
  State<GroupRoomPostOverrideDialog> createState() =>
      _GroupRoomPostOverrideDialogState();
}

class _GroupRoomPostOverrideDialogState
    extends State<GroupRoomPostOverrideDialog> {
  final Map<String, RolePostSetting> _settings = {};

  /// 保存時のキー。基準ロールは固定の印、それ以外はロールid。
  String _keyOf(GroupRole role) =>
      role.isEveryone ? kEveryonePostOverrideId : role.roleId;

  @override
  void initState() {
    super.initState();
    for (final role in widget.roles) {
      final key = _keyOf(role);
      _settings[key] = widget.allowRoleIds.contains(key)
          ? RolePostSetting.allow
          : widget.denyRoleIds.contains(key)
          ? RolePostSetting.deny
          : RolePostSetting.inherit;
    }
  }

  String _labelOf(Strings strings, RolePostSetting setting) =>
      switch (setting) {
        RolePostSetting.inherit => strings.groupRoomPostOverrideInherit,
        RolePostSetting.allow => strings.groupRoomPostOverrideAllow,
        RolePostSetting.deny => strings.groupRoomPostOverrideDeny,
      };

  IconData _iconOf(RolePostSetting setting) => switch (setting) {
    RolePostSetting.inherit => Icons.remove,
    RolePostSetting.allow => Icons.check,
    RolePostSetting.deny => Icons.block,
  };

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final strings = ref.watch(appStringsProvider);
        final scheme = Theme.of(context).colorScheme;
        return glassAwareDialog(
          isGlass: ref.watch(appUiStyleProvider) == AppUiStyle.glass,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400, maxHeight: 560),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      strings.groupRoomPostOverrideTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    strings.groupRoomPostOverrideHint,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      for (final role in widget.roles)
                        ListTile(
                          key: ValueKey(_keyOf(role)),
                          leading: appCircleAvatar(
                            context,
                            radius: 10,
                            backgroundColor: role.color != null
                                ? Color(0xFF000000 | role.color!)
                                : Colors.transparent,
                            child: role.color == null
                                ? const Icon(Icons.circle_outlined, size: 14)
                                : null,
                          ),
                          title: Text(role.name),
                          trailing: PressDragMenuButton<RolePostSetting>(
                            items: [
                              for (final setting in RolePostSetting.values)
                                PressDragMenuItem(
                                  value: setting,
                                  icon: _iconOf(setting),
                                  label: _labelOf(strings, setting),
                                ),
                            ],
                            onSelected: (value) =>
                                setState(() => _settings[_keyOf(role)] = value),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _iconOf(_settings[_keyOf(role)]!),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _labelOf(strings, _settings[_keyOf(role)]!),
                                  ),
                                  const Icon(Icons.arrow_drop_down),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      if (widget.onReset != null)
                        TextButton(
                          onPressed: () {
                            widget.onReset!();
                            Navigator.of(context).pop();
                          },
                          child: Text(strings.groupRoomRolePriorityResetButton),
                        ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(strings.cancel),
                      ),
                      FilledButton(
                        onPressed: () {
                          widget.onSave(
                            [
                              for (final e in _settings.entries)
                                if (e.value == RolePostSetting.deny) e.key,
                            ],
                            [
                              for (final e in _settings.entries)
                                if (e.value == RolePostSetting.allow) e.key,
                            ],
                          );
                          Navigator.of(context).pop();
                        },
                        child: Text(strings.save),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
