import 'package:daidai/features/settings/kiwami_manage_popup.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/models/kiwami_subscription_status.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/repositories/user_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 契約の管理のポップアップ（2026-12-11）: 解約はアプリ内で行い、継続中と支払い遅延の時だけ
// ボタンを出す。確定の確認を経て、1回だけサーバーへ伝える。

class _FakeUserRepository implements UserRepository {
  _FakeUserRepository(this.status);
  KiwamiSubscriptionStatus status;
  int cancelCalls = 0;

  @override
  Future<KiwamiSubscriptionStatus> getMyKiwamiSubscriptionStatus() async =>
      status;

  @override
  Future<KiwamiSubscriptionStatus> cancelMyKiwamiSubscription() async {
    cancelCalls++;
    status = KiwamiSubscriptionStatus(
      KiwamiSubscriptionState.cancelScheduled,
      periodEnd: status.periodEnd,
    );
    return status;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_FakeUserRepository> _pump(
  WidgetTester tester,
  KiwamiSubscriptionState state,
) async {
  final repo = _FakeUserRepository(
    KiwamiSubscriptionStatus(state, periodEnd: DateTime(2027, 1, 5)),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
        userRepositoryProvider.overrideWithValue(repo),
      ],
      child: const MaterialApp(home: Scaffold(body: KiwamiManagePopup())),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  for (final state in [
    KiwamiSubscriptionState.active,
    KiwamiSubscriptionState.pastDue,
  ]) {
    testWidgets('$state では解約ボタンが出る', (tester) async {
      await _pump(tester, state);
      expect(find.text('解約する'), findsOneWidget);
    });
  }

  for (final state in [
    KiwamiSubscriptionState.cancelScheduled,
    KiwamiSubscriptionState.ended,
    KiwamiSubscriptionState.none,
    KiwamiSubscriptionState.granted,
  ]) {
    testWidgets('$state では解約ボタンが出ない', (tester) async {
      await _pump(tester, state);
      expect(find.text('解約する'), findsNothing);
    });
  }

  testWidgets('管理者の付与は、その旨を表示し、管理画面のボタンも出さない', (tester) async {
    await _pump(tester, KiwamiSubscriptionState.granted);
    expect(find.textContaining('運営が付与'), findsOneWidget);
    expect(find.text('管理画面を開く'), findsNothing);
  });

  testWidgets('確認で取り消すと解約しない', (tester) async {
    final repo = await _pump(tester, KiwamiSubscriptionState.active);
    await tester.tap(find.text('解約する'));
    await tester.pumpAndSettle();
    expect(find.text('解約しますか？'), findsOneWidget);
    await tester.tap(find.text('キャンセル'));
    await tester.pumpAndSettle();
    expect(repo.cancelCalls, 0);
    expect(find.text('解約する'), findsOneWidget);
  });

  testWidgets('確認で確定すると1回だけ解約し、ボタンが消える', (tester) async {
    final repo = await _pump(tester, KiwamiSubscriptionState.active);
    await tester.tap(find.text('解約する'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('解約する').last);
    await tester.pumpAndSettle();
    expect(repo.cancelCalls, 1);
    expect(find.text('解約する'), findsNothing);
  });
}
