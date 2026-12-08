import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show ValueChanged;

import '../models/image_send_quality.dart';
import '../models/group_emoji.dart';
import '../models/message.dart';
import '../models/message_cursor.dart';
import '../models/notice.dart';
import '../models/standard_emoji.dart';
import '../utils/attachment_upload.dart';
import '../utils/reserve_sent_at.dart';

/// お触れのRepository（2026-12-02）。広場（`groups/{id}/notices`）と、一対
/// （`directMessages/{id}/notices`、2026-12-07）。`isDm`と`parentId`で指定する。投稿は
/// `posts/{postId}`に[Message]として入る（`messages`にしないのは、`collectionGroup("messages")`
/// の索引・期限切れ・通知の処理に巻き込まない為）。
abstract class NoticeRepository {
  /// [userId]が見られるお触れの一覧。`memberIds`の絞り込み付きで読む。
  Stream<List<Notice>> watchNotices({
    required bool isDm,
    required String parentId,
    required String userId,
  });

  /// お触れを作る。[memberIds]は、お触れなら広場の全員、内お触れなら個別に指定した人。
  Future<String> createNotice({
    required bool isDm,
    required String parentId,
    required String name,
    required bool isPrivate,
    required List<String> memberIds,
    required String createdBy,
  });

  Future<void> renameNotice({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String name,
  });

  Future<void> setNoticeMembers({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required List<String> memberIds,
  });

  Future<void> deleteNotice({
    required bool isDm,
    required String parentId,
    required String noticeId,
  });

  /// 新しい順の投稿を、最新から[limit]件、購読する。古い投稿を読む時は、[limit]を増やして
  /// 購読し直す（読み込んだ全ての投稿が、リアクションなどの変更を反映する）。
  Stream<List<Message>> watchPosts({
    required bool isDm,
    required String parentId,
    required String noticeId,
    int limit = kMessagePageSize,
  });

  /// 投稿へのリアクション（自分の分）を、完全な絵文字リストで上書きする。空なら解除。
  Future<void> setPostReaction({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String postId,
    required String userId,
    required List<String> emojis,
  });

  Future<void> sendPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String senderId,
    required String senderRhingSeed,
    required String content,
    Message? replyTo,
  });

  /// 画像・動画・ファイル1件の投稿（2026-12-02）。保存先は寄合の添付と同じ`groupFiles/{id}`・`dmFiles/{id}`で、
  /// 投稿のidを名前にする（広場のメンバー・一対の参加者なら読める。保存期間の自動削除の対象外）。
  Future<void> sendAttachmentPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String senderId,
    required String senderRhingSeed,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    ValueChanged<double>? onProgress,
    String? caption,
    ImageSendQuality quality = ImageSendQuality.standard,
  });

  /// 画像・動画・ファイルを、複数まとめて1件の投稿にする。
  Future<void> sendMultiAttachmentPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String senderId,
    required String senderRhingSeed,
    required List<AttachmentUploadInput> items,
    ValueChanged<double>? onProgress,
    String? caption,
  });

  /// 自分の投稿の本文を直す。
  Future<void> editPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String postId,
    required String newContent,
  });

  /// 投稿を取り消す（完全に削除する）。ピン留めと、添付の実体も消す。
  Future<void> unsendPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String postId,
  });

  /// ぺったんを投稿する（2026-12-02）。
  Future<void> sendStickerPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String senderId,
    required String senderRhingSeed,
    required String stickerId,
    required String stickerName,
    required String stickerUrl,
  });

  /// お触れにノートを作った時の通知（`noteCreated`）を投稿する。投稿できる人だけが成功する。
  Future<void> sendNoteCreatedPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String senderId,
    required String senderRhingSeed,
    required String noteId,
    required String noteTitle,
  });

  /// 投稿をピン留め・解除する（2026-12-02）。お触れの`pinnedMessageIds`に書く。
  Future<void> pinPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String postId,
  });

  Future<void> unpinPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String postId,
  });

  /// 投稿を1件取得する（ピン留めの一覧用）。無ければnull。
  Future<Message?> getPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String postId,
  });
}

class FirestoreNoticeRepository implements NoticeRepository {
  FirestoreNoticeRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  CollectionReference<Map<String, dynamic>> _notices(
    bool isDm,
    String parentId,
  ) => _firestore
      .collection(isDm ? 'directMessages' : 'groups')
      .doc(parentId)
      .collection('notices');

  CollectionReference<Map<String, dynamic>> _posts(
    bool isDm,
    String parentId,
    String noticeId,
  ) => _notices(isDm, parentId).doc(noticeId).collection('posts');

  /// 添付の保存先。寄合の添付と同じ場所で、参加者なら読める。
  String _filePrefix(bool isDm, String parentId) =>
      '${isDm ? 'dmFiles' : 'groupFiles'}/$parentId';

