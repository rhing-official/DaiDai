import 'package:cloud_firestore/cloud_firestore.dart';

/// メッセージを既読にしたユーザー1人分の記録。
class MessageReadReceipt {
  const MessageReadReceipt({required this.userId, this.readAt});

  final String userId;
  final Timestamp? readAt;

  factory MessageReadReceipt.fromJson(Map<String, dynamic> json) {
    return MessageReadReceipt(
      userId: json['userId'] as String,
      readAt: json['readAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toJson() => {'userId': userId, 'readAt': readAt};
}

/// リアクションの固定絵文字セット（firestore.rulesの許可リストと必ず一致させること）。
const kReactionEmojis = ['👍', '❤️', '😂', '😮', '😢', '🙏'];

/// contentType='file'|'image'|'video'（添付メッセージ）専用のメタデータ
/// （技術仕様書5.2参照、2026-08-10追加）。
class MessageFileMetadata {
  const MessageFileMetadata({
    required this.url,
    required this.fileName,
    required this.extension,
    required this.sizeBytes,
    required this.mimeType,
    this.compressionType,
    this.thumbnailUrl,
    this.playbackPath,
    this.playbackUrl,
  });

  /// Firebase StorageのダウンロードURL。
  final String url;

  /// 送信時のファイル名（表示用）。
  final String fileName;

  /// ドット無し・小文字の拡張子（拡張子が無い場合は空文字）。
  final String extension;

  final int sizeBytes;
  final String mimeType;

  /// 画像のみ設定（webp|lossless|raw）。ファイル・動画はnull。
  final String? compressionType;

  /// 動画のみ設定（Cloud Functions側で送信後に1フレーム抽出して生成、
  /// プッシュ通知のプレビュー画像に使う、2026-08-31追加）。生成完了までの
  /// 間・画像・ファイルはnull。
  final String? thumbnailUrl;

  /// 動画のみ。重い動画（高ビットレート・4Kなど）の再生用の軽い版（最大1080p・約8Mbps以下の
  /// H.264）の保存先パス（真の情報）とそのダウンロードURL（併記）。サーバー
  /// （Cloud Functions `generatePlaybackVideo`）が送信後に作って書き込む（2026-11-08）。
  /// まだ無い間・軽い動画・それ以前の動画はnull（元の[url]を再生する）。ビューアの再生にだけ
  /// 使い、ダウンロード・共有・転送は元の[url]のまま。クライアントからは書かない。
  final String? playbackPath;
  final String? playbackUrl;

  factory MessageFileMetadata.fromJson(Map<String, dynamic> json) {
    return MessageFileMetadata(
      url: json['url'] as String,
      fileName: json['fileName'] as String,
      extension: json['extension'] as String,
      sizeBytes: json['sizeBytes'] as int,
      mimeType: json['mimeType'] as String,
      compressionType: json['compressionType'] as String?,
      thumbnailUrl: json['thumbnailUrl'] as String?,
      playbackPath: json['playbackPath'] as String?,
      playbackUrl: json['playbackUrl'] as String?,
    );
  }

  /// 種別（画像・動画・その他）は`mimeType`から決める。`contentType='multi'`の
  /// メッセージが画像・動画・ファイルを混在して持つ際の振り分けに使う
  /// （2026-10-16追加）。
  bool get isImage => mimeType.startsWith('image/');
  bool get isVideo => mimeType.startsWith('video/');
  bool get isMedia => isImage || isVideo;

  Map<String, dynamic> toJson() => {
    'url': url,
    'fileName': fileName,
    'extension': extension,
    'sizeBytes': sizeBytes,
    'mimeType': mimeType,
    'compressionType': compressionType,
    'thumbnailUrl': thumbnailUrl,
    // サーバーが書く値を、クライアントの書き込みで消さない為、あるときだけ含める。
    if (playbackPath != null) 'playbackPath': playbackPath,
    if (playbackUrl != null) 'playbackUrl': playbackUrl,
  };
}

/// contentType='sticker'（ぺったん送信メッセージ）専用のメタデータ
/// （技術仕様書7.4参照、2026-08-11追加）。
class MessageStickerData {
  const MessageStickerData({required this.stickerId, required this.stickerUrl});

  final String stickerId;
  final String stickerUrl;

  factory MessageStickerData.fromJson(Map<String, dynamic> json) {
    return MessageStickerData(
      stickerId: json['stickerId'] as String,
      stickerUrl: json['stickerUrl'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'stickerId': stickerId,
    'stickerUrl': stickerUrl,
  };
}

/// 1つのメッセージにまとめて送れる添付の最大件数（2026-10-16追加、
/// `firestore.rules`の`attachments.size() <= 10`と必ず一致させること）。
const kMaxMultiAttachments = 10;

/// 返信の引用プレビュー用にcontentを切り詰める。
String messageSnippetOf(String content) {
  const maxLength = 80;
  final singleLine = content.replaceAll('\n', ' ');
  if (singleLine.length <= maxLength) return singleLine;
  return '${singleLine.substring(0, maxLength)}…';
}

List<String> _stringList(Object? v) =>
    v is List ? v.whereType<String>().toList() : const [];

/// 送信時に渡す`@`メンションの宛先（2026-10-11追加、[Message]のmention系
/// フィールドと対応）。
class MessageMentions {
  const MessageMentions({
    this.userIds = const [],
    this.roleIds = const [],
    this.everyone = false,
    this.labels = const [],
  });

  static const none = MessageMentions();

  final List<String> userIds;
  final List<String> roleIds;
  final bool everyone;
  final List<String> labels;

  bool get isEmpty => userIds.isEmpty && roleIds.isEmpty && !everyone;
}

/// 二重返信の2件目の返信先を、送信処理まで運ぶための入れ物（2026-11-06）。
/// 返信先は`Message? replyTo`として十数箇所の送信関数を通る為、引数の型を変えずに
/// 1件目の`Message`に2件目を結び付ける。`Message`自体は不変のまま、表（Expando）で持つ。
final Expando<Message> _secondReplyTargets = Expando<Message>('secondReply');

/// [primary]の二重返信の2件目（無ければnull）。
Message? secondReplyOf(Message? primary) =>
    primary == null ? null : _secondReplyTargets[primary];

/// [primary]に二重返信の2件目[second]を結び付ける（nullで解除）。
void setSecondReply(Message primary, Message? second) {
  _secondReplyTargets[primary] = second;
}

class Message {
  const Message({
    required this.messageId,
    required this.conversationId,
    required this.conversationType,
    required this.senderId,
    this.senderRhingSeed,
    this.botName,
    this.assistantOwnerId,
    this.botIconUrl,
    required this.content,
    required this.contentType,
    this.sentAt,
    this.hiddenFor = const [],
    this.silent = false,
    this.mentionedUserIds = const [],
    this.mentionedRoleIds = const [],
    this.mentionEveryone = false,
    this.mentionLabels = const [],
    this.customEmojis = const {},
    this.readBy = const [],
    this.replyToMessageId,
    this.replyToSenderId,
    this.replyToSenderRhingSeed,
    this.replyToSnippet,
    this.replyTo2MessageId,
    this.replyTo2SenderId,
    this.replyTo2SenderRhingSeed,
    this.replyTo2Snippet,
    this.editedAt,
    this.reactions = const {},
    this.callStartedAt,
    this.callDurationSeconds,
    this.callIsVideo,
    this.callResult,
    this.accountDeletionResponse,
    this.fileMetadata,
    this.attachments = const [],
    this.caption,
    this.stickerData,
    this.calendarEventId,
    this.scheduleCoordinationId,
    this.pollId,
    this.noteId,
    this.expiresAt,
    this.attachmentsExpired = false,
  });

  final String messageId;
  final String conversationId;
  final String conversationType; // dm | seat | room
  final String senderId;

  /// 送信者のRhing Seed（グループ会話でアイコン・名前を表示する為の非正規化）。
  final String? senderRhingSeed;

  /// 受信Webhook由来の投稿（bot・API段階1、2026-10-10追加）のBOT名。
  /// 人間のメッセージでは常にnull。非nullなら[senderId]は`webhook:{id}`で
  /// `users`ドキュメントを持たず、UIは名前と「BOT」バッジで表示する。
  /// Cloud Functions（Admin SDK）だけが書き込める（firestore.rules参照）。
  final String? botName;

  /// AIエージェント連携（bot API、2026-11-09）の投稿の持ち主（所有者のuserId）。非nullなら
  /// [botName]はAI連携の名前だけで、表示は「名前（その語らいでの持ち主の呼び名）」に
  /// する（`_SenderName`）。Cloud Functionsだけが書き込む。クライアントは書かない。
  final String? assistantOwnerId;

  /// お便り（運営の発信元、`senderId`は`system:official`）の表示用アイコンURL
  /// （2026-10-10追加）。Firestoreには保存せず、`announcements`を[Message]へ
  /// 写す時にクライアントが`system/official`から埋める（[botName]と同じく
  /// `users`ドキュメントを持たない発信元の表示に使う）。
  final String? botIconUrl;
  final String content;
  // text | image | file | sticker | video | call | accountDeleted
  // | botAdded | botRemoved（botの追加・削除のお知らせ、本文はBOT名、2026-11-09）
  // | calendarEventCreated | scheduleCoordinationCreated | pollCreated
  // | noteCreated
  final String contentType;
  final Timestamp? sentAt;

  /// このメッセージを自分のアカウントから見えなくした（範囲選択削除した）
  /// ユーザーのuserId一覧。実際にはサーバーから削除せず、本人の画面にだけ
  /// 表示しない（他の参加者には引き続き見える）。会話の参加者全員が
  /// ここに含まれた時点で、クライアントがサーバーから物理削除する
  /// （`DirectMessageRepository.hideMessagesForMe`/
  /// `GroupRepository.hideRoomMessagesForMe`参照）。
  final List<String> hiddenFor;

  /// 送信者が「相手に通知せず送る」を選んだメッセージかどうか。
  /// FCMのプッシュ通知基盤が実装された際、このフラグが立っているメッセージは
  /// 通知を送らないようにする想定（実装内容.md参照）。
  final bool silent;

  /// `@`メンション（2026-10-11追加）。本文は`@表示名`のプレーン文字列のままで、
  /// 宛先は本文とは別にIDで持つ（表示名が後から変わっても通知先がずれない）。
  /// 個人宛（広場・一対とも）。
  final List<String> mentionedUserIds;

  /// ロール宛（広場のみ、権限は不要）。
  final List<String> mentionedRoleIds;

  /// `@everyone`（広場のみ、権限は不要）。
  final bool mentionEveryone;

  /// 本文中でメンションとして色付けする文字列（`@`込み、例: `@新`）。
  /// 本文はプレーンなので、どの`@…`が宛先指定なのかを区別する為に持つ。
  final List<String> mentionLabels;

  /// 本文中の`:名前:`が指すカスタム絵文字の写し（名前→Storageのパス、使った分だけ、
  /// 2026-12-01）。後から絵文字の名前を変えても消しても、過去のメッセージが壊れず、
  /// 他の広場・一対でも画像を引ける。URLではなくパスを持つ（自前化の方針）。
  final Map<String, String> customEmojis;

  bool get hasMentions =>
      mentionEveryone ||
      mentionedUserIds.isNotEmpty ||
      mentionedRoleIds.isNotEmpty;

  /// このメッセージを読んだユーザーの一覧（送信者本人は含まない想定）。
  final List<MessageReadReceipt> readBy;

  /// 返信元メッセージのid。nullなら返信ではない通常メッセージ。
  final String? replyToMessageId;

  /// 返信元メッセージの送信者（送信時点の非正規化）。返信元が読み込み済み
  /// ウィンドウ外や送信取り消し済みでも引用プレビューを表示し続ける為に持つ。
  /// 表示側（`_MessageRow`）は、現在ロード済みのリストに返信元の実物が
  /// あればそちらを優先し（最新の内容・編集済みラベルを反映出来る）、
  /// 無ければこのフィールドにフォールバックする。
  final String? replyToSenderId;
  final String? replyToSenderRhingSeed;

  /// 返信元メッセージの本文スニペット（返信作成時点の内容、非正規化）。
  /// 返信元が送信取り消しされた場合は、`unsendMessage`/`unsendRoomMessage`が
  /// この引用メッセージ側のreplyTo系フィールドをまとめてクリアする
  /// （送信取り消しは相手側にも痕跡を残さない、という仕様の為）。
  final String? replyToSnippet;

  /// 二重返信の2件目の返信先（2026-11-06）。1件目（`replyTo…`）と同じ形の非正規化
  /// フィールドで、1件目が無くても単独で持ち得る（1件目だけ送信取り消しされた場合）。
  /// 送信取り消しは、取り消されたメッセージを引用している側のこれらもクリアする。
  final String? replyTo2MessageId;
  final String? replyTo2SenderId;
  final String? replyTo2SenderRhingSeed;
  final String? replyTo2Snippet;

  /// 編集済みの場合の最終編集日時。nullなら未編集。
  final Timestamp? editedAt;

  /// このメッセージへのリアクション。key=リアクションしたuserId、
  /// value=そのユーザーが付けている[kReactionEmojis]の絵文字一覧
  /// （2026-08-05変更、以前は1ユーザー1個までだったが、複数の異なる
  /// 絵文字を同時に付けられるよう変更した。同じ絵文字を選び直すと
  /// その絵文字だけ解除される）。
  final Map<String, List<String>> reactions;

  /// contentType='call'（通話履歴メッセージ）専用のフィールド。通話が実際に
  /// 接続した（応答された）場合のみ発信者側から送られる（不在着信・拒否は
  /// 対象外）。[content]には表示用のフォールバック文言（「通話が終了しました」）
  /// を入れておき、UI（`_MessageRow`）はこれらのフィールドがあれば専用の
  /// 通話サマリー表示に切り替える。
  final Timestamp? callStartedAt;
  final int? callDurationSeconds;
  final bool? callIsVideo;

  /// 通話の結果（`completed`: つながった、`missed`: 不在着信・拒否、2026-11-17）。
  /// nullは旧データ（`completed`扱い）。サーバー（Cloud Functions）が書く。
  final String? callResult;
  bool get isMissedCall => callResult == 'missed';

  /// 呼び出しが終わる前に発信側が切った通話（2026-11-18）。
  bool get isCancelledCall => callResult == 'cancelled';

  /// contentType='accountDeleted'（アカウント削除通知）専用フィールド。
  /// DMでのみ使う（広場では常にnull=表示のみで応答不要）。[senderId]には
  /// 削除されたユーザーのuserIdをそのまま入れる（'call'タイプが発信者の
  /// userIdをsenderIdに使うのと同じ考え方）。相手が「いいえ」を選ぶと
  /// 'declined'になり、以後はい/いいえボタンを表示しなくなる（「はい」の
  /// 場合はDM自体が物理削除されるため状態を持つ必要が無い）。
  final String? accountDeletionResponse;

  /// contentType='file'|'image'|'video'専用のメタデータ。それ以外の
  /// contentTypeでは常にnull。
  final MessageFileMetadata? fileMetadata;

  /// contentType='multi'（複数添付を1つにまとめたメッセージ、2026-10-16追加、
  /// 最大[kMaxMultiAttachments]件）専用。画像・動画・ファイルが混在しうる。
  /// [fileMetadata]には先頭要素も入れる（単一前提のコード・通知の保険）。
  /// それ以外のcontentTypeでは常に空。
  final List<MessageFileMetadata> attachments;

  /// 添付（画像・動画・ファイル・複数）と一緒に送った文字（2026-11-01追加）。送信前のトレイに
  /// 添付を並べて文字を打って送ると、同じメッセージの添付の上に表示される。添付と一緒でない
  /// メッセージでは常にnull。[content]はファイル名のまま（検索・既存表示との互換の為）。
  final String? caption;

  /// contentType='sticker'専用のメタデータ。それ以外のcontentTypeでは常にnull。
  final MessageStickerData? stickerData;

  /// contentType='calendarEventCreated'（予定追加通知、2026-09-04追加）専用
  /// フィールド。[content]には予定タイトルをそのまま入れ、UI（`_MessageRow`）
  /// はこのIDで`showCalendarEventDetailDialog`を開く。
  final String? calendarEventId;

  /// contentType='scheduleCoordinationCreated'（日程調整開始通知、
  /// 2026-09-05追加）専用フィールド。[content]には日程調整のタイトルを
  /// そのまま入れ、UI（`_MessageRow`）はこのIDで
  /// `showScheduleCoordinationDetailDialog`を開く。
  final String? scheduleCoordinationId;

  /// contentType='pollCreated'（投票開始通知、2026-09-06追加）専用フィールド。
  /// [content]には投票の質問文をそのまま入れ、UI（`_MessageRow`）はこのIDで
  /// `showPollDetailDialog`を開く。
  final String? pollId;

  /// 添付の保存期限（2026-11-28）。サーバー（Cloud Functions）だけが付ける為、読み取り専用で、
  /// [toJson]には出さない。無料は送信から30日、極みは180日。添付の無いメッセージ、期限の前の
  /// メッセージ（まだ付いていない）、期限が切れた後のメッセージでは、null。
  final Timestamp? expiresAt;

  /// 添付のファイルが、保存期限で消された（2026-11-28）。真の時は、添付の画像・動画・ファイルを
  /// 読み込まず、「期限切れ」の表示にする。メッセージ本体（文字・返信・反応）は残る。
  /// サーバーだけが立てる為、読み取り専用で、[toJson]には出さない。
  final bool attachmentsExpired;

  /// contentType='noteCreated'（ノート作成通知、2026-09-06追加）専用
  /// フィールド。[content]にはノートのタイトルをそのまま入れ、UI
  /// （`_MessageRow`）はこのIDでノートの全画面エディタを開く。
  final String? noteId;

  factory Message.fromJson(String messageId, Map<String, dynamic> json) {
    return Message(
      messageId: messageId,
      conversationId: json['conversationId'] as String,
      conversationType: json['conversationType'] as String,
      senderId: json['senderId'] as String,
      // rhingId→rhingSeedへの改名（2026-09-23）以前に送信されたメッセージは
      // 依然として旧フィールド名`senderRhingId`のまま永続化されている
      // （メッセージ数が膨大なため全件移行はせず、恒久的にこのフォールバックで
      // 対応する方針）。
      senderRhingSeed:
          json['senderRhingSeed'] as String? ??
          json['senderRhingId'] as String?,
      botName: json['botName'] as String?,
      assistantOwnerId: json['assistantOwnerId'] as String?,
      content: json['content'] as String,
      contentType: json['contentType'] as String,
      sentAt: json['sentAt'] as Timestamp?,
      hiddenFor: (json['hiddenFor'] as List<dynamic>? ?? [])
          .map((e) => e as String)
          .toList(),
      silent: json['silent'] as bool? ?? false,
      mentionedUserIds: _stringList(json['mentionedUserIds']),
      mentionedRoleIds: _stringList(json['mentionedRoleIds']),
      mentionEveryone: json['mentionEveryone'] as bool? ?? false,
      mentionLabels: _stringList(json['mentionLabels']),
      customEmojis: {
        for (final e
            in (json['customEmojis'] as Map<dynamic, dynamic>? ?? const {})
                .entries)
          if (e.key is String && e.value is String)
            e.key as String: e.value as String,
      },
      readBy: (json['readBy'] as List<dynamic>? ?? [])
          .map((e) => MessageReadReceipt.fromJson(e as Map<String, dynamic>))
          .toList(),
      replyToMessageId: json['replyToMessageId'] as String?,
      replyToSenderId: json['replyToSenderId'] as String?,
      // 同上（senderRhingSeed参照）の理由で旧フィールド名にもフォールバックする。
      replyToSenderRhingSeed:
          json['replyToSenderRhingSeed'] as String? ??
          json['replyToSenderRhingId'] as String?,
      replyToSnippet: json['replyToSnippet'] as String?,
      replyTo2MessageId: json['replyTo2MessageId'] as String?,
      replyTo2SenderId: json['replyTo2SenderId'] as String?,
      replyTo2SenderRhingSeed: json['replyTo2SenderRhingSeed'] as String?,
      replyTo2Snippet: json['replyTo2Snippet'] as String?,
      editedAt: json['editedAt'] as Timestamp?,
      // 旧形式（reactions.$userIdが単一の絵文字文字列）のドキュメントも
      // 引き続き読めるよう、Listでなければ1要素のListに包む
      // （後方互換。書き込みは常にListで行うため、この分岐は既存データの
      // 読み込み時のみ通る）。
      reactions: (json['reactions'] as Map<String, dynamic>? ?? {}).map(
        (key, value) => MapEntry(
          key,
          value is List
              ? value.map((e) => e as String).toList()
              : [value as String],
        ),
      ),
      callStartedAt: json['callStartedAt'] as Timestamp?,
      callDurationSeconds: json['callDurationSeconds'] as int?,
      callIsVideo: json['callIsVideo'] as bool?,
      callResult: json['callResult'] as String?,
      accountDeletionResponse: json['accountDeletionResponse'] as String?,
      fileMetadata: json['fileMetadata'] == null
          ? null
          : MessageFileMetadata.fromJson(
              json['fileMetadata'] as Map<String, dynamic>,
            ),
      attachments: [
        for (final a in (json['attachments'] as List<dynamic>? ?? const []))
          MessageFileMetadata.fromJson(Map<String, dynamic>.from(a as Map)),
      ],
      caption: json['caption'] as String?,
      stickerData: json['stickerData'] == null
          ? null
          : MessageStickerData.fromJson(
              json['stickerData'] as Map<String, dynamic>,
            ),
      calendarEventId: json['calendarEventId'] as String?,
      scheduleCoordinationId: json['scheduleCoordinationId'] as String?,
      pollId: json['pollId'] as String?,
      expiresAt: json['expiresAt'] as Timestamp?,
      attachmentsExpired: json['attachmentsExpired'] as bool? ?? false,
      noteId: json['noteId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'conversationId': conversationId,
      'conversationType': conversationType,
      'senderId': senderId,
      'senderRhingSeed': senderRhingSeed,
      // クライアントからは書かない（firestore.rulesが禁止）。Webhook由来のみ。
      if (botName != null) 'botName': botName,
      'content': content,
      'contentType': contentType,
      'sentAt': sentAt ?? FieldValue.serverTimestamp(),
      'hiddenFor': hiddenFor,
      'readBy': <Map<String, dynamic>>[],
      'isSpam': false,
      'silent': silent,
      'mentionedUserIds': mentionedUserIds,
      'mentionedRoleIds': mentionedRoleIds,
      'mentionEveryone': mentionEveryone,
      'mentionLabels': mentionLabels,
      if (customEmojis.isNotEmpty) 'customEmojis': customEmojis,
      'replyToMessageId': replyToMessageId,
      'replyToSenderId': replyToSenderId,
      'replyToSenderRhingSeed': replyToSenderRhingSeed,
      'replyToSnippet': replyToSnippet,
      // 2件目は二重返信の時だけ書く（通常の返信・古いメッセージにはキー自体を持たせない）。
      if (replyTo2MessageId != null) ...{
        'replyTo2MessageId': replyTo2MessageId,
        'replyTo2SenderId': replyTo2SenderId,
        'replyTo2SenderRhingSeed': replyTo2SenderRhingSeed,
        'replyTo2Snippet': replyTo2Snippet,
      },
      'editedAt': editedAt,
      'reactions': reactions,
      'callStartedAt': callStartedAt,
      'callDurationSeconds': callDurationSeconds,
      'callIsVideo': callIsVideo,
      'callResult': callResult,
      'accountDeletionResponse': accountDeletionResponse,
      'fileMetadata': fileMetadata?.toJson(),
      if (attachments.isNotEmpty)
        'attachments': [for (final a in attachments) a.toJson()],
      if (caption != null) 'caption': caption,
      'stickerData': stickerData?.toJson(),
      'calendarEventId': calendarEventId,
      'scheduleCoordinationId': scheduleCoordinationId,
      'pollId': pollId,
      'noteId': noteId,
    };
  }
}
