import 'package:cloud_firestore/cloud_firestore.dart';

/// カスタムロールに持たせられる権限。DaiDaiに実在する管理操作にのみ対応させる
/// （Discordのボイスチャンネル・AutoMod等、DaiDaiに存在しない機能の権限は無い）。
class GroupPermission {
  GroupPermission._();

  /// 寄合の追加・削除。
  static const manageRooms = 'manageRooms';

  /// ロールの作成・編集・削除・メンバーへの付与。
  static const manageRoles = 'manageRoles';

  /// 既読機能のオン/オフ。
  static const manageReadReceipts = 'manageReadReceipts';

  /// 参加リクエストの承認・却下。
  static const manageJoinRequests = 'manageJoinRequests';

  /// 招待リンクの作成。
  static const createInvite = 'createInvite';

  /// botとWebhookの管理（受信Webhookの発行・削除。将来のbotアカウントの追加も
  /// この権限にする、2026-10-10追加）。
  static const manageBots = 'manageBots';

  /// ロールの権限セットの編集（2026-10-11追加）。これが無いと権限を変更出来ない
  /// （`manageRoles`だけでは、ロールの名前・色・付与・削除・優先順位まで）。
  /// 権限を自由に付けられる＝実質的に全権限を渡せる為、基準ロールには含めず、
  /// 長が信頼するロールにだけ付与する想定。
  static const managePermissions = 'managePermissions';

  /// 通話にBGMを流す（2026-11-03追加）。曲は再生する人の端末内にあり、サーバーには
  /// 上げない。基準ロール（全員）に初期で含める（既存の広場は一度きりの移行で追加する）。
  static const playBgm = 'playBgm';

  /// 広場のプロフィールカード（名前・説明・アイコン等。カード名＝広場名）の編集
  /// （2026-11-11追加）。以前はメンバー全員が編集できたため、基準ロール（全員）に
  /// 初期で含める。既存の広場は含まれていないので、長が権限の管理の「全員」列で付ける。
  static const editProfileCard = 'editProfileCard';

  /// 広場のカスタム絵文字の作成・名前の変更・削除（2026-12-01追加）。既存の広場も
  /// 含め、基準ロール（全員）には含めない。長が、権限の管理で信頼するロールに付ける。
  static const manageEmojis = 'manageEmojis';

  /// 談論・内談論の作成・削除、列の編集、内談論の閲覧メンバーの指定（2026-12-02追加）。
  /// 基準ロール（全員）に初期で含める（ユーザー決定）。既存の広場は含まれていないので、
  /// 長が権限の管理の「全員」列で付ける。カードの作成・返信・移動は、その談論の
  /// メンバーなら権限なしでできる。
  static const manageBoards = 'manageBoards';

  /// お触れの作成・削除・名前・見られる人の変更と、お触れへの投稿（2026-12-02追加）。
  /// 基準ロールには含めない。
  static const manageNotices = 'manageNotices';

  /// お触れへの投稿だけ（2026-12-02追加）。基準ロールには含めない。
  static const postNotices = 'postNotices';

  /// メンバーのタイムアウト（広場の全寄合で、メッセージとぺったんの送信を、期限まで止める）
  /// と、その解除（2026-12-22追加）。基準ロール（全員）には含めず、長が信頼するロールに
  /// だけ付ける。メンバーを外す・BANは、従来どおり長だけ。
  static const moderateMembers = 'moderateMembers';

  static const all = {
    manageRooms,
    manageRoles,
    manageReadReceipts,
    manageJoinRequests,
    createInvite,
    manageBots,
    managePermissions,
    playBgm,
    editProfileCard,
    manageEmojis,
    manageBoards,
    manageNotices,
    postNotices,
    moderateMembers,
  };
}

/// 広場のカスタムロール。名前・色（呼び名のフォントカラー）に加え、権限
/// （[GroupPermission]の部分集合）を持つ。長（[Group.ownerId]）は常に全権限を
/// 持つ特別な存在としてロールとは別枠で扱う（`memberRoles`の「モデレーター」は
/// 廃止し、この仕組みに統合した、2026-07-28）。
///
/// 広場には必ず1件、削除・メンバーからの除外が出来ない基準ロール
/// （[isEveryone]、Discordの`@everyone`相当）が存在し、全メンバーに暗黙に
/// 適用される。それ以外のロールは[Group.roleAssignments]で複数付与出来る。
class GroupRole {
  const GroupRole({
    required this.roleId,
    required this.groupId,
    required this.name,
    required this.color,
    required this.permissions,
    this.isEveryone = false,
    this.createdAt,
  });

  final String roleId;
  final String groupId;
  final String name;

  /// 0xRRGGBB形式（アルファ無し）。nullなら呼び名の色を上書きしない
  /// （色を持たないロール、又は[isEveryone]の既定値）。
  final int? color;

  final Set<String> permissions;

  /// 全メンバーに自動適用される基準ロールかどうか。広場に1件だけ存在する。
  final bool isEveryone;

  /// ロール一覧の並び順（作成順）に使う。
  final Timestamp? createdAt;

  factory GroupRole.fromJson(String roleId, Map<String, dynamic> json) {
    return GroupRole(
      roleId: roleId,
      groupId: json['groupId'] as String,
      name: json['name'] as String,
      color: json['color'] as int?,
      permissions: Set<String>.from(json['permissions'] as List? ?? const []),
      isEveryone: json['isEveryone'] as bool? ?? false,
      createdAt: json['createdAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'groupId': groupId,
      'name': name,
      'color': color,
      'permissions': permissions.toList(),
      'isEveryone': isEveryone,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    };
  }
}
