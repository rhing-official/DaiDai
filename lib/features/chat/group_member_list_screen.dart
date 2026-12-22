import '../../utils/media_cache.dart';
import '../../widgets/style_choice_chip.dart';
import '../../utils/avatar_backdrop.dart';
import '../../utils/contact_alias.dart';
import '../../providers/contact_alias_providers.dart';
import 'package:flutter/material.dart';
import '../../l10n/public_plaza_strings.dart';
import '../../widgets/press_drag_menu.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/strings.dart';
import '../../models/app_ui_style.dart';
import '../../models/app_user.dart';
import '../../models/group.dart';
import '../../models/group_join_request.dart';
import '../../models/group_role.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/group_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/user_providers.dart';
import '../../utils/auto_dismiss_banner.dart';
import '../../utils/group_permissions.dart';
import '../../widgets/glass/glass_avatar.dart';
import '../../widgets/glass/glass_dialog.dart';
import 'user_profile_card_dialog.dart';
import '../../widgets/dialog_keyboard_shortcuts.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/toggles/app_checkbox.dart';
import '../../theme/slant/slant_theme.dart';

/// 広場のメンバー一覧（ポップアップの中身）。manageJoinRequests権限を持つ
/// メンバーには、招待リンクからの参加リクエストの承認・却下UIもあわせて
/// 表示する。メンバー本体を先に、招待中（承認待ち）は最下部にまとめて表示する。
/// manageRoles権限を持つメンバーには、各メンバーへのカスタムロールの複数付与
/// （2026-07-28更新: 1人1ロールから複数付与に変更）もあわせて出す。長のみ、
/// 他メンバーへの長の譲渡が出来る。
class GroupMemberListPopup extends ConsumerWidget {
  const GroupMemberListPopup({
    required this.currentUser,
    required this.group,
    required this.roles,
    super.key,
  });

  final AppUser currentUser;
  final Group group;

  /// この広場のカスタムロール一覧（呼び出し側で既にwatch済みのものを渡す）。
  final List<GroupRole> roles;

