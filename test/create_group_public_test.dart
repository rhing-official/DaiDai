import 'package:daidai/features/chat/create_group_dialog.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/app_user.dart';
import 'package:daidai/models/friend.dart';
import 'package:daidai/models/group.dart';
import 'package:daidai/models/group_purpose.dart';
import 'package:daidai/models/group_profile_card.dart';
import 'package:daidai/models/public_plaza.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/repositories/friend_repository.dart';
import 'package:daidai/repositories/group_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGroups implements GroupRepository {
  final calls = <String>[];
  String? description;
  PublicPlazaLanguage? language;
  GroupPurpose? purpose;

  @override
  Future<Group> createGroup({
    required String name,
    required AppUser owner,
    required List<AppUser> members,
    required bool roomsEnabled,
    GroupPurpose purpose = GroupPurpose.none,
  }) async {
    calls.add('create');
    this.purpose = purpose;
    return Group(
      groupId: 'g1',
      name: name,
      ownerId: owner.userId,
      memberIds: [owner.userId],
      memberRoles: {owner.userId: 'owner'},
    );
  }

  @override
  Future<void> updateProfileCard({
    required String groupId,
    required GroupProfileCard card,
  }) async {
    calls.add('card');
    description = card.description;
  }

  @override
  Future<void> setGroupPublic({
    required String groupId,
    required bool isPublic,
    PublicPlazaLanguage? language,
  }) async {
    calls.add('public');
    this.language = language;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFriends implements FriendRepository {
  @override
  Stream<List<Friend>> watchFriends(String userId) => Stream.value(const []);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_FakeGroups> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final groups = _FakeGroups();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
        initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
        groupRepositoryProvider.overrideWithValue(groups),
        friendRepositoryProvider.overrideWithValue(_FakeFriends()),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CreateGroupDialogContent(
              currentUser: const AppUser(userId: 'u1', rhingSeed: 'seed'),
              onClose: () {},
              onCompleted: () {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return groups;
}

void main() {
  testWidgets('公開にするには説明文が要り、入れると作成後に公開の処理が走る', (tester) async {
    final groups = await _open(tester);
    await tester.enterText(find.byType(TextField).first, '私の広場');
    // 公開のスイッチ（寄合の複数作成の次）。
    await tester.tap(find.text('広場として公開する'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('次へ'));
    await tester.pumpAndSettle();
    expect(find.text('公開するには、説明文を入れてください'), findsOneWidget);
    expect(groups.calls, isEmpty);

    await tester.enterText(find.byType(TextField).at(1), 'ねこの話をする場所');
    await tester.tap(find.text('次へ'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('作成'));
    await tester.tap(find.text('作成'));
    await tester.pumpAndSettle();
    expect(groups.calls.take(3), ['create', 'card', 'public']);
    expect(groups.description, 'ねこの話をする場所');
    expect(groups.language, PublicPlazaLanguage.ja);
  });

  testWidgets('公開にしなければ、公開の処理は走らない', (tester) async {
    final groups = await _open(tester);
    await tester.enterText(find.byType(TextField).first, '私の広場');
    await tester.tap(find.text('次へ'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('作成'));
    await tester.tap(find.text('作成'));
    await tester.pumpAndSettle();
    expect(groups.calls, ['create']);
  });

  testWidgets('用途を選ぶと、作成に渡る。選ばなければ指定しない', (tester) async {
    final groups = await _open(tester);
    await tester.enterText(find.byType(TextField).first, '私の広場');
    await tester.tap(find.text('指定しない'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('学校').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('次へ'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('作成'));
    await tester.tap(find.text('作成'));
    await tester.pumpAndSettle();
    expect(groups.purpose, GroupPurpose.school);
  });

  testWidgets('用途を選ばなければ、指定しないで作る', (tester) async {
    final groups = await _open(tester);
    await tester.enterText(find.byType(TextField).first, '私の広場');
    await tester.tap(find.text('次へ'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('作成'));
    await tester.tap(find.text('作成'));
    await tester.pumpAndSettle();
    expect(groups.purpose, GroupPurpose.none);
  });
}
