import 'package:cloud_firestore/cloud_firestore.dart';

import 'group_profile_card.dart';

/// 広場（Group） - 3人以上のグループチャット
class Group {
  const Group({
    required this.groupId,
    required this.name,
    required this.ownerId,
    required this.memberIds,
    required this.memberRoles,
    this.profileCard,
    this.createdAt,
    this.lastMessageAt,
    this.lastMessageSenderId,
    this.lastMessageContentType,
    this.lastMessagePreview,
    this.readReceiptsEnabled = true,
    this.readReceiptsCountOnly = false,
    this.roleAssignments = const {},
    this.rolePriority = const [],
    this.joinRoleId,
    this.memberPermissions = const {},
    this.roomsEnabled = true,
    this.roomOrder = const [],
    this.boardOrder = const [],
    this.noticeOrder = const [],
    this.itemOrder = const [],
    this.historyVisibleToNewMembers = false,
    this.memberJoinedAt = const {},
    this.requiresApproval = true,
    this.isPublic = false,
    this.publicLanguage,
  });

  final String groupId;
  final String name;

  /// 長（オーナー）のuserId。常に全権限を持つ特別な存在で、カスタムロールの
  /// 付与・削除とは独立している。作成者が初期値だが、`GroupRepository.
  /// transferOwnership`で後から他のメンバーへ譲渡出来る（2026-07-28追加）。
  final String ownerId;
  final List<String> memberIds;

  /// userId -> role (owner | member)。「モデレーター」は廃止し
  /// カスタムロール（[roleAssignments]）に統合した（2026-07-28）。
  /// メンバー一覧の表示・退会時のクリーンアップ以外の権限判定には使わない
  /// （権限判定は[ownerId]と[memberPermissions]を使う）。
  final Map<String, String> memberRoles;

  /// userId -> [GroupRole.roleId]のリスト（広場全体でのカスタムロール付与、
  /// 複数可）。全メンバーに暗黙適用される基準ロール（`isEveryone`）は
  /// ここには含めない。
  final Map<String, List<String>> roleAssignments;

  /// カスタムロールの優先順位（呼び名の色を決める順序、先頭が最優先）。
  /// 基準ロール（`isEveryone`）は含めない＝常に最下位。寄合毎に
  /// `Room.rolePriorityOverride`で上書き出来る。
  final List<String> rolePriority;

  /// 参加した人に、自動で付けるロールのid（2026-12-22追加）。招待リンク・公開の広場・承認の
  /// どれで入っても付く。外すのは、長などが、メンバーからロールを外す操作で個別に行う。
  /// 基準ロールは指定できない。無ければ、何も付けない。
  final String? joinRoleId;

  /// userId -> 有効な権限文字列のリスト（[GroupPermission]、基準ロール込みで
  /// 解決済み）。firestore.rulesがロールドキュメントを跨いで動的に権限を
  /// 判定出来ない為、`GroupRepository`がロール・付与の変更のたびに
  /// 再計算してここに非正規化して持たせる（`Room.memberIds`と同じ設計）。
  final Map<String, List<String>> memberPermissions;

  /// 既読機能のオン/オフ（広場全体・長のみ変更可）。オフにすると全ての寄合の
  /// 全メッセージ・全メンバー分の既読履歴をサーバーから削除する
  /// （`GroupRepository.setReadReceiptsEnabled`参照）。
  final bool readReceiptsEnabled;

  /// 既読を「人数のみ」表示にするか（2026-11-14）。trueの間、メッセージの✓の横に
  /// 読んだ人数だけを出し、タップしても既読者の一覧は出さない。既読の記録
  /// （`Message.readBy`）自体は変えず、画面に出さないだけ。[readReceiptsEnabled]が
  /// falseの間は意味を持たない。
  final bool readReceiptsCountOnly;

  /// 広場を代表するプロフィールカード（最大1枚）。未作成ならnull。
  /// メンバー全員が編集出来る（`_ProfileTabState`の個人カードとは異なり
  /// 所有者・モデレーター限定ではない）。
  final GroupProfileCard? profileCard;

  final Timestamp? createdAt;

