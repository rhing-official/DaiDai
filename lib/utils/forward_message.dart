import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../models/message.dart';
import '../providers/repository_providers.dart';
import 'attachment_upload.dart';

/// 転送先の種類。
enum ForwardTargetKind { dm, group }

/// 転送先。一対か広場の、寄合・お触れ・談論のカードのどれか1つ（2026-11-05、お触れと
/// カードは2026-12-07）。
class ForwardTarget {
  const ForwardTarget({
    required this.kind,
    required this.conversationId,
    this.roomId = '',
    this.noticeId,
    this.boardId,
    this.cardId,
  });

  final ForwardTargetKind kind;

  /// 一対なら`dmId`、広場なら`groupId`。
  final String conversationId;

  /// 寄合に送る時の寄合id。お触れ・カードの時は空。
  final String roomId;
  final String? noticeId;
  final String? boardId;
  final String? cardId;

  bool get isDm => kind == ForwardTargetKind.dm;

  /// 同じ宛先かを比べる為の文字列。
  String get key =>
      '${kind.name}/$conversationId/$roomId/${noticeId ?? ''}/'
      '${boardId ?? ''}/${cardId ?? ''}';

  Map<String, String> toJson() => {
    'kind': kind.name,
    'conversationId': conversationId,
    'roomId': roomId,
    'noticeId': ?noticeId,
    'boardId': ?boardId,
    'cardId': ?cardId,
  };

  static ForwardTarget? fromJson(Object? json) {
    if (json is! Map) return null;
    final conversationId = json['conversationId'];
    if (conversationId is! String) return null;
    return ForwardTarget(
      kind: json['kind'] == 'dm'
          ? ForwardTargetKind.dm
          : ForwardTargetKind.group,
      conversationId: conversationId,
      roomId: json['roomId'] as String? ?? '',
      noticeId: json['noticeId'] as String?,
      boardId: json['boardId'] as String?,
      cardId: json['cardId'] as String?,
    );
  }
}

/// 転送先ポップアップに出す、転送する内容のプレビュー（2026-11-06）。
class ForwardPreview {
  const ForwardPreview({
    this.text,
    this.media = const [],
    this.files = const [],
    this.stickerUrl,
  });

  /// 本文（またはキャプション）。
  final String? text;

  /// 画像・動画（サムネイルで見せる）。動画は[ForwardPreviewMedia.isVideo]。
  final List<ForwardPreviewMedia> media;

  /// 画像・動画以外のファイル名。
  final List<String> files;
  final String? stickerUrl;

  bool get isEmpty =>
      (text == null || text!.isEmpty) &&
      media.isEmpty &&
      files.isEmpty &&
      stickerUrl == null;
}

class ForwardPreviewMedia {
  const ForwardPreviewMedia({
    required this.url,
    required this.name,
    this.isVideo = false,
  });

  /// 表示に使うURL（動画はサムネイルがあればそのURL、無ければ動画のURL）。
  final String url;
  final String name;
  final bool isVideo;
}

/// [message]から、転送先ポップアップのプレビューを作る。
ForwardPreview forwardPreviewOf(Message message) {
  final files = <String>[];
  final media = <ForwardPreviewMedia>[];
  void add(MessageFileMetadata meta, String contentType) {
    if (contentType == 'image') {
      media.add(ForwardPreviewMedia(url: meta.url, name: meta.fileName));
    } else if (contentType == 'video') {
      media.add(
        ForwardPreviewMedia(
          url: meta.thumbnailUrl ?? meta.url,
          name: meta.fileName,
          isVideo: true,
        ),
      );
    } else {
      files.add(meta.fileName);
    }
  }

  switch (message.contentType) {
    case 'text':
      return ForwardPreview(text: message.content);
    case 'sticker':
      return ForwardPreview(stickerUrl: message.stickerData?.stickerUrl);
    case 'multi':
      for (final a in message.attachments) {
        add(a, _contentTypeOfMime(a.mimeType));
      }
    default:
      final meta = message.fileMetadata;
      if (meta != null) add(meta, message.contentType);
  }
  return ForwardPreview(text: message.caption, media: media, files: files);
}

/// 転送出来るメッセージか。本文・添付・ぺったんだけが対象で、通話履歴・予定や投票などの
/// 通知カード・アカウント削除通知・bot/お便りは対象外。
bool canForwardMessage(Message message) {
  switch (message.contentType) {
    case 'text':
      return message.content.trim().isNotEmpty;
    case 'image':
    case 'video':
    case 'file':
      return message.fileMetadata != null && !message.attachmentsExpired;
    case 'multi':
      return message.attachments.isNotEmpty && !message.attachmentsExpired;
    case 'sticker':
      return message.stickerData != null;
    default:
      return false;
  }
}

/// 元のURLからバイト列を取得する。容量上限を超えるものは[AttachmentTooLargeException]相当として
/// [StateError]で知らせる。
Future<Uint8List> _fetchBytes(String url) async {
  final response = await http.get(Uri.parse(url));
  if (response.statusCode != 200) {
    throw StateError('HTTP ${response.statusCode}');
  }
  return response.bodyBytes;
}

