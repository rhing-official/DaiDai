import 'package:daidai/features/profile/profile_tab.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/app_user.dart';
import 'package:daidai/models/kiwami_subscription_status.dart';
import 'package:daidai/models/profile_card.dart';
import 'package:daidai/models/profile_material.dart';
import 'package:daidai/models/sound_preset.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/repositories/user_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Firestore/Storageを使わない、身だしなみタブのUIロジックだけを検証する為の
/// インメモリのフェイクリポジトリ。
class _FakeUserRepository implements UserRepository {
  @override
  Future<void> deleteAccountAsAdmin(
    String userId, {
    required bool immediate,
    String? note,
  }) async {}

  AppUser? saved;

  @override
  Future<AppUser?> getUser(String userId) async => saved;

  @override
  Future<List<AppUser>> getUsersByIds(List<String> userIds) async =>
      saved != null && userIds.contains(saved!.userId) ? [saved!] : [];

  @override
  Stream<AppUser?> watchUser(String userId) => Stream.value(saved);

  @override
  Future<void> createUser(AppUser user) async => saved = user;

  @override
  Future<AppUser?> findByRhingSeed(String rhingSeed) async => null;

  @override
  Future<bool> isRhingSeedAvailable(String rhingSeed) async => true;

  @override
  Future<void> updateUser(AppUser user) async => saved = user;

  @override
  Future<void> addToProfileList(
    String userId,
    String field,
    Map<String, dynamic> value,
  ) async {
    final base = saved ?? AppUser(userId: userId, rhingSeed: '');
    final json = base.toJson();
    final list = List<Map<String, dynamic>>.from(
      (json[field] as List).cast<Map<String, dynamic>>(),
    )..add(value);
    json[field] = list;
    saved = AppUser.fromJson(json);
  }

  @override
  Future<void> removeFromProfileList(
    String userId,
    String field,
    Map<String, dynamic> value,
  ) async {
    final base = saved ?? AppUser(userId: userId, rhingSeed: '');
    final json = base.toJson();
    final list = List<Map<String, dynamic>>.from(
      (json[field] as List).cast<Map<String, dynamic>>(),
    )..removeWhere((v) => mapEquals(v, value));
    json[field] = list;
    saved = AppUser.fromJson(json);
  }

  @override
  Future<void> setSeedSearchable(String userId, bool searchable) async {}

  @override
  Future<void> changeRhingSeed(String newSeed) async {}

  @override
  Future<DateTime?> getRhingSeedNextChangeAt(String userId) async => null;

  @override
  Future<void> setBirthday(
    String userId,
    Map<String, dynamic>? birthday,
  ) async {}

  @override
  Future<void> setProfileField(
    String userId,
    String field,
    String? value,
  ) async {
    final base = saved ?? AppUser(userId: userId, rhingSeed: '');
    final json = base.toJson();
    json[field] = value;
    saved = AppUser.fromJson(json);
  }

  @override
  Future<void> updateUserPreference(
    String userId,
    String field,
    Object? value,
  ) async {
    throw UnimplementedError();
  }

  @override
  Future<void> setConversationProfileCard({
    required String userId,
    required String conversationId,
    required String? profileCardId,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<ProfileMaterial> uploadIcon(String userId, Uint8List bytes) {
    throw UnimplementedError();
  }

  @override
  Future<ProfileMaterial> uploadBackgroundImage(
    String userId,
    Uint8List bytes,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<String> uploadCustomSound(
    String userId,
    SoundCategory category,
    Uint8List bytes,
    String fileName,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteProfileMaterial(ProfileMaterial material) async {}

  @override
  Future<void> syncInvitePreview(String userId) async {}

  @override
  Future<void> updateSnsLink(String userId, SnsLink link) {
    throw UnimplementedError();
  }

  @override
  Future<void> saveProfileCard(String userId, ProfileCard card) {
    throw UnimplementedError();
  }

  @override
  Future<void> reorderProfileCards(String userId, List<String> orderedIds) {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteProfileCard(String userId, String cardId) {
    throw UnimplementedError();
  }

  @override
  Future<void> requestAccountDeletion(String userId) async {}

  @override
  Future<void> restoreAccount(String userId) async {}

  @override
  Future<void> deleteAccountImmediately() async {}

  @override
  Future<void> refreshInviteLink(String userId) async {}

  @override
  Future<void> touchLastLogin(String userId) async {}

  @override
  Stream<List<AppUser>> watchAllUsersForAdmin() => Stream.value(const []);

  @override
  Future<void> setAccountSuspended(String userId, bool suspended) async {}

  @override
  Future<void> setKiwamiPlan(String userId, bool kiwami) async {}

  @override
  Future<KiwamiSubscriptionStatus> getKiwamiSubscriptionStatus(
    String userId,
  ) async => const KiwamiSubscriptionStatus(KiwamiSubscriptionState.none);

  @override
  Future<KiwamiSubscriptionStatus> getMyKiwamiSubscriptionStatus() async =>
      const KiwamiSubscriptionStatus(KiwamiSubscriptionState.none);

  @override
  Future<KiwamiSubscriptionStatus> cancelMyKiwamiSubscription() async =>
      const KiwamiSubscriptionStatus(KiwamiSubscriptionState.none);

  @override
  Future<Uri> createKiwamiPortalUrl() async => Uri.parse('https://example.com');

  @override
  Future<void> verifyPlayPurchase({
    required String productId,
    required String purchaseToken,
  }) async {}

  @override
  Future<BulkSuspendResult> setAccountsSuspended(
    List<String> userIds,
    bool suspended,
  ) async => const BulkSuspendResult(changed: [], skipped: []);

  @override
  Future<BulkSuspendResult> setKiwamiPlans(
    List<String> userIds,
    bool kiwami,
  ) async => const BulkSuspendResult(changed: [], skipped: []);

  @override
  Future<void> logAdminProfileView(
    String userId, {
    required String reason,
    String note = '',
  }) async {}

  @override
  Future<void> setGoogleCalendarSyncEnabled(
    String userId,
    bool enabled, {
    String? calendarId,
  }) async {}

  @override
  Future<void> setPushNotificationsEnabled(String userId, bool enabled) async {}
}

void main() {
  testWidgets('ニックネームを追加すると一覧に表示される', (tester) async {
    const user = AppUser(userId: 'u1', rhingSeed: 'taro');
    final fakeRepo = _FakeUserRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userRepositoryProvider.overrideWithValue(fakeRepo),
          initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ProfileTab(currentUser: user)),
        ),
      ),
    );

    await tester.tap(find.text('呼び名を追加'));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'たろ');
    await tester.tap(find.text('追加'));
    await tester.pumpAndSettle();

    expect(find.text('たろ'), findsWidgets);
    expect(fakeRepo.saved?.nicknames.map((n) => n.text), contains('たろ'));
  });

  testWidgets('ステメを追加すると一覧に表示される', (tester) async {
    const user = AppUser(userId: 'u1', rhingSeed: 'taro');
    final fakeRepo = _FakeUserRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userRepositoryProvider.overrideWithValue(fakeRepo),
          initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ProfileTab(currentUser: user)),
        ),
      ),
    );

    await tester.tap(find.text('一言を追加'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'げんき');
    await tester.tap(find.text('追加'));
    await tester.pumpAndSettle();

    expect(find.text('げんき'), findsWidgets);
  });
}
