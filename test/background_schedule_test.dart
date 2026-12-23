import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/providers/background_schedule_provider.dart';
import 'package:daidai/providers/custom_appearance_provider.dart';
import 'package:daidai/providers/kiwami_providers.dart';
import 'package:daidai/providers/repository_providers.dart';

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

  test('オフなら手で決めた外観を素通しし、オンなら時刻の色にする', () async {
    ProviderContainer make(BackgroundSchedule s) => ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(_FakeUser())),
        isKiwamiProvider('u').overrideWithValue(true),
        initialBackgroundScheduleProvider.overrideWithValue(s),
        scheduleClockProvider.overrideWithValue(() => DateTime(2026, 1, 1, 20)),
      ],
    );
    Future<void> warm(ProviderContainer c) async {
      c.listen(authStateProvider, (_, _) {});
      await c.read(authStateProvider.future);
    }

    final off = make(BackgroundSchedule(entries: entries));
    addTearDown(off.dispose);
    await warm(off);
    expect(off.read(effectiveCustomAppearanceProvider).enabled, isFalse);
    final on = make(BackgroundSchedule(enabled: true, entries: entries));
    addTearDown(on.dispose);
    await warm(on);
    final c = on.read(effectiveCustomAppearanceProvider);
    expect(c.enabled, isTrue);
    expect(c.color, _night);
  });

  test('固定のプリセットの並び順（2026-12-23）', () {
    expect(
      [for (final c in kBackgroundFixedPresets) c.toARGB32() & 0xFFFFFF],
      [0xF2F2F5, 0x2B3A33, 0x2A2A2D, 0x121212, 0x000000],
    );
  });

  group('プリセット以外の背景色は、極みの機能（2026-12-05）', () {
    ProviderContainer make({
      required bool kiwami,
      required Color manual,
      BackgroundSchedule schedule = const BackgroundSchedule(),
    }) => ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(_FakeUser())),
        isKiwamiProvider('u').overrideWithValue(kiwami),
        initialCustomAppearanceProvider.overrideWithValue(
          CustomAppearance(enabled: true, color: manual),
        ),
        initialBackgroundScheduleProvider.overrideWithValue(schedule),
        scheduleClockProvider.overrideWithValue(() => DateTime(2026, 1, 1, 20)),
      ],
    );

    Future<CustomAppearance> read(ProviderContainer c) async {
      c.listen(authStateProvider, (_, _) {});
      await c.read(authStateProvider.future);
      return c.read(effectiveCustomAppearanceProvider);
    }

    test('極みでなければ、自作の色は標準へ戻る。保存値は残る', () async {
      final c = make(kiwami: false, manual: const Color(0xFF123456));
      addTearDown(c.dispose);
      expect((await read(c)).enabled, isFalse);
      expect(c.read(customAppearanceProvider).color, const Color(0xFF123456));
    });

    test('極みなら、自作の色が通る', () async {
      final c = make(kiwami: true, manual: const Color(0xFF123456));
      addTearDown(c.dispose);
      final r = await read(c);
      expect(r.enabled, isTrue);
      expect(r.color, const Color(0xFF123456));
    });

    test('極みでなくても、固定のプリセットは通る', () async {
      final c = make(kiwami: false, manual: kBackgroundFixedPresets[1]);
      addTearDown(c.dispose);
      final r = await read(c);
      expect(r.enabled, isTrue);
      expect(r.color, kBackgroundFixedPresets[1]);
    });

    test('極みでなければ、時間割の自作の色は使わない', () async {
      final c = make(
        kiwami: false,
        manual: kBackgroundFixedPresets[0],
        schedule: BackgroundSchedule(enabled: true, entries: entries),
      );
      addTearDown(c.dispose);
      final r = await read(c);
      expect(r.color, kBackgroundFixedPresets[0]);
    });
  });
}

class _FakeUser implements User {
  @override
  String get uid => 'u';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
