import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/providers/background_schedule_provider.dart';
import 'package:daidai/providers/custom_appearance_provider.dart';

const _day = Color(0xFFFFFFFF);
const _night = Color(0xFF23232B);

void main() {
  final entries = [
    const BackgroundScheduleEntry(18 * 60, _night),
    const BackgroundScheduleEntry(6 * 60, _day),
  ];

  test('時刻の帯ごとの色。日をまたぐ帯と境界', () {
    expect(colorForTime(entries, 6 * 60), _day);
    expect(colorForTime(entries, 17 * 60 + 59), _day);
    expect(colorForTime(entries, 18 * 60), _night);
    expect(colorForTime(entries, 3 * 60), _night);
    expect(colorForTime(const [], 100), isNull);
  });

  test('次に色が変わるまでの分数', () {
    expect(minutesUntilNextChange(entries, 5 * 60), 60);
    expect(minutesUntilNextChange(entries, 20 * 60), 10 * 60);
    expect(minutesUntilNextChange([entries.first], 0), isNull);
  });

  test('オフなら手で決めた外観を素通しし、オンなら時刻の色にする', () {
    ProviderContainer make(BackgroundSchedule s) => ProviderContainer(
      overrides: [
        initialBackgroundScheduleProvider.overrideWithValue(s),
        scheduleClockProvider.overrideWithValue(() => DateTime(2026, 1, 1, 20)),
      ],
    );
    final off = make(BackgroundSchedule(entries: entries));
    addTearDown(off.dispose);
    expect(off.read(effectiveCustomAppearanceProvider).enabled, isFalse);
    final on = make(BackgroundSchedule(enabled: true, entries: entries));
    addTearDown(on.dispose);
    final c = on.read(effectiveCustomAppearanceProvider);
    expect(c.enabled, isTrue);
    expect(c.color, _night);
  });
}
