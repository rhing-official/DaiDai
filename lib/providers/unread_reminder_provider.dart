import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/unread_reminder_settings.dart';
import 'repository_providers.dart';

/// 自分の、未読の再通知の設定（2026-12-22）。保存前は[UnreadReminderSettings.off]。
final unreadReminderSettingsProvider =
    StreamProvider.family<UnreadReminderSettings, String>((ref, userId) {
      return ref.watch(unreadReminderRepositoryProvider).watch(userId);
    });
