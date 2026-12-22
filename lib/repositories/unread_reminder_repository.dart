import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/unread_reminder_settings.dart';

/// 未読の再通知の設定（`unreadReminderSettings/{uid}`）を扱うリポジトリ（2026-12-22）。
abstract class UnreadReminderRepository {
  /// 自分の設定を購読する。まだ保存していなければ、[UnreadReminderSettings.off]。
  Stream<UnreadReminderSettings> watch(String userId);

  Future<void> save(String userId, UnreadReminderSettings settings);
}

class FirestoreUnreadReminderRepository implements UnreadReminderRepository {
  FirestoreUnreadReminderRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _doc(String userId) =>
      _firestore.collection('unreadReminderSettings').doc(userId);

  @override
  Stream<UnreadReminderSettings> watch(String userId) {
    return _doc(
      userId,
    ).snapshots().map((s) => UnreadReminderSettings.fromJson(s.data()));
  }

  @override
  Future<void> save(String userId, UnreadReminderSettings settings) {
    // 時間帯を消した時に、古い値が残らないよう、マージせずに丸ごと置き換える。
    return _doc(
      userId,
    ).set({...settings.toJson(), 'updatedAt': FieldValue.serverTimestamp()});
  }
}
