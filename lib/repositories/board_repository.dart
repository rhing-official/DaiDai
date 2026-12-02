import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/board.dart';
import '../models/message.dart';
import '../models/message_cursor.dart';

/// 談論（プロジェクトボード）のRepository（2026-12-02）。広場（`groups/{id}/boards`）と
/// 一対（`directMessages/{id}/boards`）の両方を、[isDm]と[parentId]で切り替えて扱う。
/// 返信は`cards/{cardId}/replies`に[Message]として入る（サブコレクション名を`messages`に
/// しないのは、`collectionGroup("messages")`の索引・期限切れ・通知の処理に巻き込まない為）。
abstract class BoardRepository {
  /// [userId]が見られる談論の一覧。`memberIds`の絞り込み付きで読む。
  Stream<List<Board>> watchBoards({
    required bool isDm,
    required String parentId,
    required String userId,
  });

  /// 談論を作る。[memberIds]は、談論なら広場の全員、内談論なら個別に指定した人、
  /// 一対なら2人。作った談論のidを返す。
  Future<String> createBoard({
    required bool isDm,
    required String parentId,
    required String name,
    required bool isPrivate,
    required List<String> memberIds,
    required List<String> initialColumnNames,
    required String createdBy,
  });

  Future<void> renameBoard({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String name,
  });

  /// カードと返信も含めて、談論ごと消す。
  Future<void> deleteBoard({
    required bool isDm,
    required String parentId,
    required String boardId,
  });

  /// 列の追加・改名・並べ替え・削除の結果を、列の配列ごと保存する。
  Future<void> setColumns({
    required bool isDm,
    required String parentId,
    required String boardId,
    required List<BoardColumn> columns,
  });

  /// 内談論の閲覧メンバーを入れ替える。
  Future<void> setBoardMembers({
    required bool isDm,
    required String parentId,
    required String boardId,
    required List<String> memberIds,
  });

  /// 看板の面での、箱（列）の位置を保存する。談論のメンバーなら誰でもできる（2026-12-02）。
  Future<void> setPositions({
    required bool isDm,
    required String parentId,
    required String boardId,
    required Map<String, BoardPoint> positions,
  });

  Stream<List<BoardCard>> watchCards({
    required bool isDm,
    required String parentId,
    required String boardId,
  });

  Future<String> createCard({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String title,
    required String columnId,
    required double order,
    required String createdBy,
  });

  Future<void> renameCard({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String cardId,
    required String title,
  });

  /// カードを別の列・別の位置へ動かす。
  Future<void> moveCard({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String cardId,
    required String columnId,
    required double order,
  });

  /// 返信ごと消す。
  Future<void> deleteCard({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String cardId,
  });

  Stream<List<Message>> watchReplies({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String cardId,
  });

  Future<List<Message>> loadOlderReplies({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String cardId,
    required MessageCursor before,
  });

  Future<void> sendReply({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String cardId,
    required String senderId,
    required String senderRhingSeed,
    required String content,
    Message? replyTo,
  });
}

class FirestoreBoardRepository implements BoardRepository {
  FirestoreBoardRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _boards(
    bool isDm,
    String parentId,
  ) => _firestore
      .collection(isDm ? 'directMessages' : 'groups')
      .doc(parentId)
      .collection('boards');

  DocumentReference<Map<String, dynamic>> _board(
    bool isDm,
    String parentId,
    String boardId,
  ) => _boards(isDm, parentId).doc(boardId);

  CollectionReference<Map<String, dynamic>> _cards(
    bool isDm,
    String parentId,
    String boardId,
  ) => _board(isDm, parentId, boardId).collection('cards');

  CollectionReference<Map<String, dynamic>> _replies(
    bool isDm,
    String parentId,
    String boardId,
    String cardId,
  ) => _cards(isDm, parentId, boardId).doc(cardId).collection('replies');

  @override
  Stream<List<Board>> watchBoards({
    required bool isDm,
    required String parentId,
    required String userId,
  }) {
    // ルールの`list`と同じ条件を、クエリにも付ける（付けないと全体が拒否される）。
    return _boards(
      isDm,
      parentId,
    ).where('memberIds', arrayContains: userId).snapshots().map((snapshot) {
      final boards = [
        for (final doc in snapshot.docs) Board.fromJson(doc.id, doc.data()),
      ];
      // 作成順（`createdAt`が未確定の書き込み直後は末尾）。
      boards.sort((a, b) {
        final x = a.createdAt?.millisecondsSinceEpoch ?? 1 << 62;
        final y = b.createdAt?.millisecondsSinceEpoch ?? 1 << 62;
        return x.compareTo(y);
      });
      return boards;
    });
  }

  @override
  Future<String> createBoard({
    required bool isDm,
    required String parentId,
    required String name,
    required bool isPrivate,
    required List<String> memberIds,
    required List<String> initialColumnNames,
    required String createdBy,
  }) async {
    final ref = _boards(isDm, parentId).doc();
    final board = Board(
      boardId: ref.id,
      parentId: parentId,
      name: name,
      isPrivate: isPrivate,
      memberIds: memberIds,
      columns: [
        for (var i = 0; i < initialColumnNames.length; i++)
          BoardColumn(id: 'c${i + 1}', name: initialColumnNames[i]),
      ],
      createdBy: createdBy,
    );
    await ref.set(board.toJson());
    return ref.id;
  }

