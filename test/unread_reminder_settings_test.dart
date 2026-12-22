import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/features/settings/unread_reminder_section.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/unread_reminder_settings.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/repositories/unread_reminder_repository.dart';
import 'package:daidai/widgets/toggles/app_switch.dart';

class _FakeRepo implements UnreadReminderRepository {
  final controller = StreamController<UnreadReminderSettings>.broadcast();
  final saved = <UnreadReminderSettings>[];

  @override
  Stream<UnreadReminderSettings> watch(String userId) => controller.stream;

  @override
  Future<void> save(String userId, UnreadReminderSettings settings) async {
    saved.add(settings);
    controller.add(settings);
  }
}

void main() {
  group('UnreadReminderSettings', () {
    test('保存前は、再通知しない', () {
      final s = UnreadReminderSettings.fromJson(null);
      expect(s.enabled, isFalse);
      expect(s.hasQuietWindow, isFalse);
    });

    test('値を書き出して、読み戻せる', () {
      const s = UnreadReminderSettings(
        hours: 3,
        quietStartMin: 23 * 60 + 30,
        quietEndMin: 7 * 60 + 5,
        utcOffsetMinutes: 540,
      );
      expect(UnreadReminderSettings.fromJson(s.toJson()), s);
    });

    test('時間帯が無い時は、項目ごと書かない', () {
      final json = const UnreadReminderSettings(hours: 2).toJson();
      expect(json.containsKey('quietStartMin'), isFalse);
      expect(json.containsKey('quietEndMin'), isFalse);
    });

    test('始まりと終わりが同じなら、時間帯なしと同じ', () {
      const s = UnreadReminderSettings(
        hours: 1,
        quietStartMin: 60,
        quietEndMin: 60,
      );
      expect(s.hasQuietWindow, isFalse);
      expect(s.toJson().containsKey('quietStartMin'), isFalse);
    });

    test('範囲外・型違いの値は、安全な側に倒す', () {
      final s = UnreadReminderSettings.fromJson({
        'hours': 99,
        'quietStartMin': 1440,
        'quietEndMin': 'x',
        'utcOffsetMinutes': 5000,
      });
      expect(s.hours, 0);
      expect(s.quietStartMin, isNull);
      expect(s.quietEndMin, isNull);
      expect(s.utcOffsetMinutes, 0);
    });

    test('時間帯を消せる', () {
      const s = UnreadReminderSettings(
        hours: 1,
        quietStartMin: 60,
        quietEndMin: 120,
      );
      expect(s.copyWith(clearQuietWindow: true).hasQuietWindow, isFalse);
    });

    test('時刻の表示は、0埋めの時分', () {
      expect(formatMinuteOfDay(7 * 60 + 5), '07:05');
      expect(formatMinuteOfDay(23 * 60), '23:00');
    });
  });

  group('UnreadReminderSection', () {
    Future<_FakeRepo> pump(
      WidgetTester tester, {
      bool pushEnabled = true,
    }) async {
      final repo = _FakeRepo();
      addTearDown(repo.controller.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            unreadReminderRepositoryProvider.overrideWithValue(repo),
            initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
            initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: UnreadReminderSection(
                  userId: 'me',
                  pushEnabled: pushEnabled,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return repo;
    }

    testWidgets('再通知しない間は、時間帯の項目を出さない', (tester) async {
      await pump(tester);
      expect(find.text('再通知を拒む時間帯'), findsNothing);
    });

    testWidgets('時間を選ぶと、時差付きで保存し、時間帯の項目が出る', (tester) async {
      final repo = await pump(tester);
      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3時間後').last);
      await tester.pumpAndSettle();
      await tester.pump();
      expect(repo.saved.single.hours, 3);
      expect(
        repo.saved.single.utcOffsetMinutes,
        DateTime.now().timeZoneOffset.inMinutes,
      );
      expect(find.text('再通知を拒む時間帯'), findsOneWidget);
    });

    testWidgets('時間帯をオンにすると、既定の23:00から7:00で保存する', (tester) async {
      final repo = await pump(tester);
      repo.controller.add(const UnreadReminderSettings(hours: 2));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byType(AppSwitchListTile));
      await tester.pump();
      expect(repo.saved.last.quietStartMin, 23 * 60);
      expect(repo.saved.last.quietEndMin, 7 * 60);
      expect(find.text('始まり  23:00'), findsOneWidget);
      expect(find.text('終わり  07:00'), findsOneWidget);
    });

    testWidgets('プッシュ通知がオフの間は、理由を出す', (tester) async {
      await pump(tester, pushEnabled: false);
      expect(find.text('プッシュ通知がオフの間は、再通知も届きません。'), findsOneWidget);
    });
  });
}
