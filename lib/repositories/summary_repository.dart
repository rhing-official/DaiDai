import '../services/app_functions.dart';

/// 要約へ渡す1件分。[text]は本文か、添付に付けた文。
typedef SummaryInput = ({String sender, String sentAt, String text});

/// 要約できなかった理由。
enum SummaryFailure { tooLarge, rateLimited, timeout, other }

class SummaryException implements Exception {
  const SummaryException(this.failure);

  final SummaryFailure failure;
}

/// 語らいの選んだ範囲を要約する（2026-12-25追加、管理者だけの試用）。
/// キーはサーバー（Cloud Functions `summarizeMessages`）の中にだけある。
abstract class SummaryRepository {
  /// [messages]は古い順。[locale]は`ja`・`en`・`fr`。失敗は[SummaryException]。
  Future<String> summarize(
    List<SummaryInput> messages, {
    required String locale,
  });
}

class FirebaseSummaryRepository implements SummaryRepository {
  FirebaseSummaryRepository({AppFunctions? functions})
    : _functions =
          functions ?? AppFunctions.instanceFor(region: 'asia-northeast1');

  final AppFunctions _functions;

  @override
  Future<String> summarize(
    List<SummaryInput> messages, {
    required String locale,
  }) async {
    try {
      final result = await _functions.httpsCallable('summarizeMessages').call({
        'locale': locale,
        'messages': [
          for (final m in messages)
            {'sender': m.sender, 'sentAt': m.sentAt, 'text': m.text},
        ],
      });
      return (result.data as Map)['summary'] as String;
    } on AppFunctionsException catch (e) {
      throw SummaryException(switch (e.code) {
        'out-of-range' => SummaryFailure.tooLarge,
        'resource-exhausted' => SummaryFailure.rateLimited,
        'deadline-exceeded' => SummaryFailure.timeout,
        _ => SummaryFailure.other,
      });
    }
  }
}
