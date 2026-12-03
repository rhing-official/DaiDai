import '../../providers/kiwami_providers.dart';
import '../../widgets/kiwami_only_dialog.dart';
import '../../services/app_functions.dart' show AppFunctionsException;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_locale.dart';
import '../../l10n/public_plaza_strings.dart';
import '../../l10n/strings.dart';
import '../../l10n/vocabulary.dart';
import '../../models/public_plaza.dart';
import '../../providers/app_locale_provider.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/dialog_keyboard_shortcuts.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../models/app_ui_style.dart';
import '../../models/app_user.dart';
import '../../models/conversation_prefs.dart';
import '../../models/group.dart';
import '../../models/group_role.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/conversation_prefs_providers.dart';
import '../../providers/group_providers.dart';
import '../../providers/repository_providers.dart';
import '../../utils/auto_dismiss_banner.dart';
import '../../utils/group_permissions.dart';
import '../../widgets/destructive_label.dart';
import '../../widgets/glass/glass_surface.dart';
import 'chat_panes.dart' show confirmDisableReadReceipts;
import 'conversation_profile_card_dialog.dart';
import 'group_delete_dialog.dart';
import 'group_invite_dialog.dart';
import 'group_leave_dialog.dart';
import 'group_member_list_screen.dart';
import 'group_profile_card_screen.dart';
import 'group_permission_manage_popup.dart';
import 'group_role_list_popup.dart';
import '../report/report_dialog.dart';
import 'group_emoji_manage_popup.dart';
import 'webhook_management_popup.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/toggles/app_switch.dart';

/// [GroupSettingsPopup]をガラスUI対応のダイアログでラップして開く
/// （2026-09-02、サイドバーの歯車アイコン（`talks_tab.dart`）に加え、狭い
/// 画面のハンバーガーメニュー（`chat_panes.dart`の`_GroupMenuButton`）からも
/// 同じ開き方を再利用出来るよう切り出した）。
Future<void> showGroupSettingsDialog(
  BuildContext context, {
  required AppUser currentUser,
  required Group group,
  required bool isGlass,
}) {
  return showAppDialog<void>(
    context: context,
    // 「自分のプロフィールカード」の項目は蔵が複数ある時だけ増える
    // （GroupSettingsPopup参照）ため、固定の高さ1つでは項目がある時に
    // 一覧の下端が僅かに入りきらなかった（2026-08-12修正、有無で高さを
    // 2種類使い分ける）。
    builder: (_) {
      final constrained = ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 760,
          // 高さの上限は設けない（画面に収まる限り全項目を見せる。収まらない時は
          // `Dialog`が画面の高さで頭打ちにし、一覧がスクロールする、2026-11-05）。
          maxHeight: double.infinity,
        ),
        child: GroupSettingsPopup(currentUser: currentUser, group: group),
      );
      // ガラステーマはdialogThemeの背景を透明にしている（`GlassAlertDialog`
      // が自前でGlassSurfaceをラップする前提の設計）ため、素の`Dialog`の
      // ままだと背景が完全に透明になっていた（2026-08-30修正）。
      return isGlass
          ? Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              constraints: const BoxConstraints(maxWidth: 760),
              child: GlassSurface(
                variant: GlassVariant.floating,
                borderRadius: BorderRadius.circular(24),
                child: constrained,
              ),
            )
          : Dialog(
              constraints: const BoxConstraints(maxWidth: 760),
              child: constrained,
            );
    },
  );
}