  Future<void> _showRolePicker(
    BuildContext context,
    WidgetRef ref,
    Strings strings,
    AppUser member,
    List<String> assignedRoleIds,
  ) async {
    final regularRoles = roles.where((r) => !r.isEveryone).toList();
    final groupRepository = ref.read(groupRepositoryProvider);
    final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
    await showAppDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final title = Text(strings.groupRolePickerTitle);
          final content = SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (regularRoles.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(strings.groupRoleListEmpty),
                  ),
                for (final role in regularRoles)
                  AppCheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: assignedRoleIds.contains(role.roleId),
                    secondary: appCircleAvatar(
                      context,
                      radius: 8,
                      backgroundColor: role.color != null
                          ? Color(0xFF000000 | role.color!)
                          : Colors.transparent,
                    ),
                    title: Text(role.name),
                    onChanged: (checked) async {
                      if (checked ?? false) {
                        assignedRoleIds.add(role.roleId);
                        await groupRepository.assignRole(
                          groupId: group.groupId,
                          userId: member.userId,
                          roleId: role.roleId,
                        );
                      } else {
                        assignedRoleIds.remove(role.roleId);
                        await groupRepository.unassignRole(
                          groupId: group.groupId,
                          userId: member.userId,
                          roleId: role.roleId,
                        );
                      }
                      setState(() {});
                    },
                  ),
              ],
            ),
          );
          final actions = [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(strings.save),
            ),
          ];
          return isGlass
              ? GlassAlertDialog(
                  title: title,
                  content: content,
                  actions: actions,
                )
              : KeyboardAlertDialog(
                  title: title,
                  content: content,
                  actions: actions,
                );
        },
      ),
    );
  }

  /// メンバーの行のメニューの選択を処理する（2026-12-22）。
  Future<void> _handleMemberAction(
    BuildContext context,
    WidgetRef ref,
    AppUser member,
    MemberAction action,
  ) async {
    switch (action) {
      case MemberAction.remove:
        return _confirmRemoveMember(context, ref, member, ban: false);
      case MemberAction.ban:
        return _confirmRemoveMember(context, ref, member, ban: true);
      case MemberAction.timeout10Minutes:
      case MemberAction.timeout1Hour:
      case MemberAction.timeout1Day:
      case MemberAction.timeout1Week:
        return _setTimeout(context, ref, member, action.timeoutDuration!);
      case MemberAction.clearTimeout:
        return _setTimeout(context, ref, member, null);
    }
  }

  /// [duration]の間、タイムアウトにする。nullなら解除する。
  Future<void> _setTimeout(
    BuildContext context,
    WidgetRef ref,
    AppUser member,
    Duration? duration,
  ) async {
    final publicStrings = ref.read(publicPlazaStringsProvider);
    final repo = ref.read(groupRepositoryProvider);
    try {
      if (duration == null) {
        await repo.clearMemberTimeout(
          groupId: group.groupId,
          userId: member.userId,
        );
      } else {
        await repo.setMemberTimeout(
          groupId: group.groupId,
          userId: member.userId,
          byUserId: currentUser.userId,
          duration: duration,
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      showAutoDismissBanner(context, message: publicStrings.failed);
    }
  }

  /// メンバーを外す（[ban]なら再参加も禁じる、2026-12-02）。長だけが呼べる。
  Future<void> _confirmRemoveMember(
    BuildContext context,
    WidgetRef ref,
    AppUser member, {
    required bool ban,
  }) async {
    final publicStrings = ref.read(publicPlazaStringsProvider);
    final strings = ref.read(appStringsProvider);
    final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
    final name =
        member.effectiveNicknameFor(group.groupId)?.text ??
        '@${member.rhingSeed}';
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) {
        final content = Text(
          ban
              ? publicStrings.banMemberConfirm(name)
              : publicStrings.removeMemberConfirm(name),
        );
        final actions = [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          // 後戻りしにくい選択は、濃い赤＋白文字に統一する。
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              ban ? publicStrings.banMember : publicStrings.removeMember,
            ),
          ),
        ];
        return isGlass
            ? GlassAlertDialog(content: content, actions: actions)
            : KeyboardAlertDialog(content: content, actions: actions);
      },
    );
    if (confirmed != true) return;
    try {
      await ref
          .read(groupRepositoryProvider)
          .removeMember(
            groupId: group.groupId,
            userId: member.userId,
            ban: ban,
          );
    } catch (e) {
      if (!context.mounted) return;
      showAutoDismissBanner(context, message: publicStrings.failed);
    }
  }

  Future<void> _confirmTransferOwnership(
    BuildContext context,
    WidgetRef ref,
    Strings strings,
    AppUser member,
  ) async {
    final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) {
        final title = Text(strings.groupTransferOwnershipConfirmTitle);
        final content = Text(strings.groupTransferOwnershipConfirmMessage);
        final actions = [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.groupTransferOwnershipConfirmButton),
          ),
        ];
        return isGlass
            ? GlassAlertDialog(title: title, content: content, actions: actions)
            : KeyboardAlertDialog(
                title: title,
                content: content,
                actions: actions,
              );
      },
    );
    if (confirmed == true) {
      await ref
          .read(groupRepositoryProvider)
          .transferOwnership(groupId: group.groupId, newOwnerId: member.userId);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    // groupはこのポップアップが開かれた時点のスナップショットで、開いたまま
    // 長の譲渡・ロール変更等を行っても更新されない別Navigatorルートの為、
    // ライブな値を別途購読する（group_role_list_popup.dartのliveGroupと同じ理由）。
    final liveGroup =
        ref.watch(watchedGroupProvider(group.groupId)).value ?? group;
    final isOwner = liveGroup.ownerId == currentUser.userId;
    final canManageRoles = hasGroupPermission(
      group: liveGroup,
      userId: currentUser.userId,
      permission: GroupPermission.manageRoles,
    );
    final canModerateMembers = hasGroupPermission(
      group: liveGroup,
      userId: currentUser.userId,
      permission: GroupPermission.moderateMembers,
    );
    final canManageJoinRequests = hasGroupPermission(
      group: liveGroup,
      userId: currentUser.userId,
      permission: GroupPermission.manageJoinRequests,
    );
    final groupRepository = ref.read(groupRepositoryProvider);
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  strings.groupMemberListTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              _SectionHeader(strings.groupMemberListMembersSection),
              FutureBuilder<List<AppUser>>(
                future: ref
                    .read(userRepositoryProvider)
                    .getUsersByIds(liveGroup.memberIds),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const SizedBox.shrink();
                  }
                  final members = [...snapshot.data!]
                    ..sort((a, b) => a.rhingSeed.compareTo(b.rhingSeed));
                  return Column(
                    children: [
                      for (final member in members)
                        _MemberTile(
                          currentUser: currentUser,
                          user: member,
                          groupId: liveGroup.groupId,
                          isOwner: member.userId == liveGroup.ownerId,
                          isGlass: isGlass,
                          strings: strings,
                          customRoles: roles,
                          assignedRoleIds:
                              liveGroup.roleAssignments[member.userId] ??
                              const <String>[],
                          canManageRoles: canManageRoles,
                          onEditRoles: !canManageRoles
                              ? null
                              : () => _showRolePicker(
                                  context,
                                  ref,
                                  strings,
                                  member,
                                  [
                                    ...?liveGroup.roleAssignments[member
                                        .userId],
                                  ],
                                ),
                          canTransferOwnership:
                              isOwner && member.userId != currentUser.userId,
                          onTransferOwnership: () => _confirmTransferOwnership(
                            context,
                            ref,
                            strings,
                            member,
                          ),
                          canRemoveMember:
                              isOwner && member.userId != currentUser.userId,
                          // タイムアウトは、`moderateMembers`を持つ人（長を含む）が、長と自分以外へ行う。
                          canTimeoutMember:
                              canModerateMembers &&
                              member.userId != liveGroup.ownerId &&
                              member.userId != currentUser.userId,
                          onMemberAction: (action) =>
                              _handleMemberAction(context, ref, member, action),
                        ),
                    ],
                  );
                },
              ),
              // 再参加を禁じた人の一覧と解除（長だけ、2026-12-02）。
              if (isOwner) _BannedSection(group: liveGroup),
              if (canManageJoinRequests) ...[
                const Divider(height: 24),
                _SectionHeader(strings.groupMemberListPendingSection),
                StreamBuilder<List<GroupJoinRequest>>(
                  stream: groupRepository.watchJoinRequests(group.groupId),
                  builder: (context, snapshot) {
                    final requests = snapshot.data ?? const [];
                    if (requests.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Column(
                      children: [
                        for (final request in requests)
                          _JoinRequestTile(
                            request: request,
                            strings: strings,
                            respondedBy: currentUser.userId,
                          ),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// 広場の承認待ち（参加リクエスト）だけを出すポップアップの中身
/// （2026-10-13）。語らい上部の参加リクエストのバナー
/// （`join_request_banner.dart`）から開く。メンバー一覧は出さず、申請者の
/// カード由来の呼び名・アイコンと承認/却下だけを並べる（[_JoinRequestTile]を再利用）。
class GroupJoinRequestsPopup extends ConsumerWidget {
  const GroupJoinRequestsPopup({
    required this.currentUser,
    required this.group,
    super.key,
  });

  final AppUser currentUser;
  final Group group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(strings.groupMemberListPendingSection),
        Flexible(
          child: StreamBuilder<List<GroupJoinRequest>>(
            stream: ref
                .read(groupRepositoryProvider)
                .watchJoinRequests(group.groupId),
            builder: (context, snapshot) {
              final requests = snapshot.data ?? const <GroupJoinRequest>[];
              return ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 8),
                children: [
                  for (final request in requests)
                    _JoinRequestTile(
                      request: request,
                      strings: strings,
                      respondedBy: currentUser.userId,
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}

class _JoinRequestTile extends ConsumerWidget {
  const _JoinRequestTile({
    required this.request,
    required this.strings,
    required this.respondedBy,
  });

  final GroupJoinRequest request;
  final Strings strings;
  final String respondedBy;

  // 以前はawaitもエラーハンドリングも無い投げっぱなしで、失敗しても
  // ボタンの見た目だけが反応して何も起きていないように見えた（承認・却下が
  // 実は失敗していても気付けなかった）。エラー時は画面に表示する。
  Future<void> _respond(
    BuildContext context,
    WidgetRef ref,
    bool accept,
  ) async {
    try {
      await ref
          .read(groupRepositoryProvider)
          .respondToJoinRequest(
            request: request,
            accept: accept,
            respondedBy: respondedBy,
          );
    } catch (e) {
      if (!context.mounted) return;
      showAutoDismissBanner(
        context,
        message: ref.read(appStringsProvider).genericErrorTemplate(e),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 申請者が参加画面で選んだプロフィールカード（未選択なら標準カード）の
    // 呼び名・アイコンを表示する（2026-10-11）。読み込み前・未設定時は
    // 従来どおり@rhingSeedと汎用アイコン。
    final requester = ref.watch(watchedUserProvider(request.requesterId)).value;
    final iconUrl = requester?.effectiveIconFor(request.groupId)?.url;
    final iconFocal = requester?.effectiveIconFocalFor(request.groupId);
    final nickname = requester?.effectiveNicknameFor(request.groupId)?.text;
    // 自分が指定した呼び名があれば優先する（2026-11-06）。
    final label = resolveDisplayName(
      alias: aliasOf(
        ref.watch(myContactAliasesProvider).value,
        request.requesterId,
      ),
      nickname: nickname,
      rhingSeed: request.requesterRhingSeed,
    );
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final onSurfaceVariant = Theme.of(context).colorScheme.onSurfaceVariant;
    final placeholder = Icon(
      Icons.person_add_alt_1_outlined,
      color: onSurfaceVariant,
    );
    return ListTile(
      leading: isGlass
          ? GlassAvatar(
              size: 40,
              focal: iconFocal,
              image: iconUrl != null ? cachedNetworkImage(iconUrl) : null,
              fallback: iconUrl != null ? null : placeholder,
            )
          : appCircleAvatar(
              context,
              backgroundImage: iconUrl != null
                  ? cachedNetworkImage(iconUrl)
                  : null,
              backgroundColor: avatarBackdropColor(context, iconFocal),
              foregroundColor: onSurfaceVariant,
              child: iconUrl == null ? placeholder : null,
            ),
      title: Text(label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            onPressed: () => _respond(context, ref, false),
            child: Text(strings.friendRequestDecline),
          ),
          FilledButton(
            onPressed: () => _respond(context, ref, true),
            child: Text(strings.friendRequestAccept),
          ),
        ],
      ),
    );
  }
}

/// メンバーの行のメニューで選べる操作（2026-12-22）。
enum MemberAction {
  remove,
  ban,
  timeout10Minutes,
  timeout1Hour,
  timeout1Day,
  timeout1Week,
  clearTimeout;

  /// タイムアウトの期間。タイムアウト以外はnull。
  /// `kMemberTimeoutChoices`の並びと同じ順にしておくこと。
  Duration? get timeoutDuration => switch (this) {
    timeout10Minutes => kMemberTimeoutChoices[0],
    timeout1Hour => kMemberTimeoutChoices[1],
    timeout1Day => kMemberTimeoutChoices[2],
    timeout1Week => kMemberTimeoutChoices[3],
    _ => null,
  };
}

class _MemberTile extends ConsumerWidget {
  const _MemberTile({
    required this.currentUser,
    required this.user,
    required this.groupId,
    required this.isOwner,
    required this.isGlass,
    required this.strings,
    required this.customRoles,
    required this.assignedRoleIds,
    required this.canManageRoles,
    required this.onEditRoles,
    required this.canTransferOwnership,
    required this.onTransferOwnership,
    this.canRemoveMember = false,
    this.canTimeoutMember = false,
    this.onMemberAction,
  });

  final AppUser currentUser;
  final AppUser user;

  /// 会話毎に使うプロフィールカード（2026-07-29追加）を反映する為の
  /// 広場id。
  final String groupId;

  /// このユーザーが長（[Group.ownerId]）かどうか。
  final bool isOwner;

  /// アイコン未設定時のプレースホルダーをガラスUI調にするか
  /// （2026-09-16追加、`GroupMemberListPopup.build`が算出した値をそのまま
  /// 受け取る）。
  final bool isGlass;
  final Strings strings;

  /// このユーザーが選べるカスタムロールの一覧（2026-07-28更新: 権限付き）。
  final List<GroupRole> customRoles;

  /// 現在付与されているロールidのリスト（複数可、2026-07-28更新）。
  final List<String> assignedRoleIds;

  /// manageRoles権限を持つメンバーのみtrue。falseの場合、ロールチップは
  /// タップ不可の表示専用になる。
  final bool canManageRoles;
  final VoidCallback? onEditRoles;

  /// 長のみ、自分以外のメンバーに対してtrue。
  final bool canTransferOwnership;
  final VoidCallback onTransferOwnership;

  /// 長が、他のメンバーを外す・再参加を禁じる（2026-12-02）。
  final bool canRemoveMember;

  /// `moderateMembers`を持つ人が、メンバーをタイムアウトにする・解除する（2026-12-22）。
  final bool canTimeoutMember;
  final void Function(MemberAction action)? onMemberAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final publicStrings = ref.watch(publicPlazaStringsProvider);
    final iconUrl = user.effectiveIconFor(groupId)?.url;
    final iconFocal = user.effectiveIconFocalFor(groupId);
    final nickname = user.effectiveNicknameFor(groupId)?.text;
    // 自分が指定した呼び名があれば優先する（2026-11-06）。
    final label = resolveDisplayName(
      alias: aliasOf(ref.watch(myContactAliasesProvider).value, user.userId),
      nickname: nickname,
      rhingSeed: user.rhingSeed,
    );
    final assignedRoles = customRoles
        .where((r) => assignedRoleIds.contains(r.roleId))
        .toList();
    return ListTile(
      leading: isGlass
          ? GlassAvatar(
              size: 40,
              focal: iconFocal,
              image: iconUrl != null ? cachedNetworkImage(iconUrl) : null,
              fallback: iconUrl != null
                  ? null
                  : Icon(
                      Icons.person,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
            )
          : appCircleAvatar(
              context,
              backgroundImage: iconUrl != null
                  ? cachedNetworkImage(iconUrl)
                  : null,
              backgroundColor: avatarBackdropColor(context, iconFocal),
              foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
              child: iconUrl == null ? const Icon(Icons.person) : null,
            ),
      title: Text(label),
      // ロールチップをtrailingに縦積みすると、ListTileの既定の高さ
      // （1行分・56dp程度）に収まらずBOTTOM OVERFLOWが発生していた為、
      // subtitle（2行目扱いでListTileの高さが自動的に広がる）に移動した。
      subtitle: Align(
        alignment: Alignment.centerLeft,
        child: StylePill(
          leading: assignedRoles.isNotEmpty && assignedRoles.first.color != null
              ? (_) => appCircleAvatar(
                  context,
                  radius: 6,
                  backgroundColor: Color(
                    0xFF000000 | assignedRoles.first.color!,
                  ),
                )
              : null,
          label: assignedRoles.isEmpty
              ? strings.groupRoleNoneLabel
              : assignedRoles.map((r) => r.name).join('、'),
          onTap: canManageRoles ? onEditRoles : null,
        ),
      ),
      trailing: isOwner
          ? const Icon(Icons.workspace_premium, color: Colors.amber)
          : (!canRemoveMember && !canTimeoutMember) || onMemberAction == null
          ? null
          : PressDragMenuButton<MemberAction>(
              menuWidth: 260,
              items: [
                if (canTimeoutMember) ...[
                  PressDragMenuItem(
                    value: MemberAction.timeout10Minutes,
                    icon: Icons.timer_outlined,
                    label:
                        '${publicStrings.timeoutMember}: ${publicStrings.timeoutTenMinutes}',
                  ),
                  PressDragMenuItem(
                    value: MemberAction.timeout1Hour,
                    icon: Icons.timer_outlined,
                    label:
                        '${publicStrings.timeoutMember}: ${publicStrings.timeoutOneHour}',
                  ),
                  PressDragMenuItem(
                    value: MemberAction.timeout1Day,
                    icon: Icons.timer_outlined,
                    label:
                        '${publicStrings.timeoutMember}: ${publicStrings.timeoutOneDay}',
                  ),
                  PressDragMenuItem(
                    value: MemberAction.timeout1Week,
                    icon: Icons.timer_outlined,
                    label:
                        '${publicStrings.timeoutMember}: ${publicStrings.timeoutOneWeek}',
                  ),
                  PressDragMenuItem(
                    value: MemberAction.clearTimeout,
                    icon: Icons.timer_off_outlined,
                    label: publicStrings.clearTimeout,
                  ),
                ],
                if (canRemoveMember) ...[
                  PressDragMenuItem(
                    value: MemberAction.remove,
                    icon: Icons.person_remove_outlined,
                    label: publicStrings.removeMember,
                  ),
                  PressDragMenuItem(
                    value: MemberAction.ban,
                    icon: Icons.block,
                    label: publicStrings.banMember,
                  ),
                ],
              ],
              onSelected: onMemberAction!,
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(Icons.more_vert),
              ),
            ),
      // タップすると相手のプロフィールカードを見られ、友達でなければそこから
      // 友達申請を送れる（chat_screen.dartの送信者アイコンタップと同じ導線）。
      // 長の譲渡も、以前はこの一覧に直接アイコンボタンを置いていたが誤操作の
      // リスクが高い為、プロフィールカード側の操作に統合した（2026-07-29）。
      onTap: () => UserProfileCardDialog.show(
        context,
        currentUser: currentUser,
        user: user,
        conversationId: groupId,
        canTransferOwnership: canTransferOwnership,
        onTransferOwnership: onTransferOwnership,
      ),
    );
  }
}

/// 再参加を禁じた人の一覧（長だけが見られる）。1人も居なければ何も出さない。
class _BannedSection extends ConsumerWidget {
  const _BannedSection({required this.group});

  final Group group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(publicPlazaStringsProvider);
    return StreamBuilder<List<String>>(
      stream: ref
          .read(groupRepositoryProvider)
          .watchBannedUserIds(group.groupId),
      builder: (context, snapshot) {
        final ids = snapshot.data ?? const <String>[];
        if (ids.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(height: 24),
            _SectionHeader(strings.bannedList),
            FutureBuilder<List<AppUser>>(
              future: ref.read(userRepositoryProvider).getUsersByIds(ids),
              builder: (context, usersSnapshot) {
                final users = usersSnapshot.data ?? const <AppUser>[];
                return Column(
                  children: [
                    for (final user in users)
                      ListTile(
                        title: Text('@${user.rhingSeed}'),
                        trailing: TextButton(
                          onPressed: () => ref
                              .read(groupRepositoryProvider)
                              .unbanMember(
                                groupId: group.groupId,
                                userId: user.userId,
                              ),
                          child: Text(strings.unban),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}