  @override
  Stream<List<Notice>> watchNotices({
    required bool isDm,
    required String parentId,
    required String userId,
  }) {
    // ルールの`list`と同じ条件を、クエリにも付ける（付けないと全体が拒否される）。
    return _notices(
      isDm,
      parentId,
    ).where('memberIds', arrayContains: userId).snapshots().map((snapshot) {
      final notices = [
        for (final doc in snapshot.docs) Notice.fromJson(doc.id, doc.data()),
      ];
      notices.sort((a, b) {
        final x = a.createdAt?.millisecondsSinceEpoch ?? 1 << 62;
        final y = b.createdAt?.millisecondsSinceEpoch ?? 1 << 62;
        return x.compareTo(y);
      });
      return notices;
    });
  }

  @override
  Future<String> createNotice({
    required bool isDm,
    required String parentId,
    required String name,
    required bool isPrivate,
    required List<String> memberIds,
    required String createdBy,
  }) async {
    final ref = _notices(isDm, parentId).doc();
    await ref.set(
      Notice(
        noticeId: ref.id,
        parentId: parentId,
        isDm: isDm,
        name: name,
        isPrivate: isPrivate,
        memberIds: memberIds,
        createdBy: createdBy,
      ).toJson(),
    );
    return ref.id;
  }

  @override
  Future<void> renameNotice({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String name,
  }) => _notices(isDm, parentId).doc(noticeId).update({'name': name});

  @override
  Future<void> setNoticeMembers({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required List<String> memberIds,
  }) => _notices(isDm, parentId).doc(noticeId).update({'memberIds': memberIds});

  @override
  Future<void> deleteNotice({
    required bool isDm,
    required String parentId,
    required String noticeId,
  }) async {
    final posts = await _posts(isDm, parentId, noticeId).get();
    var batch = _firestore.batch();
    var count = 0;
    for (final post in posts.docs) {
      batch.delete(post.reference);
      count += 1;
      if (count >= 400) {
        await batch.commit();
        batch = _firestore.batch();
        count = 0;
      }
    }
    batch.delete(_notices(isDm, parentId).doc(noticeId));
    await batch.commit();
  }

