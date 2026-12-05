import 'package:flutter/material.dart';

/// 時刻を選ぶポップアップの共通の入口（2026-12-05）。時刻だけを選ぶ画面は、標準の
/// `showTimePicker`を直接呼ばず、必ずこの関数を使う。アプリ全体の`dialogTheme.constraints`
/// （幅の固定）が効くと標準の時刻ピッカーが崩れる為、この範囲だけ既定に戻す。見た目は、
/// 日付→時刻の順に選ぶ`pickDateAndTime`（`lib/features/calendar/date_time_pick.dart`）と同じになる。
/// キャンセルなら`null`。
Future<TimeOfDay?> pickTimeOfDay(
  BuildContext context, {
  required TimeOfDay initialTime,
  String? helpText,
}) => showTimePicker(
  context: context,
  initialTime: initialTime,
  helpText: helpText,
  builder: resetDialogConstraints,
);

/// 標準のピッカーを包み、`dialogTheme`を既定に戻す。
Widget resetDialogConstraints(BuildContext context, Widget? child) {
  return Theme(
    data: Theme.of(context).copyWith(dialogTheme: const DialogThemeData()),
    child: child!,
  );
}
