import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

import '../models/group.dart';
import '../models/group_role.dart';

/// [userId]が広場[group]で[permission]（[GroupPermission]の定数）を持つか。
/// 長（[Group.ownerId]）は常に全権限を持つ。それ以外は[Group.memberPermissions]
/// （ロールの権限・付与から`GroupRepository`が非正規化して計算した実効権限）を見る。
///
/// UI側の権限ゲートは全てこの関数を通す（firestore.rulesも同じ
/// `memberPermissions`を根拠にしており、判定結果を一致させる為）。
bool hasGroupPermission({
  required Group group,
  required String userId,
  required String permission,
}) {
  if (group.ownerId == userId) return true;
  return group.memberPermissions[userId]?.contains(permission) ?? false;
}

/// [userId]がお触れを作る・消す・名前や見られる人を変えられるか（2026-12-02追加）。
/// 長か`manageNotices`の権限者。
bool canManageNotices({required Group group, required String userId}) =>
    hasGroupPermission(
      group: group,
      userId: userId,
      permission: GroupPermission.manageNotices,
    );

/// [userId]がお触れへ投稿できるか（2026-12-02追加）。長・`manageNotices`・`postNotices`。
/// firestore.rulesのお触れの投稿のcreateと同じ条件にしておくこと。
bool canPostNotice({required Group group, required String userId}) =>
    canManageNotices(group: group, userId: userId) ||
    hasGroupPermission(
      group: group,
      userId: userId,
      permission: GroupPermission.postNotices,
    );

/// [userId]が寄合[room]へ投稿できるか（2026-12-22追加）。長は常に投稿できる。
/// [Room.customSettingsEnabled]がfalseの間、又は上書きが無い間は、全員が投稿できる。
/// 規則はDiscordの上書きと同じ順で、土台は「投稿できる」。
/// 1. 基準ロール（全員）が禁止されていれば、土台は「投稿できない」。許可されていれば「できる」。
/// 2. 付与されたロールのどれかが禁止していれば、「できない」にする。
/// 3. 付与されたロールのどれかが許可していれば、「できる」にする。禁止より後に適用する為、
///    同じ階層では許可が禁止に勝つ。
/// firestore.rulesの`canPostToRoom`と同じ規則にしておくこと。
bool canPostInRoom({
  required Group group,
  required Room? room,
  required String userId,
}) {
  if (group.ownerId == userId) return true;
  if (room == null || !room.customSettingsEnabled) return true;
  final deny = room.postDenyRoleIds;
  final allow = room.postAllowRoleIds;
  if (deny.isEmpty && allow.isEmpty) return true;
  final assigned = group.roleAssignments[userId] ?? const <String>[];
  final base =
      !deny.contains(kEveryonePostOverrideId) ||
      allow.contains(kEveryonePostOverrideId);
  final denied = assigned.any(deny.contains);
  final allowed = assigned.any(allow.contains);
  return (base && !denied) || allowed;
}

/// メンバーのタイムアウトで選べる期間（2026-12-22追加）。最長は1週間。
/// firestore.rulesの`timeouts`の上限（7日）と合わせておくこと。
const kMemberTimeoutChoices = <Duration>[
  Duration(minutes: 10),
  Duration(hours: 1),
  Duration(days: 1),
  Duration(days: 7),
];

/// タイムアウトの期限[until]が、[now]の時点でまだ効いているか。
bool isTimedOut(DateTime? until, DateTime now) =>
    until != null && until.isAfter(now);

/// この寄合で実際に使う既読機能のオン/オフを解決する。[room]の
/// `customSettingsEnabled`がtrueかつ`readReceiptsEnabledOverride`が
/// 設定されていればそちらを、それ以外は[group]全体の`readReceiptsEnabled`
/// を使う（2026-07-29追加）。
bool effectiveReadReceiptsEnabled({required Group group, Room? room}) {
  if (room?.customSettingsEnabled ?? false) {
    return room?.readReceiptsEnabledOverride ?? group.readReceiptsEnabled;
  }
  return group.readReceiptsEnabled;
}

