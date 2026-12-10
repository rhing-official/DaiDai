import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daidai/features/chat/talks_tab.dart' show watchDmListLabel;
import 'package:daidai/models/app_user.dart';
import 'package:daidai/models/direct_message.dart';
import 'package:daidai/models/profile_card.dart';
import 'package:daidai/models/profile_material.dart';
import 'package:daidai/providers/contact_alias_providers.dart';
import 'package:daidai/providers/talk_name_cache_provider.dart';
import 'package:daidai/providers/user_providers.dart';

const _dm = DirectMessage(
  dmId: 'me_you',
  participants: ['me', 'you'],
  participantRhingSeeds: {'me': 'meseed', 'you': 'youseed'},
);

/// 相手の読み込みが済むまでは、Rhing Seedを出さず、端末に覚えた名前を出す（2026-12-08）。
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<StreamController<AppUser?>> pump(
    WidgetTester tester, {
    Map<String, String> remembered = const {},
  }) async {
    final user = StreamController<AppUser?>();
    addTearDown(user.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialTalkNameCacheProvider.overrideWithValue(remembered),
          watchedUserProvider('you').overrideWith((ref) => user.stream),
          myContactAliasesProvider.overrideWith((ref) => Stream.value({})),
        ],
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) =>
                Text('[${watchDmListLabel(ref, _dm, 'me')}]'),
          ),
        ),
      ),
    );
    await tester.pump();
    return user;
  }

  testWidgets('読み込み中で、覚えた名前が無ければ空欄', (tester) async {
    await pump(tester);
    expect(find.text('[]'), findsOneWidget);
  });

  testWidgets('読み込み中は覚えた名前を出し、読み込めたら今の呼び名にして覚え直す', (tester) async {
    final user = await pump(tester, remembered: {'me/me_you': 'まえの名前'});
    expect(find.text('[まえの名前]'), findsOneWidget);

    user.add(
      AppUser(
        userId: 'you',
        rhingSeed: 'youseed',
        nicknames: const [Nickname(id: 'n', text: 'あたらしい名前')],
        profileCards: const [
          ProfileCard(id: 'c', name: 'カード', nicknameId: 'n'),
        ],
        activeProfileCardId: 'c',
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('[あたらしい名前]'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('talkNameCache'), '{"me/me_you":"あたらしい名前"}');
  });

  testWidgets('呼び名が本当に無い相手だけ、Seedを出し、Seedは覚えない', (tester) async {
    final user = await pump(tester);
    user.add(const AppUser(userId: 'you', rhingSeed: 'youseed'));
    await tester.pump();
    await tester.pump();
    expect(find.text('[@youseed]'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('talkNameCache'), isNull);
  });

  testWidgets('取得に失敗した時は、覚えた名前を出す。Seedは覚えていても使わない', (tester) async {
    final user = await pump(tester, remembered: {'me/me_you': 'まえの名前'});
    user.addError('失敗');
    await tester.pump();
    await tester.pump();
    expect(find.text('[まえの名前]'), findsOneWidget);
  });

  testWidgets('以前の版が覚えたSeedは、読み込み中に出さない', (tester) async {
    await pump(tester, remembered: {'me/me_you': '@youseed'});
    expect(find.text('[]'), findsOneWidget);
  });
}