String _contentTypeOfMime(String mimeType) {
  if (mimeType.startsWith('image/')) return 'image';
  if (mimeType.startsWith('video/')) return 'video';
  return 'file';
}

/// 宛先に本文を送る。
Future<void> sendForwardText({
  required ProviderContainer container,
  required ForwardTarget target,
  required String senderId,
  required String senderRhingSeed,
  required String content,
}) {
  if (target.cardId case final cardId?) {
    return container
        .read(boardRepositoryProvider)
        .sendReply(
          isDm: target.isDm,
          parentId: target.conversationId,
          boardId: target.boardId!,
          cardId: cardId,
          senderId: senderId,
          senderRhingSeed: senderRhingSeed,
          content: content,
        );
  }
  if (target.noticeId case final noticeId?) {
    return container
        .read(noticeRepositoryProvider)
        .sendPost(
          isDm: target.isDm,
          parentId: target.conversationId,
          noticeId: noticeId,
          senderId: senderId,
          senderRhingSeed: senderRhingSeed,
          content: content,
        );
  }
  if (target.isDm) {
    return container
        .read(directMessageRepositoryProvider)
        .sendTextMessage(
          dmId: target.conversationId,
          roomId: target.roomId,
          senderId: senderId,
          senderRhingSeed: senderRhingSeed,
          content: content,
        );
  }
  return container
      .read(groupRepositoryProvider)
      .sendRoomMessage(
        groupId: target.conversationId,
        roomId: target.roomId,
        senderId: senderId,
        senderRhingSeed: senderRhingSeed,
        content: content,
      );
}

Future<void> _sendForwardSticker({
  required ProviderContainer container,
  required ForwardTarget target,
  required String senderId,
  required String senderRhingSeed,
  required String stickerId,
  required String stickerName,
  required String stickerUrl,
}) {
  if (target.cardId case final cardId?) {
    return container
        .read(boardRepositoryProvider)
        .sendStickerReply(
          isDm: target.isDm,
          parentId: target.conversationId,
          boardId: target.boardId!,
          cardId: cardId,
          senderId: senderId,
          senderRhingSeed: senderRhingSeed,
          stickerId: stickerId,
          stickerName: stickerName,
          stickerUrl: stickerUrl,
        );
  }
  if (target.noticeId case final noticeId?) {
    return container
        .read(noticeRepositoryProvider)
        .sendStickerPost(
          isDm: target.isDm,
          parentId: target.conversationId,
          noticeId: noticeId,
          senderId: senderId,
          senderRhingSeed: senderRhingSeed,
          stickerId: stickerId,
          stickerName: stickerName,
          stickerUrl: stickerUrl,
        );
  }
  if (target.isDm) {
    return container
        .read(directMessageRepositoryProvider)
        .sendStickerMessage(
          dmId: target.conversationId,
          roomId: target.roomId,
          senderId: senderId,
          senderRhingSeed: senderRhingSeed,
          stickerId: stickerId,
          stickerName: stickerName,
          stickerUrl: stickerUrl,
        );
  }
  return container
      .read(groupRepositoryProvider)
      .sendStickerMessage(
        groupId: target.conversationId,
        roomId: target.roomId,
        senderId: senderId,
        senderRhingSeed: senderRhingSeed,
        stickerId: stickerId,
        stickerName: stickerName,
        stickerUrl: stickerUrl,
      );
}

Future<void> _sendForwardMulti({
  required ProviderContainer container,
  required ForwardTarget target,
  required String senderId,
  required String senderRhingSeed,
  required List<AttachmentUploadInput> items,
  String? caption,
}) {
  if (target.cardId case final cardId?) {
    return container
        .read(boardRepositoryProvider)
        .sendMultiAttachmentReply(
          isDm: target.isDm,
          parentId: target.conversationId,
          boardId: target.boardId!,
          cardId: cardId,
          senderId: senderId,
          senderRhingSeed: senderRhingSeed,
          items: items,
          caption: caption,
        );
  }
  if (target.noticeId case final noticeId?) {
    return container
        .read(noticeRepositoryProvider)
        .sendMultiAttachmentPost(
          isDm: target.isDm,
          parentId: target.conversationId,
          noticeId: noticeId,
          senderId: senderId,
          senderRhingSeed: senderRhingSeed,
          items: items,
          caption: caption,
        );
  }
  if (target.isDm) {
    return container
        .read(directMessageRepositoryProvider)
        .sendMultiAttachmentMessage(
          dmId: target.conversationId,
          roomId: target.roomId,
          senderId: senderId,
          senderRhingSeed: senderRhingSeed,
          items: items,
          caption: caption,
        );
  }
  return container
      .read(groupRepositoryProvider)
      .sendMultiAttachmentMessage(
        groupId: target.conversationId,
        roomId: target.roomId,
        senderId: senderId,
        senderRhingSeed: senderRhingSeed,
        items: items,
        caption: caption,
      );
}