  @override
  Stream<List<Message>> watchPosts({
    required bool isDm,
    required String parentId,
    required String noticeId,
    int limit = kMessagePageSize,
  }) {
    return _posts(isDm, parentId, noticeId)
        .orderBy('sentAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              Message.fromJson(doc.id, doc.data()),
          ],
        );
  }

  @override
  Future<void> setPostReaction({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String postId,
    required String userId,
    required List<String> emojis,
  }) => _posts(isDm, parentId, noticeId).doc(postId).update({
    'reactions.$userId': emojis.isEmpty ? FieldValue.delete() : emojis,
  });

  @override
  Future<void> sendPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String senderId,
    required String senderRhingSeed,
    required String content,
    Message? replyTo,
  }) async {
    final ref = _posts(isDm, parentId, noticeId).doc();
    // 一対は標準の絵文字だけ。広場は、本文の`:名前:`がこの広場のカスタム絵文字なら、写し（名前→パス）を持たせる。後で絵文字を
    // 変えても消しても、この投稿は表示できる（寄合の`sendRoomMessage`と同じ）。
    var customEmojis = const <String, String>{};
    if (isDm && kEmojiTokenPattern.hasMatch(content)) {
      customEmojis = collectCustomEmojis(content, kStandardEmojiPaths);
    } else if (kEmojiTokenPattern.hasMatch(content)) {
      try {
        final snapshot = await _firestore
            .collection('groups')
            .doc(parentId)
            .collection('emojis')
            .get();
        customEmojis = collectCustomEmojis(content, {
          ...kStandardEmojiPaths,
          for (final doc in snapshot.docs)
            if (doc.data()['name'] is String &&
                doc.data()['storagePath'] is String)
              doc.data()['name'] as String: doc.data()['storagePath'] as String,
        });
      } catch (_) {
        customEmojis = collectCustomEmojis(content, kStandardEmojiPaths);
      }
    }
    final message = Message(
      messageId: ref.id,
      conversationId: noticeId,
      conversationType: 'notice',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: content,
      contentType: 'text',
      customEmojis: customEmojis,
      replyToMessageId: replyTo?.messageId,
      replyToSenderId: replyTo?.senderId,
      replyToSenderRhingSeed: replyTo?.senderRhingSeed,
      replyToSnippet: replyTo == null
          ? null
          : messageSnippetOf(replyTo.content),
    );
    await ref.set(message.toJson());
  }

  @override
  Future<void> sendAttachmentPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String senderId,
    required String senderRhingSeed,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    ValueChanged<double>? onProgress,
    String? caption,
    ImageSendQuality quality = ImageSendQuality.standard,
  }) async {
    final ref = _posts(isDm, parentId, noticeId).doc();
    final reservedSentAt = reserveSentAt(
      _firestore,
      userId: senderId,
      conversationId: parentId,
      messageId: ref.id,
    );
    final fileMetadata = await uploadMessageAttachment(
      storage: _storage,
      storagePathPrefix: _filePrefix(isDm, parentId),
      attachmentId: ref.id,
      bytes: bytes,
      onProgress: onProgress,
      fileName: fileName,
      contentType: contentType,
      quality: quality,
    );
    final message = Message(
      messageId: ref.id,
      sentAt: await reservedSentAt,
      conversationId: noticeId,
      conversationType: 'notice',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: fileName,
      contentType: contentType,
      fileMetadata: fileMetadata,
      caption: caption,
    );
    await ref.set(message.toJson());
  }

  @override
  Future<void> sendMultiAttachmentPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String senderId,
    required String senderRhingSeed,
    required List<AttachmentUploadInput> items,
    ValueChanged<double>? onProgress,
    String? caption,
  }) async {
    if (items.isEmpty || items.length > kMaxMultiAttachments) {
      throw ArgumentError.value(items.length, 'items');
    }
    final ref = _posts(isDm, parentId, noticeId).doc();
    final reservedSentAt = reserveSentAt(
      _firestore,
      userId: senderId,
      conversationId: parentId,
      messageId: ref.id,
    );
    final attachments = await uploadMultiMessageAttachments(
      storage: _storage,
      storagePathPrefix: _filePrefix(isDm, parentId),
      messageId: ref.id,
      items: items,
      onProgress: onProgress,
    );
    final message = Message(
      messageId: ref.id,
      sentAt: await reservedSentAt,
      conversationId: noticeId,
      conversationType: 'notice',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: multiAttachmentContent(attachments),
      contentType: 'multi',
      fileMetadata: attachments.first,
      attachments: attachments,
      caption: caption,
    );
    await ref.set(message.toJson());
  }

  @override
  Future<void> editPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String postId,
    required String newContent,
  }) => _posts(isDm, parentId, noticeId).doc(postId).update({
    'content': newContent,
    'editedAt': FieldValue.serverTimestamp(),
  });

  @override
  Future<void> unsendPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String postId,
  }) async {
    final postRef = _posts(isDm, parentId, noticeId).doc(postId);
    final doc = await postRef.get();
    final urls = attachmentUrlsOfMessageData(doc.data());
    final batch = _firestore.batch();
    batch.delete(postRef);
    // ピン留めされていた場合も、取り除く（存在しない投稿へのピン参照を残さない）。
    batch.update(_notices(isDm, parentId).doc(noticeId), {
      'pinnedMessageIds': FieldValue.arrayRemove([postId]),
    });
    await batch.commit();
    // 添付の実体を消す。失敗しても、投稿の取り消し自体は成功とする。
    for (final url in urls) {
      try {
        await _storage.refFromURL(url).delete();
      } catch (_) {}
    }
  }

  @override
  Future<void> sendStickerPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String senderId,
    required String senderRhingSeed,
    required String stickerId,
    required String stickerName,
    required String stickerUrl,
  }) async {
    final ref = _posts(isDm, parentId, noticeId).doc();
    final message = Message(
      messageId: ref.id,
      conversationId: noticeId,
      conversationType: 'notice',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: stickerName,
      contentType: 'sticker',
      stickerData: MessageStickerData(
        stickerId: stickerId,
        stickerUrl: stickerUrl,
      ),
    );
    await ref.set(message.toJson());
  }

  @override
  Future<void> sendNoteCreatedPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String senderId,
    required String senderRhingSeed,
    required String noteId,
    required String noteTitle,
  }) async {
    final ref = _posts(isDm, parentId, noticeId).doc();
    final message = Message(
      messageId: ref.id,
      conversationId: noticeId,
      conversationType: 'notice',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: noteTitle,
      contentType: 'noteCreated',
      noteId: noteId,
    );
    await ref.set(message.toJson());
  }

  @override
  Future<void> pinPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String postId,
  }) => _notices(isDm, parentId).doc(noticeId).update({
    'pinnedMessageIds': FieldValue.arrayUnion([postId]),
  });

  @override
  Future<void> unpinPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String postId,
  }) => _notices(isDm, parentId).doc(noticeId).update({
    'pinnedMessageIds': FieldValue.arrayRemove([postId]),
  });

  @override
  Future<Message?> getPost({
    required bool isDm,
    required String parentId,
    required String noticeId,
    required String postId,
  }) async {
    final doc = await _posts(isDm, parentId, noticeId).doc(postId).get();
    final data = doc.data();
    return data == null ? null : Message.fromJson(doc.id, data);
  }
}
