import 'package:cloud_firestore/cloud_firestore.dart';

/// 添付の送信ボタンを押した時刻を、サーバーの時計で確保する（2026-12-08）。添付は
/// アップロードの後でメッセージを作るので、そのままだと、途中で送ったテキストより下に並ぶ。
///
/// 呼んだ時点で書き込みを積むので、この後に送るメッセージより必ず先の時刻になる。端末の時計は
/// 使わない。自分だけが読み書きできる語らいごとの設定へ一時的に書き、読んだら消す。
/// 確保できない時は、呼んだ時の端末の時刻にする。
Future<Timestamp> reserveSentAt(
  FirebaseFirestore firestore, {
  required String userId,
  required String conversationId,
  required String messageId,
}) {
  final fallback = Timestamp.now();
  final ref = firestore
      .collection('users')
      .doc(userId)
      .collection('conversationPrefs')
      .doc(conversationId);
  Future<Timestamp> read() async {
    await ref.set({
      'sentAtProbes': {messageId: FieldValue.serverTimestamp()},
    }, SetOptions(merge: true));
    final snapshot = await ref.get(const GetOptions(source: Source.server));
    final probes = snapshot.data()?['sentAtProbes'] as Map<String, dynamic>?;
    await ref.set({
      'sentAtProbes': {messageId: FieldValue.delete()},
    }, SetOptions(merge: true));
    return probes?[messageId] as Timestamp? ?? fallback;
  }

  return read()
      .timeout(const Duration(seconds: 30))
      .onError((_, _) => fallback);
}