/// [message]を、[target]へ新しいメッセージとして送る（送信者は[senderId]、返信・メンション・
/// リアクションは引き継が無い。「転送」の表示も付けない、2026-11-05）。添付は元のURLから
/// 取得して保存し直す。失敗したら例外を投げる。
Future<void> forwardMessage({
  required WidgetRef ref,
  required Message message,
  required ForwardTarget target,
  required String senderId,
  required String senderRhingSeed,
}) async {
  final container = ProviderScope.containerOf(ref.context);
  switch (message.contentType) {
    case 'text':
      await sendForwardText(
        container: container,
        target: target,
        senderId: senderId,
        senderRhingSeed: senderRhingSeed,
        content: message.content,
      );
    case 'sticker':
      final sticker = message.stickerData!;
      await _sendForwardSticker(
        container: container,
        target: target,
        senderId: senderId,
        senderRhingSeed: senderRhingSeed,
        stickerId: sticker.stickerId,
        stickerName: message.content,
        stickerUrl: sticker.stickerUrl,
      );
    case 'multi':
      final items = <AttachmentUploadInput>[];
      for (final a in message.attachments) {
        items.add(
          AttachmentUploadInput(
            bytes: await _fetchBytes(a.url),
            fileName: a.fileName,
            contentType: _contentTypeOfMime(a.mimeType),
          ),
        );
      }
      await _sendForwardMulti(
        container: container,
        target: target,
        senderId: senderId,
        senderRhingSeed: senderRhingSeed,
        items: items,
        caption: message.caption,
      );
    default:
      final meta = message.fileMetadata!;
      await forwardFile(
        ref: ref,
        url: meta.url,
        fileName: meta.fileName,
        contentType: message.contentType,
        caption: message.caption,
        target: target,
        senderId: senderId,
        senderRhingSeed: senderRhingSeed,
      );
  }
}

/// 手元のバイト列（ノートの`.md`・`.png`など）を、添付として[target]へ送る（2026-11-06）。
Future<void> forwardBytes({
  required WidgetRef ref,
  required Uint8List bytes,
  required String fileName,
  required String contentType,
  required ForwardTarget target,
  required String senderId,
  required String senderRhingSeed,
  String? caption,
}) => forwardBytesVia(
  container: ProviderScope.containerOf(ref.context),
  bytes: bytes,
  fileName: fileName,
  contentType: contentType,
  target: target,
  senderId: senderId,
  senderRhingSeed: senderRhingSeed,
  caption: caption,
);

/// [forwardBytes]の、`ProviderContainer`を直接受け取る版。共有メニューからの受け取りなど、
/// 画面（`WidgetRef`）が送信の途中で破棄されうる場面で使う（破棄後の`ref.read`は例外になる）。
Future<void> forwardBytesVia({
  required ProviderContainer container,
  required Uint8List bytes,
  required String fileName,
  required String contentType,
  required ForwardTarget target,
  required String senderId,
  required String senderRhingSeed,
  String? caption,
}) {
  if (target.cardId case final cardId?) {
    return container
        .read(boardRepositoryProvider)
        .sendAttachmentReply(
          isDm: target.isDm,
          parentId: target.conversationId,
          boardId: target.boardId!,
          cardId: cardId,
          senderId: senderId,
          senderRhingSeed: senderRhingSeed,
          bytes: bytes,
          fileName: fileName,
          contentType: contentType,
          caption: caption,
        );
  }
  if (target.noticeId case final noticeId?) {
    return container
        .read(noticeRepositoryProvider)
        .sendAttachmentPost(
          isDm: target.isDm,
          parentId: target.conversationId,
          noticeId: noticeId,
          senderId: senderId,
          senderRhingSeed: senderRhingSeed,
          bytes: bytes,
          fileName: fileName,
          contentType: contentType,
          caption: caption,
        );
  }
  if (target.isDm) {
    return container
        .read(directMessageRepositoryProvider)
        .sendAttachmentMessage(
          dmId: target.conversationId,
          roomId: target.roomId,
          senderId: senderId,
          senderRhingSeed: senderRhingSeed,
          bytes: bytes,
          fileName: fileName,
          contentType: contentType,
          caption: caption,
        );
  }
  return container
      .read(groupRepositoryProvider)
      .sendAttachmentMessage(
        groupId: target.conversationId,
        roomId: target.roomId,
        senderId: senderId,
        senderRhingSeed: senderRhingSeed,
        bytes: bytes,
        fileName: fileName,
        contentType: contentType,
        caption: caption,
      );
}

/// 添付1件（URL）を[target]へ転送する。拡大表示の転送アイコンからも使う。
Future<void> forwardFile({
  required WidgetRef ref,
  required String url,
  required String fileName,
  required String contentType,
  required ForwardTarget target,
  required String senderId,
  required String senderRhingSeed,
  String? caption,
}) async {
  final container = ProviderScope.containerOf(ref.context);
  await forwardBytesVia(
    container: container,
    bytes: await _fetchBytes(url),
    fileName: fileName,
    contentType: contentType,
    target: target,
    senderId: senderId,
    senderRhingSeed: senderRhingSeed,
    caption: caption,
  );
}