/// この寄合で既読を「人数のみ」表示にするかを解決する（2026-11-14）。解決の規則は
/// [effectiveReadReceiptsEnabled]と同じ。
bool effectiveReadReceiptsCountOnly({required Group group, Room? room}) {
  if (room?.customSettingsEnabled ?? false) {
    return room?.readReceiptsCountOnlyOverride ?? group.readReceiptsCountOnly;
  }
  return group.readReceiptsCountOnly;
}

/// この寄合で「加入前のメッセージを新規メンバーに見せる」かを解決する
/// （2026-10-08追加）。[room]の`customSettingsEnabled`がtrueかつ
/// `historyVisibleOverride`が設定されていればそちらを、それ以外は[group]全体の
/// `historyVisibleToNewMembers`を使う。firestore.rulesの`historyVisible`と
/// 同じ判定にしておくこと。
bool effectiveHistoryVisible({required Group group, Room? room}) {
  if (room?.customSettingsEnabled ?? false) {
    return room?.historyVisibleOverride ?? group.historyVisibleToNewMembers;
  }
  return group.historyVisibleToNewMembers;
}

/// [userId]がこの寄合で閲覧出来るメッセージの最古時刻（`sentAt >= この値`）。
/// nullなら制限なし（加入時刻の記録が無い既存メンバー・長、又は履歴を見せる
/// 設定）。メッセージ取得クエリへそのまま`where`として渡す（firestore.rulesの
/// `list`は、クエリ自体が条件を満たす絞り込みを持たないと拒否される為）。
Timestamp? messageVisibleFrom({
  required Group group,
  required Room? room,
  required String userId,
}) {
  final joinedAt = group.memberJoinedAt[userId];
  if (joinedAt == null) return null;
  if (effectiveHistoryVisible(group: group, room: room)) return null;
  return joinedAt;
}

/// 送信者[userId]の呼び名に適用するフォントカラーを解決する。
/// [currentRoom]の`customSettingsEnabled`がtrueの間だけ
/// `rolePriorityOverride`を、それ以外は[group]の`rolePriority`を使い、
/// 優先順位の高い方から見て色を持つ最初の付与ロールの色を採用する。
/// どの付与ロールにも色が無ければ基準ロール（[GroupRole.isEveryone]）の色
/// （あれば）を使う。該当が無ければnull（呼び出し側は既定色にフォールバック
/// する）。
Color? resolveSenderColor({
  required Group group,
  required Room? currentRoom,
  required List<GroupRole> roles,
  required String userId,
}) {
  final rolesById = {for (final role in roles) role.roleId: role};
  final assignedIds = group.roleAssignments[userId] ?? const <String>[];
  if (assignedIds.isEmpty) {
    return _everyoneColor(roles);
  }

  final useOverride = currentRoom?.customSettingsEnabled ?? false;
  final priority = useOverride
      ? (currentRoom?.rolePriorityOverride ?? group.rolePriority)
      : group.rolePriority;
  for (final roleId in priority) {
    if (!assignedIds.contains(roleId)) continue;
    final role = rolesById[roleId];
    if (role?.color != null) {
      return Color(0xFF000000 | role!.color!);
    }
  }

  // 優先順位リストに載っていない付与ロール（作成直後など）も、色を持つ
  // ものがあれば拾う。無ければ基準ロールの色にフォールバックする。
  for (final roleId in assignedIds) {
    if (priority.contains(roleId)) continue;
    final role = rolesById[roleId];
    if (role?.color != null) {
      return Color(0xFF000000 | role!.color!);
    }
  }

  return _everyoneColor(roles);
}

Color? _everyoneColor(List<GroupRole> roles) {
  final everyone = roles.firstWhereOrNull((r) => r.isEveryone);
  final color = everyone?.color;
  return color != null ? Color(0xFF000000 | color) : null;
}