  /// どの寄合に投稿しても更新される、広場全体での直近メッセージ時刻。
  /// 語らい一覧（TalksTab）の並び順に使う（2026-09-02追加。それまでは
  /// `Room.lastMessageAt`しか無く、広場トップレベルには無かったため
  /// 一覧が並べ替えできなかった）。
  final Timestamp? lastMessageAt;

  /// [lastMessageAt]の送信者userId。語らい一覧の「未読優先」並べ替えで、
  /// 自分が送信した会話を未読扱いしない為に使う（2026-09-02追加）。
  final String? lastMessageSenderId;

  /// [lastMessageAt]時点のメッセージの`Message.contentType`
  /// （text/image/video/file/sticker/call等）。語らい一覧のプレビュー表示で、
  /// テキスト以外は種類に応じたラベル（「[画像]」等）に変換する為に使う
  /// （2026-09-02追加）。
  final String? lastMessageContentType;

  /// [lastMessageContentType]が`text`/`call`の時だけ入る、切り詰め済みの
  /// 本文プレビュー（`messageSnippetOf`）。それ以外の種類はnull
  /// （表示ラベルはロケール依存のためUI側で解決する、2026-09-02追加）。
  final String? lastMessagePreview;

  /// 複数の寄合（テキストチャンネル）を扱うか。falseの場合はサイドバーの
  /// 寄合一覧を出さず、この広場が持つ唯一の寄合だけを使う単一モード
  /// （2026-07-29追加）。作成時にどちらか選び、後からハンバーガーメニューの
  /// 「寄合を複数扱う」でtrueへ切り替えられる。falseへ戻す（オフにする）
  /// ことも、寄合が1つだけの場合に限り可能（`GroupRepository.
  /// setRoomsEnabled`が件数を検証する）。既存データ（この機能追加前に
  /// 作られた広場）は全てtrue扱いにする（fromJsonのデフォルト値、既存の
  /// 複数寄合表示を維持する為）。独立していた`roomFeatureDisabled`
  /// フィールド——寄合の名前変更・削除メニューの表示/非表示のみを切り替える
  /// 3択目——は、この`roomsEnabled`のオン/オフだけで十分と判断し2026-09-14に
  /// 廃止した。
  final bool roomsEnabled;

  /// 寄合一覧（サイドバー）の表示順（寄合idの並び、先頭が最上位、
  /// 2026-09-08追加）。ここに含まれない寄合（新規作成直後・機能追加前の
  /// 既存データ）は、従来通り`Room.createdAt`順で末尾に追加される
  /// （呼び出し側`talks_tab.dart`が突き合わせる）。含まれていても既に
  /// 削除済みの寄合idは単に無視される。
  final List<String> roomOrder;

  /// 談論・内談論の並び順（談論idの並び、2026-12-02追加）。含まれない談論は、作成順で末尾に並ぶ。
  final List<String> boardOrder;

  /// お触れ・内お触れの並び順（お触れのidの並び、2026-12-02）。談論の[boardOrder]と同じ扱い。
  final List<String> noticeOrder;

  /// 寄合・談論・お触れを、種別をまたいで1本に並べた並び順（項目id、2026-12-02）。寄合はそのid、
  /// 談論は`board:`＋id、お触れは`notice:`＋id。空なら、寄合・談論・お触れの順。
  final List<String> itemOrder;

  /// 新しく加入したメンバーに、加入前のメッセージを見せるか（2026-10-08追加、
  /// 既定false）。寄合毎に[Room.historyVisibleOverride]で上書き出来る
  /// （`effectiveHistoryVisible`参照）。対象はメッセージ（添付含む）のみで、
  /// アルバム・ノート・カレンダー・投票は共有物のため従来どおり全員に見える。
  /// フィールド欠落（この機能追加前の広場）もfalse扱い。但し制限がかかるのは
  /// [memberJoinedAt]に記録された今後の新規加入者だけで、既存メンバーは変わらない。
  final bool historyVisibleToNewMembers;

