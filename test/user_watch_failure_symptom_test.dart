import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/features/chat/talks_tab.dart' show watchDmListLabel;
import 'package:daidai/models/app_user.dart';
import 'package:daidai/models/direct_message.dart';
import 'package:daidai/models/profile_material.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/providers/talk_name_cache_provider.dart';
import 'package:daidai/providers/contact_alias_providers.dart';
import 'package:daidai/providers/user_providers.dart';
import 'package:daidai/repositories/user_repository.dart';
import 'package:daidai/utils/contact_alias.dart';
import 'package:daidai/utils/retrying_stream.dart';

/// 相手の`users`文書の購読（`watchUser`）だけを差し替える偽物。
class _FakeUsers implements UserRepository {
  _FakeUsers(this._watch);
  final Stream<AppUser?> Function(String userId) _watch;

  @override
  Stream<AppUser?> watchUser(String userId) => _watch(userId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _peer = AppUser(
  userId: 'peer',
  rhingSeed: 'peerseed',
  icons: [
    ProfileMaterial(
      id: 'i1',
      url: 'https://example.com/a.webp',
      storagePath: 'p',
    ),
  ],
  activeIconId: 'i1',
  nicknames: [Nickname(id: 'n1', text: 'ゆうき')],
  activeNicknameId: 'n1',
);

const _dm = DirectMessage(
  dmId: 'dm1',
  participants: ['me', 'peer'],
  participantRhingSeeds: {'me': 'meseed', 'peer': 'peerseed'},
);

/// メッセージ画面の`_SenderName`・`_SenderAvatar`が、`watchedUserProvider(...).value`
/// だけから名前とアイコンを決める式（`chat_screen.dart`）と同じ計算。
class _Probe extends ConsumerWidget {
  const _Probe();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final watched = ref.watch(watchedUserProvider('peer')).value;
    final messageName = resolveDisplayName(
      alias: null,
      nickname: watched?.effectiveNicknameFor('dm1')?.text,
      rhingSeed: 'peerseed',
    );
    final iconUrl = watched?.effectiveIconFor('dm1')?.url;
    final listName = watchDmListLabel(ref, _dm, 'me');
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text('msg=$messageName|icon=${iconUrl ?? '-'}|list=$listName'),
    );
  }
}

Future<void> _pump(
  WidgetTester tester,
  Stream<AppUser?> Function(String) watch,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        userRepositoryProvider.overrideWithValue(_FakeUsers(watch)),
        // 語らい一覧が端末に覚えている名前（以前に購読できていた時の呼び名）。
        initialTalkNameCacheProvider.overrideWithValue(const {'me/dm1': 'ゆうき'}),
        myContactAliasesProvider.overrideWith(
          (ref) => Stream.value(const <String, String>{}),
        ),
      ],
      child: const _Probe(),
    ),
  );
}

void main() {
  testWidgets('購読がエラーで終わって再購読しないと、報告と同じ見た目のまま戻らない', (tester) async {
    // 旧版の`watchUser`: `snapshots()`を直接返す。エラーで終わった購読は戻らない。
    await _pump(tester, (_) => Stream<AppUser?>.error(StateError('denied')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 60));
    expect(
      find.text('msg=@peerseed|icon=-|list=ゆうき'),
      findsOneWidget,
      reason: 'メッセージ画面はSeed、アイコンは無し、語らい一覧は覚えた呼び名',
    );
  });

  testWidgets('再購読する現行版は、エラーの後に、名前とアイコンが戻る', (tester) async {
    var calls = 0;
    await _pump(
      tester,
      (_) => retryingStream<AppUser?>(() {
        calls++;
        if (calls == 1) return Stream<AppUser?>.error(StateError('denied'));
        return Stream<AppUser?>.value(_peer);
      }, initialDelay: const Duration(milliseconds: 50)),
    );
    await tester.pump();
    expect(find.text('msg=@peerseed|icon=-|list=ゆうき'), findsOneWidget);
    // 再購読の待ち時間は、テストの偽の時計で進める。
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(
      find.text('msg=ゆうき|icon=https://example.com/a.webp|list=ゆうき'),
      findsOneWidget,
    );
    expect(calls, 2);
  });
}