/// 広場全体の設定をまとめたポップアップ（2026-07-29追加）。サイドバー
/// （`RoomListPane`）ヘッダーの歯車アイコンから開く。以前は寄合の
/// ハンバーガーメニューに置かれていたプロフィールカード・メンバー一覧・
/// 招待リンク作成をここへ移設し、通知オフ・既読機能のデフォルト値も
/// ここで設定する。寄合毎に「この寄合独自の設定」（`_GroupMenuButton`参照）
/// をオンにすると、ここでの値より優先してその寄合だけ個別設定出来る。
///
/// 単一モード（`Group.roomsEnabled == false`）の広場はサイドバー自体が
/// 無くこのポップアップを開けない為、例外的に全ての設定を寄合の
/// ハンバーガーメニューに残している（`_GroupMenuButton`のroomsEnabled分岐）。
/// 但し狭い画面（`RoomTabBar`使用）は複数モードでもサイドバー自体を
/// 持たない為、[showGroupSettingsDialog]を`_GroupMenuButton`からも呼べる
/// ようにしている（2026-09-02、モバイルで複数寄合時に広場設定へ到達出来ない
/// 不具合の修正）。
/// 公開の切り替えの、サーバーの反映待ちの間の見た目（広場のid→切り替え先）。
/// サーバーの関数を呼んで一覧の更新を待つと、スイッチが遅れて動くため、確定の直後に先に動かす。
final ValueNotifier<Map<String, bool>> _publicPending = ValueNotifier({});

void _setPublicPending(String groupId, bool? value) {
  final next = Map<String, bool>.of(_publicPending.value);
  if (value == null) {
    next.remove(groupId);
  } else {
    next[groupId] = value;
  }
  _publicPending.value = next;
}

class GroupSettingsPopup extends ConsumerWidget {
  const GroupSettingsPopup({
    required this.currentUser,
    required this.group,
    super.key,
  });

  final AppUser currentUser;
  final Group group;