  /// 新規加入（参加リクエストの承認）時にだけサーバー時刻で記録する、
  /// userId→加入時刻（2026-10-08追加）。キーが無いメンバー（この機能追加前の
  /// メンバー・広場作成者）は制限なしで全履歴が見える。退会で削除し、再加入は
  /// 新規扱い（加入し直した時刻以降のみ）。firestore.rulesが、メッセージの
  /// 読み取り可否（`sentAt >= 加入時刻`）の根拠にする。
  final Map<String, Timestamp> memberJoinedAt;

  /// 参加に長（`manageJoinRequests`権限者）の承認が必要か（2026-10-11追加、
  /// 既定true）。falseなら招待リンクから誰でもすぐ参加出来る（Cloud Functionsの
  /// `joinGroup`経由）。欠落した既存文書は承認必須として読む。
  final bool requiresApproval;

  /// 公開の広場か（旧称: 表広場、2026-12-02）。欠落は内広場。公開にする操作は
  /// Cloud Functionsの`setGroupPublic`だけが行い、クライアントからは書けない
  /// （firestore.rules）ため、`toJson`には含めない。
  final bool isPublic;

  /// 公開の広場の言語（`ja`・`en`・`fr`）。[isPublic]の時だけ入る。
  final String? publicLanguage;

  factory Group.fromJson(String groupId, Map<String, dynamic> json) {
    final profileCardJson = json['profileCard'] as Map<String, dynamic>?;
    return Group(
      groupId: groupId,
      name: json['name'] as String,
      ownerId: json['ownerId'] as String,
      memberIds: List<String>.from(json['memberIds'] as List),
      memberRoles: Map<String, String>.from(json['memberRoles'] as Map),
      profileCard: profileCardJson != null
          ? GroupProfileCard.fromJson(profileCardJson)
          : null,
      createdAt: json['createdAt'] as Timestamp?,
      lastMessageAt: json['lastMessageAt'] as Timestamp?,
      lastMessageSenderId: json['lastMessageSenderId'] as String?,
      lastMessageContentType: json['lastMessageContentType'] as String?,
      lastMessagePreview: json['lastMessagePreview'] as String?,
      readReceiptsEnabled: json['readReceiptsEnabled'] as bool? ?? true,
      readReceiptsCountOnly: json['readReceiptsCountOnly'] as bool? ?? false,
      roleAssignments: _decodeRoleAssignments(json['roleAssignments']),
      rolePriority: List<String>.from(
        json['rolePriority'] as List? ?? const [],
      ),
      joinRoleId: json['joinRoleId'] as String?,
      memberPermissions: (json['memberPermissions'] as Map? ?? const {}).map(
        (key, value) =>
            MapEntry(key as String, List<String>.from(value as List)),
      ),
      roomsEnabled: json['roomsEnabled'] as bool? ?? true,
      roomOrder: List<String>.from(json['roomOrder'] as List? ?? const []),
      boardOrder: List<String>.from(json['boardOrder'] as List? ?? const []),
      noticeOrder: List<String>.from(json['noticeOrder'] as List? ?? const []),
      itemOrder: List<String>.from(json['itemOrder'] as List? ?? const []),
      historyVisibleToNewMembers:
          json['historyVisibleToNewMembers'] as bool? ?? false,
      memberJoinedAt: {
        for (final entry
            in (json['memberJoinedAt'] as Map? ?? const {}).entries)
          if (entry.value is Timestamp)
            entry.key as String: entry.value as Timestamp,
      },
      requiresApproval: json['requiresApproval'] as bool? ?? true,
      isPublic: json['isPublic'] as bool? ?? false,
      publicLanguage: json['publicLanguage'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'ownerId': ownerId,
      'memberIds': memberIds,
      'memberRoles': memberRoles,
      'profileCard': profileCard?.toJson(),
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'lastMessageAt': lastMessageAt,
      'lastMessageSenderId': lastMessageSenderId,
      'lastMessageContentType': lastMessageContentType,
      'lastMessagePreview': lastMessagePreview,
      'readReceiptsEnabled': readReceiptsEnabled,
      'readReceiptsCountOnly': readReceiptsCountOnly,
      'roleAssignments': roleAssignments,
      'rolePriority': rolePriority,
      if (joinRoleId != null) 'joinRoleId': joinRoleId,
      'memberPermissions': memberPermissions,
      'roomsEnabled': roomsEnabled,
      'roomOrder': roomOrder,

      'boardOrder': boardOrder,
      'noticeOrder': noticeOrder,
      'itemOrder': itemOrder,
      'historyVisibleToNewMembers': historyVisibleToNewMembers,
      'memberJoinedAt': memberJoinedAt,
      'requiresApproval': requiresApproval,
    };
  }
}

/// [Group.roleAssignments]のfromJson用。旧形式（`Map<String, String>`＝
/// 1人1ロールだった頃のデータ）が万一残っていても空扱いにする
/// （本番はまだテストデータのみの為、フィールドごと作り直す方針）。
Map<String, List<String>> _decodeRoleAssignments(Object? json) {
  if (json is! Map) return const {};
  final result = <String, List<String>>{};
  for (final entry in json.entries) {
    final value = entry.value;
    if (value is List) {
      result[entry.key as String] = List<String>.from(value);
    }
  }
  return result;
}

/// お部屋（Room） - 広場内の実際に会話する場所。
/// 寄合の投稿の上書き（[Room.postDenyRoleIds]・[Room.postAllowRoleIds]）で、
/// 基準ロール（全員）を表す印。基準ロールのidは広場ごとに違う為、固定の印にする。
const kEveryonePostOverrideId = '@everyone';

/// フェーズ1では節（カテゴリ）機能は使わず、広場作成時に1つだけ自動生成する。
class Room {
  const Room({
    required this.roomId,
    required this.groupId,
    required this.name,
    required this.memberIds,
    this.lastMessageAt,
    this.createdAt,
    this.roomDeletionRequestedBy,
    this.rolePriorityOverride,
    this.customSettingsEnabled = false,
    this.readReceiptsEnabledOverride,
    this.readReceiptsCountOnlyOverride,
    this.historyVisibleOverride,
    this.pinnedMessageIds = const [],
    this.isPrivate = false,
    this.postDenyRoleIds = const [],
    this.postAllowRoleIds = const [],
  });