  @override
  Future<void> renameBoard({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String name,
  }) => _board(isDm, parentId, boardId).update({'name': name});

  @override
  Future<void> deleteBoard({
    required bool isDm,
    required String parentId,
    required String boardId,
  }) async {
    final cards = await _cards(isDm, parentId, boardId).get();
    for (final card in cards.docs) {
      await _deleteCardDocs(card.reference);
    }
    await _board(isDm, parentId, boardId).delete();
  }

  Future<void> _deleteCardDocs(
    DocumentReference<Map<String, dynamic>> cardRef,
  ) async {
    final replies = await cardRef.collection('replies').get();
    var batch = _firestore.batch();
    var count = 0;
    for (final reply in replies.docs) {
      batch.delete(reply.reference);
      count += 1;
      if (count >= 400) {
        await batch.commit();
        batch = _firestore.batch();
        count = 0;
      }
    }
    batch.delete(cardRef);
    await batch.commit();
  }

  @override
  Future<void> setColumns({
    required bool isDm,
    required String parentId,
    required String boardId,
    required List<BoardColumn> columns,
  }) => _board(isDm, parentId, boardId).update({
    'columns': [for (final c in columns) c.toJson()],
  });

  @override
  Future<void> setBoardMembers({
    required bool isDm,
    required String parentId,
    required String boardId,
    required List<String> memberIds,
  }) => _board(isDm, parentId, boardId).update({'memberIds': memberIds});

  @override
  Future<void> setPositions({
    required bool isDm,
    required String parentId,
    required String boardId,
    required Map<String, BoardPoint> positions,
  }) => _board(isDm, parentId, boardId).update({
    'positions': {for (final e in positions.entries) e.key: e.value.toJson()},
  });

  @override
  Stream<List<BoardCard>> watchCards({
    required bool isDm,
    required String parentId,
    required String boardId,
  }) {
    return _cards(isDm, parentId, boardId).snapshots().map(
      (snapshot) => [
        for (final doc in snapshot.docs)
          BoardCard.fromJson(doc.id, boardId, doc.data()),
      ],
    );
  }

  @override
  Future<String> createCard({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String title,
    required String columnId,
    required double order,
    required String createdBy,
  }) async {
    final ref = _cards(isDm, parentId, boardId).doc();
    final card = BoardCard(
      cardId: ref.id,
      boardId: boardId,
      title: title,
      columnId: columnId,
      order: order,
      createdBy: createdBy,
    );
    await ref.set(card.toJson());
    return ref.id;
  }

  @override
  Future<void> renameCard({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String cardId,
    required String title,
  }) => _cards(isDm, parentId, boardId).doc(cardId).update({'title': title});

  @override
  Future<void> moveCard({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String cardId,
    required String columnId,
    required double order,
  }) => _cards(
    isDm,
    parentId,
    boardId,
  ).doc(cardId).update({'columnId': columnId, 'order': order});

  @override
  Future<void> deleteCard({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String cardId,
  }) => _deleteCardDocs(_cards(isDm, parentId, boardId).doc(cardId));

  @override
  Stream<List<Message>> watchReplies({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String cardId,
  }) {
    return _replies(isDm, parentId, boardId, cardId)
        .orderBy('sentAt', descending: true)
        .limit(kMessagePageSize)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              Message.fromJson(doc.id, doc.data()),
          ],
        );
  }

  @override
  Future<List<Message>> loadOlderReplies({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String cardId,
    required MessageCursor before,
  }) async {
    final snapshot = await _replies(isDm, parentId, boardId, cardId)
        .orderBy('sentAt', descending: true)
        .orderBy(FieldPath.documentId, descending: true)
        .startAfter([before.sentAt, before.messageId])
        .limit(kMessagePageSize)
        .get();
    return [
      for (final doc in snapshot.docs) Message.fromJson(doc.id, doc.data()),
    ];
  }

  @override
  Future<void> sendReply({
    required bool isDm,
    required String parentId,
    required String boardId,
    required String cardId,
    required String senderId,
    required String senderRhingSeed,
    required String content,
    Message? replyTo,
  }) async {
    final replies = _replies(isDm, parentId, boardId, cardId);
    final messageRef = replies.doc();
    final message = Message(
      messageId: messageRef.id,
      conversationId: cardId,
      conversationType: 'board',
      senderId: senderId,
      senderRhingSeed: senderRhingSeed,
      content: content,
      contentType: 'text',
      replyToMessageId: replyTo?.messageId,
      replyToSenderId: replyTo?.senderId,
      replyToSenderRhingSeed: replyTo?.senderRhingSeed,
      replyToSnippet: replyTo == null
          ? null
          : messageSnippetOf(replyTo.content),
    );
    final batch = _firestore.batch();
    batch.set(messageRef, message.toJson());
    batch.update(_cards(isDm, parentId, boardId).doc(cardId), {
      'replyCount': FieldValue.increment(1),
      'lastReplyAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }
}
