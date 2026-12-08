import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daidai/features/chat/talks_tab.dart' show watchDmListLabel;
import 'package:daidai/models/app_user.dart';
import 'package:daidai/models/direct_message.dart';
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

  testWidgets('読み込み中は覚えた名前を出し、読み込めたら今の名前にして覚え直す', (tester) async {
    final user = await pump(tester, remembered: {'me/me_you': 'まえの名前'});
    expect(find.text('[まえの名前]'), findsOneWidget);

    // 呼び名の無い相手は、今までどおり`@`付きのRhing Seed。
    user.add(const AppUser(userId: 'you', rhingSeed: 'youseed'));
    await tester.pump();
    await tester.pump();
    expect(find.text('[@youseed]'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('talkNameCache'), '{"me/me_you":"@youseed"}');
    expect(await loadInitialTalkNameCache(), {'me/me_you': '@youseed'});
  });
}