  final String roomId;
  final String groupId;
  final String name;

  /// 内寄合（鍵付きの寄合、2026-12-02追加）。trueの間、[memberIds]は広場の全員ではなく、
  /// 長が選んだ人だけ。広場への参加承認でも、新しいメンバーは自動では足されない。
  final bool isPrivate;

  /// 広場のmemberIdsを非正規化して保持（セキュリティルールでの参照を単純化する為）。
  final List<String> memberIds;
  final Timestamp? lastMessageAt;

  /// この寄合限定でのロール優先順位の上書き。[customSettingsEnabled]が
  /// trueの間のみ有効（nullなら広場全体の`Group.rolePriority`を使う、
  /// 2026-07-28追加、寄合毎の個別ロール付与という以前の設計から変更）。
  final List<String>? rolePriorityOverride;

  /// 「この寄合独自の設定」トグル（2026-07-29追加）。trueの間、
  /// [rolePriorityOverride]・[readReceiptsEnabledOverride]・自分の通知オフ
  /// （`ConversationPrefs.roomNotificationOverrides`）が、広場全体の設定
  /// （`Group.rolePriority`/`Group.readReceiptsEnabled`/`ConversationPrefs.
  /// notificationsMuted`）より優先して適用される。falseの間は広場全体の
  /// 設定がそのまま使われ、この寄合固有の値は保存されていても無視される。
  /// 既存データ（この機能追加前に`rolePriorityOverride`を設定していた寄合）は
  /// fromJsonでtrue扱いにし、既存の上書き適用を維持する。
  final bool customSettingsEnabled;

  /// この寄合限定での既読機能オン/オフの上書き。[customSettingsEnabled]が
  /// trueの間のみ有効（nullなら広場全体の`Group.readReceiptsEnabled`を使う、
  /// 2026-07-29追加）。
  final bool? readReceiptsEnabledOverride;

  /// この寄合限定での「既読は人数のみ表示」の上書き（2026-11-14）。
  /// [customSettingsEnabled]がtrueの間のみ有効（nullなら広場全体の
  /// [Group.readReceiptsCountOnly]を使う）。
  final bool? readReceiptsCountOnlyOverride;

