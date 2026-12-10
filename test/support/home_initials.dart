import 'package:daidai/models/calendar_week_start.dart';
import 'package:daidai/models/conversation_sort_order.dart';
import 'package:daidai/models/message_time_format.dart';
import 'package:daidai/models/send_key_mode.dart';
import 'package:daidai/providers/calendar_week_start_provider.dart';
import 'package:daidai/providers/conversation_sort_order_provider.dart';
import 'package:daidai/providers/draft_sync_enabled_provider.dart';
import 'package:daidai/providers/last_opened_room_provider.dart';
import 'package:daidai/providers/message_time_format_provider.dart';
import 'package:daidai/providers/send_key_mode_provider.dart';
import 'package:daidai/models/chat_layout_style.dart';
import 'package:daidai/models/talks_list_layout_style.dart';
import 'package:daidai/providers/chat_layout_style_provider.dart';
import 'package:daidai/providers/talks_list_layout_style_provider.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// 本物のホーム（`PracticeHome`の語らい一覧）を描く骨組みが読む、起動時の初期値
/// （2026-12-10）。`HomeSkeleton`・`ApplySkeleton`を木に含むテストで足す。
List<Override> homeInitialOverrides() => [
  initialLastOpenedRoomsProvider.overrideWithValue(const {}),
  initialSendKeyModeProvider.overrideWithValue(SendKeyMode.enterToSend),
  initialMessageTimeFormatProvider.overrideWithValue(MessageTimeFormat.h24),
  initialConversationSortOrderProvider.overrideWithValue(
    ConversationSortOrder.recent,
  ),
  initialChatLayoutStyleProvider.overrideWithValue(ChatLayoutStyle.sideBySide),
  initialTalksListLayoutStyleProvider.overrideWithValue(
    TalksListLayoutStyle.standard,
  ),
  initialTalksListLayoutStyleWideProvider.overrideWithValue(
    TalksListLayoutStyle.standard,
  ),
  initialDraftSyncEnabledProvider.overrideWithValue(true),
  initialCalendarWeekStartProvider.overrideWithValue(CalendarWeekStart.sunday),
];
