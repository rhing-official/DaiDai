import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../models/group_emoji.dart';
import '../services/app_functions.dart';

/// 絵文字の画像の上限（バイト）。`storage.rules`の`groupEmojis`と一致させる。
const kMaxEmojiBytes = 256 * 1024;

/// 画像が上限を超える、または読み取れない。
class EmojiImageException implements Exception {
  const EmojiImageException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// 広場のカスタム絵文字（2026-12-01）。作成・名前の変更はCloud Functions
/// （`createGroupEmoji`・`renameGroupEmoji`）が、権限・名前・枠を確かめて行う。
abstract class GroupEmojiRepository {
  Stream<List<GroupEmoji>> watchEmojis(String groupId);

  /// 画像を整えて上げ、絵文字を作る。失敗は[AppFunctionsException]（`code`が
  /// `resource-exhausted`＝枠がいっぱい、`already-exists`＝名前の重複、`permission-denied`など）か
  /// [EmojiImageException]。
  Future<void> createEmoji({
    required String groupId,
    required String name,
    required Uint8List imageBytes,
  });

  Future<void> renameEmoji({
    required String groupId,
    required String emojiId,
    required String name,
  });

  /// 絵文字を消す。画像も、消せれば消す。
  Future<void> deleteEmoji(GroupEmoji emoji);

  /// 保存先のパスから、表示用のURLを引く。
  Future<String> resolveUrl(String storagePath);
}

class FirestoreGroupEmojiRepository implements GroupEmojiRepository {
  FirestoreGroupEmojiRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    AppFunctions? functions,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance,
       _functions =
           functions ?? AppFunctions.instanceFor(region: 'asia-northeast1');

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final AppFunctions _functions;

  CollectionReference<Map<String, dynamic>> _collection(String groupId) =>
      _firestore.collection('groups').doc(groupId).collection('emojis');

  @override
  Stream<List<GroupEmoji>> watchEmojis(String groupId) {
    return _collection(groupId)
        .orderBy('createdAt')
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              GroupEmoji.fromJson(
                doc.data(),
                emojiId: doc.id,
                groupId: groupId,
              ),
          ],
        );
  }

  /// 画像をWebPの128px以内に縮める。縮められない環境（Windows・Linux）は、そのまま。
  Future<Uint8List> _prepare(Uint8List bytes) async {
    Uint8List result = bytes;
    var contentTypeIsWebp = false;
    if (kIsWeb || !(Platform.isWindows || Platform.isLinux)) {
      try {
        result = await FlutterImageCompress.compressWithList(
          bytes,
          minWidth: 128,
          minHeight: 128,
          quality: 85,
          format: CompressFormat.webp,
        );
        contentTypeIsWebp = true;
      } catch (_) {
        result = bytes;
      }
    }
    if (result.length > kMaxEmojiBytes) {
      throw const EmojiImageException('画像が大きすぎます（256KBまで）');
    }
    if (!contentTypeIsWebp && !_isPngOrJpeg(result)) {
      throw const EmojiImageException('PNG・WebP・JPEGの画像を選んで下さい');
    }
    return result;
  }

  static bool _isPngOrJpeg(Uint8List b) =>
      b.length > 4 &&
      ((b[0] == 0x89 && b[1] == 0x50) || (b[0] == 0xFF && b[1] == 0xD8));

  @override
  Future<void> createEmoji({
    required String groupId,
    required String name,
    required Uint8List imageBytes,
  }) async {
    final bytes = await _prepare(imageBytes);
    final isWebp =
        bytes.length > 12 &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP';
    final isPng = bytes.length > 4 && bytes[0] == 0x89;
    final ext = isWebp ? 'webp' : (isPng ? 'png' : 'jpg');
    final contentType = isWebp
        ? 'image/webp'
        : (isPng ? 'image/png' : 'image/jpeg');
    final fileId = _firestore.collection('_ids').doc().id;
    final path = 'groupEmojis/$groupId/$fileId.$ext';
    final ref = _storage.ref(path);
    await ref.putData(bytes, SettableMetadata(contentType: contentType));
    try {
      await _functions.httpsCallable('createGroupEmoji').call({
        'groupId': groupId,
        'name': name,
        'storagePath': path,
      });
    } catch (_) {
      // 作れなかった時は、上げた画像を消す（どの文書からも参照されない為）。
      try {
        await ref.delete();
      } catch (_) {}
      rethrow;
    }
  }

  @override
  Future<void> renameEmoji({
    required String groupId,
    required String emojiId,
    required String name,
  }) async {
    await _functions.httpsCallable('renameGroupEmoji').call({
      'groupId': groupId,
      'emojiId': emojiId,
      'name': name,
    });
  }

  @override
  Future<void> deleteEmoji(GroupEmoji emoji) async {
    await _collection(emoji.groupId).doc(emoji.emojiId).delete();
    try {
      await _storage.ref(emoji.storagePath).delete();
    } catch (_) {
      // 画像が消せなくても、絵文字としては消えている。
    }
  }

  final Map<String, Future<String>> _urlCache = {};

  @override
  Future<String> resolveUrl(String storagePath) {
    return _urlCache.putIfAbsent(storagePath, () async {
      try {
        return await _storage.ref(storagePath).getDownloadURL();
      } catch (_) {
        _urlCache.remove(storagePath);
        rethrow;
      }
    });
  }
}