  /// この寄合限定での「加入前のメッセージを新規メンバーに見せるか」の上書き。
  /// [customSettingsEnabled]がtrueの間のみ有効（nullなら広場全体の
  /// [Group.historyVisibleToNewMembers]を使う、2026-10-08追加）。
  final bool? historyVisibleOverride;

  /// この寄合への投稿を、ロール単位で禁止・許可する上書き（2026-12-22追加）。
  /// [customSettingsEnabled]がtrueの間だけ有効。要素はロールid。基準ロール（全員）は
  /// [kEveryonePostOverrideId]で表す。何も設定しなければ、全員が投稿できる。
  /// 判定は`canPostInRoom`（lib/utils/group_permissions.dart）で、firestore.rulesの
  /// `canPostToRoom`と同じ規則にしておく。
  final List<String> postDenyRoleIds;
  final List<String> postAllowRoleIds;

  /// 寄合一覧の並び順（作成順）に使う。
  final Timestamp? createdAt;

  /// この寄合の削除を実行中の長・モデレーターのuserId。nullなら削除中で
  /// ない通常状態。削除操作の間だけ立てるマーカーで、これが立っている間は
  /// メンバーなら誰でもこの寄合のメッセージを物理削除出来る
  /// （`GroupRepository.deleteRoom`、firestore.rules参照）。
  final String? roomDeletionRequestedBy;

  /// ピン留めされたメッセージidの一覧。配列の末尾が最後にピン留めしたもの
  /// （表示時は逆順にして新しいピン留めを上に出す）。
  final List<String> pinnedMessageIds;

  factory Room.fromJson(String roomId, Map<String, dynamic> json) {
    final priorityOverrideJson = json['rolePriorityOverride'];
    final pinnedJson = json['pinnedMessageIds'];
    return Room(
      roomId: roomId,
      groupId: json['groupId'] as String,
      name: json['name'] as String,
      memberIds: List<String>.from(json['memberIds'] as List),
      lastMessageAt: json['lastMessageAt'] as Timestamp?,
      createdAt: json['createdAt'] as Timestamp?,
      roomDeletionRequestedBy: json['roomDeletionRequestedBy'] as String?,
      rolePriorityOverride: priorityOverrideJson is List
          ? List<String>.from(priorityOverrideJson)
          : null,
      // 既存データ（この機能追加前に作られた寄合）は、rolePriorityOverride
      // が既に設定されていればtrue扱いにして従来の上書き適用を維持する。
      customSettingsEnabled:
          json['customSettingsEnabled'] as bool? ??
          (priorityOverrideJson is List),
      readReceiptsEnabledOverride: json['readReceiptsEnabledOverride'] as bool?,
      readReceiptsCountOnlyOverride:
          json['readReceiptsCountOnlyOverride'] as bool?,
      historyVisibleOverride: json['historyVisibleOverride'] as bool?,
      isPrivate: json['isPrivate'] as bool? ?? false,
      postDenyRoleIds: json['postDenyRoleIds'] is List
          ? List<String>.from(json['postDenyRoleIds'] as List)
          : const [],
      postAllowRoleIds: json['postAllowRoleIds'] is List
          ? List<String>.from(json['postAllowRoleIds'] as List)
          : const [],
      pinnedMessageIds: pinnedJson is List
          ? List<String>.from(pinnedJson)
          : const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'groupId': groupId,
      'name': name,
      'memberIds': memberIds,
      'lastMessageAt': lastMessageAt,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'roomDeletionRequestedBy': roomDeletionRequestedBy,
      'rolePriorityOverride': rolePriorityOverride,
      'customSettingsEnabled': customSettingsEnabled,
      'readReceiptsEnabledOverride': readReceiptsEnabledOverride,
      'readReceiptsCountOnlyOverride': readReceiptsCountOnlyOverride,
      'historyVisibleOverride': historyVisibleOverride,
      'pinnedMessageIds': pinnedMessageIds,
      'isPrivate': isPrivate,
      'postDenyRoleIds': postDenyRoleIds,
      'postAllowRoleIds': postAllowRoleIds,
    };
  }
}
