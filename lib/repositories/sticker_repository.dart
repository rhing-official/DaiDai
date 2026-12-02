import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/app_functions.dart';

import '../models/sticker.dart';
import '../models/sticker_role.dart';

/// ぺったんパッケージのカタログ・所有状況を扱うRepository
/// （技術仕様書7.4・7.5参照、2026-08-11追加）。フェーズ①では`stickerPacks`
/// コレクション・`users/{uid}/ownedStickerPacks`サブコレクションとも
/// Firestoreコンソールから手動投入する（daidai横丁実装後は、購入付与用Cloud
/// FunctionがownedStickerPacksへ書き込む想定。firestore.rulesでクライアント
/// からの書き込みは禁止している）。
abstract class StickerRepository {
  /// 頒布されている全ぺったんパッケージのカタログ。
  Stream<List<StickerPack>> watchPacks();

  /// 指定したユーザーが所有しているぺったんパッケージ一覧。
  Stream<List<StickerPack>> watchOwnedPacks(String userId);

  /// [packId]のぺったんをアンインストール（所有解除）する。
  /// 購入付与（grantOwnership）の対称形として、サーバー側（Cloud Functions）が
  /// `ownedStickerPacks`ドキュメントの削除と`ownerCount`の減算を行う
  /// （2026-08-11追加、functions/src/index.tsの`uninstallStickerPack`）。
  Future<void> uninstallPack(String packId);

  /// [stickerId]が属する[StickerPack.packId]を、カタログ全体を検索して
  /// 引く（他人が送信済みのぺったんをタップした際、`MessageStickerData`
  /// が`stickerId`しか持たないため使う、2026-08-14追加）。見つからなければ
  /// null（ぺったん削除済み等）。
  ///
  /// 限定公開（`visibility == 'unlisted'`）のぺったんは一覧に出ない為、
  /// [userId]を渡すと、そのユーザーが所有している物も探す（2026-12-02）。
  Future<String?> findPackIdForSticker(String stickerId, {String? userId});

  /// [userId]が[packId]のぺったんを所有しているか。
  Future<bool> ownsPack(String userId, String packId);

  /// メッセージ内容に応じたぺったん提案（`lib/utils/sticker_suggestion.dart`
  /// 参照、2026-09-05追加）で使う役割定義の一覧。`stickerRoles`コレクション
  /// はFirestoreコンソール又は一度きりのシードスクリプトから投入する
  /// 想定で、クライアントからの書き込みは行わない。
  Stream<List<StickerRole>> watchRoles();
}

class FirestoreStickerRepository implements StickerRepository {
  FirestoreStickerRepository({
    FirebaseFirestore? firestore,
    AppFunctions? functions,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       // Cloud Functions（functions/src/index.ts）はasia-northeast1に
       // デプロイしている為、呼び出し側もリージョンを明示する。
       _functions =
           functions ?? AppFunctions.instanceFor(region: 'asia-northeast1');

  final FirebaseFirestore _firestore;
  final AppFunctions _functions;

  CollectionReference<Map<String, dynamic>> get _stickerPacks =>
      _firestore.collection('stickerPacks');

  Query<Map<String, dynamic>> get _publicPacks =>
      _stickerPacks.where('visibility', isEqualTo: 'public');

  /// 所有しているぺったんを、idごとの単発取得で引く。限定公開は一覧クエリに
  /// 出ない為、`get`（全員許可）で個別に読む。削除済み等で無い物は飛ばす。
  Future<List<StickerPack>> _packsByIds(Iterable<String> ids) async {
    final docs = await Future.wait(
      ids.map((id) => _stickerPacks.doc(id).get()),
    );
    return [
      for (final doc in docs)
        if (doc.exists) StickerPack.fromJson(doc.id, doc.data()!),
    ];
  }

  List<StickerPack> _packsFromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return snapshot.docs
        .map((doc) => StickerPack.fromJson(doc.id, doc.data()))
        .toList();
  }

  @override
  Stream<List<StickerPack>> watchPacks() {
    // 限定公開は一覧に出さない（firestore.rulesのlistも公開か自作の物だけ許可）。
    return _publicPacks.snapshots().map(_packsFromSnapshot);
  }

  @override
  Stream<List<StickerPack>> watchOwnedPacks(String userId) {
    final ownedIds = _firestore
        .collection('users')
        .doc(userId)
        .collection('ownedStickerPacks')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());

    return ownedIds.asyncMap((ids) async {
      if (ids.isEmpty) return <StickerPack>[];
      return _packsByIds(ids);
    });
  }

  @override
  Future<void> uninstallPack(String packId) async {
    await _functions.httpsCallable('uninstallStickerPack').call({
      'packId': packId,
    });
  }

  @override
  Future<String?> findPackIdForSticker(
    String stickerId, {
    String? userId,
  }) async {
    bool has(StickerPack pack) =>
        pack.stickers.any((sticker) => sticker.stickerId == stickerId);
    final catalog = await _publicPacks.get();
    for (final pack in _packsFromSnapshot(catalog)) {
      if (has(pack)) return pack.packId;
    }
    if (userId == null) return null;
    final owned = await _firestore
        .collection('users')
        .doc(userId)
        .collection('ownedStickerPacks')
        .get();
    for (final pack in await _packsByIds(owned.docs.map((d) => d.id))) {
      if (has(pack)) return pack.packId;
    }
    return null;
  }

  @override
  Future<bool> ownsPack(String userId, String packId) async {
    final doc = await _firestore
        .collection('users')
        .doc(userId)
        .collection('ownedStickerPacks')
        .doc(packId)
        .get();
    return doc.exists;
  }

  @override
  Stream<List<StickerRole>> watchRoles() {
    return _firestore
        .collection('stickerRoles')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => StickerRole.fromJson(doc.id, doc.data()))
              .toList(),
        );
  }
}