  Future<void> _openSubDialog(
    BuildContext context,
    Widget child, {
    required bool isGlass,
    double maxWidth = 400,
    double maxHeight = 640,
    bool bare = false,
  }) {
    final constrained = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
      child: child,
    );
    // 各テーマの`dialogTheme.constraints`が`maxWidth: 400`でダイアログ全体を
    // 頭打ちにしている為、400より広くしたい場合は`Dialog`側の
    // `constraints`で上書きする（2026-10-10、権限管理ポップアップが
    // ロール数に応じて広がらなかった原因）。既定（400以下）は従来どおり。
    final dialogConstraints = maxWidth > 400
        ? BoxConstraints(maxWidth: maxWidth)
        : null;
    // 広場のプロフィールカードなど、カード自体が面を持つものは、周りに面・枠を付けず
    // カードだけを浮かべる（2026-11-05、カードの周りの枠を削除）。
    if (bare) {
      return showAppDialog<void>(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          child: constrained,
        ),
      );
    }
    return showAppDialog<void>(
      context: context,
      // ガラステーマはdialogThemeの背景を透明にしている（`GlassAlertDialog`
      // が自前でGlassSurfaceをラップする前提の設計）ため、素の`Dialog`の
      // ままだと背景が完全に透明になっていた（2026-08-30修正）。
      builder: (_) => isGlass
          ? Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              constraints: dialogConstraints,
              child: GlassSurface(
                variant: GlassVariant.floating,
                borderRadius: BorderRadius.circular(24),
                child: constrained,
              ),
            )
          : Dialog(constraints: dialogConstraints, child: constrained),
    );
  }

  /// 寄合機能（複数寄合）のオン/オフを切り替える（2026-09-14変更、以前の
  /// 3択「単一／複数／寄合機能なし」を1つのトグルに簡略化した。2026-09-15、
  /// オフにする前の確認ダイアログを廃止し、トグル操作で即座に反映される
  /// ようにした）。オフへの変更は寄合が1つだけの場合しか許可されない
  /// （`GroupRepository.setRoomsEnabled`が件数を検証し[StateError]を
  /// 投げる）が、UI側も寄合が複数ある間はトグル自体を無効化する為、
  /// 通常はここに到達する前に弾かれる（購読中の件数と実際の書き込み
  /// 時点の件数がずれる競合状態のみフォールバックとしてここで捕捉する）。
  Future<void> _toggleRoomsEnabled(
    BuildContext context,
    WidgetRef ref,
    String userId,
    bool enabled,
  ) async {
    try {
      await ref
          .read(groupRepositoryProvider)
          .setRoomsEnabled(
            groupId: group.groupId,
            enabled: enabled,
            requestedBy: userId,
          );
    } on StateError catch (e) {
      if (context.mounted) showAutoDismissBanner(context, message: '$e');
    }
  }

  /// 公開の広場に切り替える・戻す（2026-12-02、長だけ）。公開にする時は言語を選び、
  /// 一覧で見える範囲を確認してもらう。失敗（説明文が無い等）はサーバーの文言を出す。
  Future<void> _togglePublic(
    BuildContext context,
    WidgetRef ref,
    bool makePublic,
  ) async {
    final strings = ref.read(publicPlazaStringsProvider);
    final vocab = ref.read(vocabularyProvider);
    final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
    var language = switch (ref.read(appLocaleProvider)) {
      AppLocale.japanese => PublicPlazaLanguage.ja,
      AppLocale.britishEnglish => PublicPlazaLanguage.en,
      AppLocale.french => PublicPlazaLanguage.fr,
    };
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final title = Text(
            makePublic
                ? strings.confirmPublicTitle(vocab.publicPlaza)
                : strings.confirmPrivateTitle(vocab.publicPlaza),
          );
          final content = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                makePublic
                    ? strings.confirmPublicBody
                    : strings.confirmPrivateBody,
              ),
              if (makePublic) ...[
                const SizedBox(height: 16),
                AppDropdown<PublicPlazaLanguage>(
                  label: strings.chooseLanguage,
                  value: language,
                  items: [
                    AppDropdownItem(
                      value: PublicPlazaLanguage.ja,
                      label: strings.languageJa,
                    ),
                    AppDropdownItem(
                      value: PublicPlazaLanguage.en,
                      label: strings.languageEn,
                    ),
                    AppDropdownItem(
                      value: PublicPlazaLanguage.fr,
                      label: strings.languageFr,
                    ),
                  ],
                  onChanged: (value) => setState(() => language = value),
                ),
              ],
            ],
          );
          final actions = [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                makePublic
                    ? strings.confirmPublicButton
                    : strings.confirmPrivateButton,
              ),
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
    if (confirmed != true) return;
    _setPublicPending(group.groupId, makePublic);
    try {
      await ref
          .read(groupRepositoryProvider)
          .setGroupPublic(
            groupId: group.groupId,
            isPublic: makePublic,
            language: makePublic ? language : null,
          );
    } catch (e) {
      // 失敗したら、スイッチを元に戻す。
      _setPublicPending(group.groupId, null);
      if (!context.mounted) return;
      // サーバーが返す理由（説明文が無い等）をそのまま見せる。
      final message = e is AppFunctionsException && e.message != null
          ? e.message!
          : strings.failed;
      showAutoDismissBanner(context, message: message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final publicStrings = ref.watch(publicPlazaStringsProvider);
    final plazaVocab = ref.watch(vocabularyProvider);
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final userId = currentUser.userId;
    // ポップアップを開いたまま設定を切り替えても見た目がすぐ反映されるよう、
    // 呼び出し元から渡された一度きりのスナップショットではなく、ここで
    // `watchedGroupProvider`を直接watchする（2026-09-14修正。以前は
    // コンストラクタ引数`group`を使っており、寄合機能トグル操作時に
    // Firestoreへの書き込み自体は成功してもスイッチの見た目だけ更新
    // されなかった。`group_role_list_popup.dart`/`group_member_list_screen.dart`
    // と同じ既存パターンを踏襲）。
    final liveGroup =
        ref.watch(watchedGroupProvider(group.groupId)).value ?? group;
    final canManageRoles = hasGroupPermission(
      group: liveGroup,
      userId: userId,
      permission: GroupPermission.manageRoles,
    );
    final canManagePermissions = hasGroupPermission(
      group: liveGroup,
      userId: userId,
      permission: GroupPermission.managePermissions,
    );
    final canCreateInvite = hasGroupPermission(
      group: liveGroup,
      userId: userId,
      permission: GroupPermission.createInvite,
    );
    final canManageReadReceipts = hasGroupPermission(
      group: liveGroup,
      userId: userId,
      permission: GroupPermission.manageReadReceipts,
    );
    final canManageRooms = hasGroupPermission(
      group: liveGroup,
      userId: userId,
      permission: GroupPermission.manageRooms,
    );
    final canManageJoinRequests = hasGroupPermission(
      group: liveGroup,
      userId: userId,
      permission: GroupPermission.manageJoinRequests,
    );
    final canEditProfileCard = hasGroupPermission(
      group: liveGroup,
      userId: userId,
      permission: GroupPermission.editProfileCard,
    );
    final canManageEmojis = hasGroupPermission(
      group: liveGroup,
      userId: userId,
      permission: GroupPermission.manageEmojis,
    );
    final canManageBots = hasGroupPermission(
      group: liveGroup,
      userId: userId,
      permission: GroupPermission.manageBots,
    );
    final prefs =
        ref.watch(conversationPrefsProvider(userId)).value ??
        const <String, ConversationPrefs>{};
    final muted = prefs[liveGroup.groupId]?.notificationsMuted ?? false;
    final readReceiptsEnabled = liveGroup.readReceiptsEnabled;

    final menuItems = <Widget>[
      ListTile(
        leading: const Icon(Icons.badge_outlined),
        title: Text(strings.groupMenuProfileCard),
        enabled: canEditProfileCard,
        onTap: !canEditProfileCard
            ? null
            : () => _openSubDialog(
                context,
                GroupProfileCardPopup(group: liveGroup),
                isGlass: isGlass,
                bare: true,
              ),
      ),
      if (currentUser.usableProfileCards.length > 1)
        ListTile(
          leading: const Icon(Icons.person_outline),
          title: Text(strings.conversationProfileCardMenuLabel),
          onTap: () => ConversationProfileCardDialog.show(
            context,
            currentUserId: currentUser.userId,
            conversationId: liveGroup.groupId,
          ),
        ),
      StreamBuilder<List<GroupRole>>(
        stream: ref.read(groupRepositoryProvider).watchRoles(liveGroup.groupId),
        builder: (context, snapshot) {
          final roles = snapshot.data ?? const <GroupRole>[];
          return ListTile(
            leading: const Icon(Icons.people_outline),
            title: Text(strings.groupMenuMemberList),
            onTap: () => _openSubDialog(
              context,
              GroupMemberListPopup(
                currentUser: currentUser,
                group: liveGroup,
                roles: roles,
              ),
              isGlass: isGlass,
              maxWidth: 340,
            ),
          );
        },
      ),
      // 受信Webhook（寄合へ外部から投稿出来る、bot・API段階1）。
      // 他の管理項目（ロール管理等）と同じく常に表示し、`manageBots`
      // 権限が無い場合は無効化する（2026-10-10、以前は権限者のみに
      // 表示していたが、項目が見つからないとの指摘を受け統一した）。
      ListTile(
        leading: const Icon(Icons.webhook_outlined),
        title: Text(strings.webhookMenuLabel),
        enabled: canManageBots,
        onTap: !canManageBots
            ? null
            : () => _openSubDialog(
                context,
                WebhookManagementPopup(
                  currentUser: currentUser,
                  group: liveGroup,
                ),
                isGlass: isGlass,
              ),
      ),
      // カスタム絵文字（2026-12-01）。他の管理項目と同じく常に出し、権限が無ければ無効にする。
      ListTile(
        leading: const Icon(Icons.emoji_emotions_outlined),
        title: Text(strings.groupMenuEmojis),
        enabled: canManageEmojis,
        onTap: !canManageEmojis
            ? null
            : () => _openSubDialog(
                context,
                GroupEmojiManagePopup(group: liveGroup),
                isGlass: isGlass,
              ),
      ),
      ListTile(
        leading: const Icon(Icons.link),
        title: Text(strings.groupMenuCreateInvite),
        enabled: canCreateInvite,
        onTap: !canCreateInvite
            ? null
            : () => GroupInviteDialog.show(
                context,
                liveGroup.groupId,
                liveGroup.profileCard,
              ),
      ),
      ListTile(
        leading: const Icon(Icons.shield_outlined),
        title: Text(strings.groupMenuManageRoles),
        enabled: canManageRoles,
        onTap: !canManageRoles
            ? null
            : () => _openSubDialog(
                context,
                GroupRoleListPopup(currentUser: currentUser, group: liveGroup),
                isGlass: isGlass,
              ),
      ),
      ListTile(
        leading: const Icon(Icons.rule_outlined),
        title: Text(strings.groupMenuManagePermissions),
        enabled: canManagePermissions,
        onTap: !canManagePermissions
            ? null
            : () => _openSubDialog(
                context,
                GroupPermissionManagePopup(
                  group: liveGroup,
                  currentUserId: userId,
                ),
                isGlass: isGlass,
                maxWidth: 2000,
              ),
      ),
    ];
    final settingItems = <Widget>[
      StreamBuilder<List<Room>>(
        stream: ref
            .read(groupRepositoryProvider)
            .watchRooms(groupId: liveGroup.groupId, userId: userId),
        builder: (context, snapshot) {
          final rooms = snapshot.data ?? const <Room>[];
          final locked = liveGroup.roomsEnabled && rooms.length > 1;
          final colorScheme = Theme.of(context).colorScheme;
          return AppSwitchListTile(
            value: liveGroup.roomsEnabled,
            title: Text(
              strings.groupMenuEnableMultipleRooms,
              style: TextStyle(color: colorScheme.onSurface),
            ),
            subtitle: locked
                ? Text(
                    strings.roomModeToggleLockedHint,
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  )
                : null,
            onChanged: !canManageRooms || locked
                ? null
                : (value) => _toggleRoomsEnabled(context, ref, userId, value),
          );
        },
      ),
      const Divider(),
      AppSwitchListTile(
        value: liveGroup.requiresApproval,
        title: Text(strings.groupSettingsRequiresApprovalLabel),
        subtitle: Text(strings.groupSettingsRequiresApprovalHint),
        onChanged: !canManageJoinRequests
            ? null
            : (value) => ref
                  .read(groupRepositoryProvider)
                  .setRequiresApproval(
                    groupId: liveGroup.groupId,
                    requiresApproval: value,
                  ),
      ),
      // 公開の広場（2026-12-02）。切り替えられるのは長だけ。
      if (liveGroup.ownerId == userId)
        ValueListenableBuilder<Map<String, bool>>(
          valueListenable: _publicPending,
          builder: (context, pending, _) {
            final target = pending[liveGroup.groupId];
            if (target != null && target == liveGroup.isPublic) {
              // サーバーの値が追いついたら、先取りの値を捨てる。
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => _setPublicPending(liveGroup.groupId, null),
              );
            }
            return AppSwitchListTile(
              value: target ?? liveGroup.isPublic,
              title: Text(publicStrings.settingsTitle(plazaVocab.publicPlaza)),
              subtitle: Text(publicStrings.settingsSubtitle),
              onChanged: (value) => _togglePublic(context, ref, value),
            );
          },
        ),
      AppSwitchListTile(
        value: muted,
        title: Text(strings.groupSettingsDefaultMuteLabel),
        subtitle: Text(strings.groupSettingsDefaultMuteHint),
        onChanged: (value) => ref
            .read(conversationPrefsRepositoryProvider)
            .setNotificationsMuted(
              userId: userId,
              conversationId: liveGroup.groupId,
              muted: value,
            ),
      ),
      AppSwitchListTile(
        value: readReceiptsEnabled,
        title: Text(strings.groupSettingsDefaultReadReceiptsLabel),
        subtitle: Text(strings.groupSettingsDefaultReadReceiptsHint),
        onChanged: !canManageReadReceipts
            ? null
            : (value) async {
                if (!value) {
                  // 既読を隠す（オフにする）のは極みの人だけ（2026-10-17）。
                  if (!ref.read(isKiwamiProvider(userId))) {
                    showKiwamiOnlyDialog(
                      context,
                      strings,
                      body: strings.kiwamiOnlyReadReceiptsBody,
                    );
                    return;
                  }
                  final confirmed = await confirmDisableReadReceipts(
                    context,
                    strings,
                  );
                  if (!confirmed) return;
                }
                ref
                    .read(groupRepositoryProvider)
                    .setReadReceiptsEnabled(
                      groupId: liveGroup.groupId,
                      enabled: value,
                      userId: userId,
                    );
              },
      ),
      if (readReceiptsEnabled)
        AppSwitchListTile(
          value: liveGroup.readReceiptsCountOnly,
          title: Text(strings.readReceiptsCountOnlyLabel),
          subtitle: Text(strings.readReceiptsCountOnlyHint),
          // 極みの確認は不要（既読を隠すわけではない、2026-11-14）。
          onChanged: !canManageReadReceipts
              ? null
              : (value) => ref
                    .read(groupRepositoryProvider)
                    .setReadReceiptsCountOnly(
                      groupId: liveGroup.groupId,
                      countOnly: value,
                    ),
        ),
      AppSwitchListTile(
        value: liveGroup.historyVisibleToNewMembers,
        title: Text(strings.groupSettingsHistoryVisibleLabel),
        subtitle: Text(strings.groupSettingsHistoryVisibleHint),
        // manageRooms権限を持つメンバーのみ（firestore.rulesで強制、
        // 2026-10-08追加）。
        onChanged: !canManageRooms
            ? null
            : (value) => ref
                  .read(groupRepositoryProvider)
                  .setHistoryVisibleToNewMembers(
                    groupId: liveGroup.groupId,
                    enabled: value,
                  ),
      ),
      const Divider(),
      // 広場の通報（2026-11-22、Apple App Reviewのガイドライン1.2）。自分が長の広場は
      // 通報できない。ハンバーガーメニュー・サイドバーの歯車のどちらからも、この
      // ポップアップへ到達できるため、ここだけで両方の画面幅・モードを賄える。
      ListTile(
        title: Center(child: Text(strings.reportGroupAction)),
        enabled: liveGroup.ownerId != userId,
        onTap: () =>
            showReportDialog(context, ReportGroupTarget(liveGroup.groupId)),
      ),
      const Divider(),
      // 寄合機能オフ（単一モード）の広場ではハンバーガーメニュー
      // 自体を飛ばしてこのポップアップを直接開くようになった
      // （2026-09-25、`chat_panes.dart`の`_GroupMenuButton`参照）。
      // 「退会」は多寄合モードのハンバーガーメニューにのみ残る
      // 項目の為、単一モードでも退会出来るようここに追加する。
      ListTile(
        title: Center(child: Text(strings.groupMenuLeave)),
        enabled: liveGroup.ownerId != userId,
        onTap: () => GroupLeaveDialog.show(
          context,
          groupId: liveGroup.groupId,
          userId: userId,
        ),
      ),
      const Divider(),
      ListTile(
        title: DestructiveLabel(
          strings.groupDeleteMenuLabel,
          centered: true,
          enabled: liveGroup.ownerId == userId,
        ),
        enabled: liveGroup.ownerId == userId,
        onTap: () => GroupDeleteDialog.show(
          context,
          groupId: liveGroup.groupId,
          userId: userId,
        ),
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  strings.groupSettingsTooltip,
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
          child: LayoutBuilder(
            builder: (context, constraints) {
              // 幅が広い時は、メニュー項目と設定のスイッチ類を横に2列で並べる。
              // 狭い時（スマホ縦など）は従来どおり1列。
              if (constraints.maxWidth >= 600) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ListView(shrinkWrap: true, children: menuItems),
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: ListView(shrinkWrap: true, children: settingItems),
                    ),
                  ],
                );
              }
              return ListView(
                shrinkWrap: true,
                children: [...menuItems, const Divider(), ...settingItems],
              );
            },
          ),
        ),
      ],
    );
  }
}
