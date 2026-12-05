import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'custom_appearance_provider.dart';
import 'kiwami_providers.dart';
import 'repository_providers.dart';

const _enabledKey = 'backgroundScheduleEnabled';
const _entriesKey = 'backgroundScheduleEntries';

/// 時間割の項目の上限。
const kMaxBackgroundScheduleEntries = 6;

/// 時間割の1項目。[minutes]は、0時からの分（0〜1439）。次の項目の開始時刻まで、[color]が続く。
@immutable
class BackgroundScheduleEntry {
  const BackgroundScheduleEntry(this.minutes, this.color);

  final int minutes;
  final Color color;

  @override
  bool operator ==(Object other) =>
      other is BackgroundScheduleEntry &&
      other.minutes == minutes &&
      other.color == color;

  @override
  int get hashCode => Object.hash(minutes, color);
}

/// 背景色の時間割（2026-12-05）。端末ごとに保存し、既定はオフ。
@immutable
class BackgroundSchedule {
  const BackgroundSchedule({this.enabled = false, this.entries = const []});

  final bool enabled;
  final List<BackgroundScheduleEntry> entries;

  BackgroundSchedule copyWith({
    bool? enabled,
    List<BackgroundScheduleEntry>? entries,
  }) => BackgroundSchedule(
    enabled: enabled ?? this.enabled,
    entries: entries ?? this.entries,
  );
}

/// [minutes]（0時からの分）に使う色。項目が無ければ`null`。各項目は次の項目の開始時刻まで続き、
/// 最初の項目より前の時刻は、最後の項目の色（前日から続く）になる。
Color? colorForTime(List<BackgroundScheduleEntry> entries, int minutes) {
  if (entries.isEmpty) return null;
  final sorted = [...entries]..sort((a, b) => a.minutes.compareTo(b.minutes));
  var current = sorted.last.color;
  for (final e in sorted) {
    if (e.minutes <= minutes) current = e.color;
  }
  return current;
}

/// [minutes]の次に色が変わる時刻までの分数（項目が1件以下なら`null`）。
int? minutesUntilNextChange(
  List<BackgroundScheduleEntry> entries,
  int minutes,
) {
  final starts = {for (final e in entries) e.minutes}.toList()..sort();
  if (starts.length < 2) return null;
  for (final s in starts) {
    if (s > minutes) return s - minutes;
  }
  return starts.first + 1440 - minutes;
}

final initialBackgroundScheduleProvider = Provider<BackgroundSchedule>(
  (ref) => const BackgroundSchedule(),
);

Future<BackgroundSchedule> loadInitialBackgroundSchedule() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getStringList(_entriesKey) ?? const [];
  final entries = <BackgroundScheduleEntry>[];
  for (final s in raw) {
    final p = s.split(',');
    final m = p.length == 2 ? int.tryParse(p[0]) : null;
    final c = p.length == 2 ? int.tryParse(p[1]) : null;
    if (m == null || c == null || m < 0 || m > 1439) continue;
    entries.add(BackgroundScheduleEntry(m, Color(c)));
  }
  return BackgroundSchedule(
    enabled: prefs.getBool(_enabledKey) ?? false,
    entries: entries,
  );
}

class BackgroundScheduleNotifier extends Notifier<BackgroundSchedule> {
  @override
  BackgroundSchedule build() => ref.watch(initialBackgroundScheduleProvider);

  Future<void> _save(BackgroundSchedule next) async {
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, next.enabled);
    await prefs.setStringList(_entriesKey, [
      for (final e in next.entries) '${e.minutes},${e.color.toARGB32()}',
    ]);
  }

  Future<void> setEnabled(bool enabled) =>
      _save(state.copyWith(enabled: enabled));

  /// 項目を足す。上限に達していれば何もせず`false`。同じ開始時刻の項目は置き換える。
  Future<bool> addEntry(BackgroundScheduleEntry entry) async {
    final others = state.entries.where((e) => e.minutes != entry.minutes);
    if (others.length >= kMaxBackgroundScheduleEntries) return false;
    await _save(
      state.copyWith(
        entries: [...others, entry]
          ..sort((a, b) => a.minutes.compareTo(b.minutes)),
      ),
    );
    return true;
  }

  Future<void> removeEntry(BackgroundScheduleEntry entry) => _save(
    state.copyWith(entries: state.entries.where((e) => e != entry).toList()),
  );
}

final backgroundScheduleProvider =
    NotifierProvider<BackgroundScheduleNotifier, BackgroundSchedule>(
      BackgroundScheduleNotifier.new,
    );

/// 今の時刻（分単位）。テストで差し替える。
final scheduleClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// 画面が実際に使う、カスタムの外観。時間割がオンで項目が有る間は、今の時刻の色で上書きし、
/// そうでなければ手で決めた[customAppearanceProvider]をそのまま返す。色が変わる時刻に、自動で更新する。
final effectiveCustomAppearanceProvider = Provider<CustomAppearance>((ref) {
  // プリセット以外の色を自作するのは、極みの機能（2026-12-05）。極みでない間は、固定のプリセット以外の色を
  // 使わず、表示だけ標準へ戻す。保存値は変えないので、極みへ戻れば、元の色が復活する。
  final uid = ref.watch(authStateProvider).value?.uid;
  final kiwami = uid != null && ref.watch(isKiwamiProvider(uid));
  var base = ref.watch(customAppearanceProvider);
  if (!kiwami && base.enabled && !isFixedBackgroundPreset(base.color)) {
    base = base.copyWith(enabled: false);
  }
  final schedule = ref.watch(backgroundScheduleProvider);
  if (!schedule.enabled || schedule.entries.isEmpty) return base;
  final now = ref.watch(scheduleClockProvider)();
  final minutes = now.hour * 60 + now.minute;
  final color = colorForTime(schedule.entries, minutes)!;
  if (!kiwami && !isFixedBackgroundPreset(color)) return base;
  final wait = minutesUntilNextChange(schedule.entries, minutes);
  if (wait != null) {
    // 次に色が変わる時刻（秒を切り上げて、その分の頭）に、更新する。
    final timer = Timer(
      Duration(minutes: wait, seconds: -now.second, milliseconds: 50),
      ref.invalidateSelf,
    );
    ref.onDispose(timer.cancel);
  }
  return CustomAppearance(enabled: true, color: color.withAlpha(0xFF));
});
