import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daidai/features/chat/talks_tab.dart' show watchDmListIcon;
import 'package:daidai/models/app_user.dart';
import 'package:daidai/models/direct_message.dart';
import 'package:daidai/models/profile_card.dart';
import 'package:daidai/models/profile_material.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/providers/talk_icon_cache_provider.dart';
import 'package:daidai/repositories/user_repository.dart';
import 'package:daidai/widgets/focal_image.dart';

class _FakeUsers implements UserRepository {
  _FakeUsers(this._watch);
  final Stream<AppUser?> Function(String userId) _watch;

  @override
  Stream<AppUser?> watchUser(String userId) => _watch(userId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _dm = DirectMessage(
  dmId: 'dm1',
  participants: ['me', 'peer'],
  participantRhingSeeds: {'me': 'meseed', 'peer': 'peerseed'},
);

AppUser _peer({String? url}) => AppUser(
  userId: 'peer',
  rhingSeed: 'peerseed',
  icons: [
    if (url != null) ProfileMaterial(id: 'i1', url: url, storagePath: 'p'),
  ],
  activeIconId: url == null ? null : 'i1',
);

class _Probe extends ConsumerWidget {
  const _Probe();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final icon = watchDmListIcon(ref, _dm, 'me');
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text('url=${icon.url ?? '-'}|dx=${icon.focal?.dx ?? '-'}'),
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    debugClearFocalImageSizes();
  });

  group('TalkIconCache', () {
    test('覚えた値が、再起動後の読み込みで戻る', () async {
      final cache = TalkIconCache(const {});
      debugSeedFocalImageSize('https://e.com/a.webp', const Size(400, 300));
      cache.remember(
        'me',
        'dm1',
        'https://e.com/a.webp',
        const ImageFocal(dx: 0.5, dy: -0.25, scale: 2),
      );
      await Future<void>.delayed(Duration.zero);
      final loaded = await loadInitialTalkIconCache();
      final entry = loaded['me/dm1']!;
      expect(entry.url, 'https://e.com/a.webp');
      expect(entry.focal!.dx, 0.5);
      expect(entry.focal!.scale, 2);
      expect(entry.size, const Size(400, 300));
    });

    test('大きさがまだ分からない更新でも、同じ画像の覚えた大きさを残す', () async {
      final cache = TalkIconCache({
        'me/dm1': const TalkIconEntry(
          url: 'https://e.com/a.webp',
          width: 400,
          height: 300,
        ),
      });
      cache.remember('me', 'dm1', 'https://e.com/a.webp', null);
      expect(cache.read('me', 'dm1')!.size, const Size(400, 300));
    });

    test('画像が変われば、更新する', () {
      final cache = TalkIconCache({
        'me/dm1': const TalkIconEntry(url: 'https://e.com/a.webp'),
      });
      cache.remember('me', 'dm1', 'https://e.com/b.webp', null);
      expect(cache.read('me', 'dm1')!.url, 'https://e.com/b.webp');
    });

    test('件数に上限が有り、古いものから捨てる', () {
      final cache = TalkIconCache(const {});
      for (var i = 0; i < 350; i++) {
        cache.remember('me', 'dm$i', 'https://e.com/$i.webp', null);
      }
      expect(cache.read('me', 'dm0'), isNull);
      expect(cache.read('me', 'dm349'), isNotNull);
    });

    test('forgetで捨てる', () {
      final cache = TalkIconCache({
        'me/dm1': const TalkIconEntry(url: 'https://e.com/a.webp'),
      });
      cache.forget('me', 'dm1');
      expect(cache.read('me', 'dm1'), isNull);
    });

    test('壊れた保存値は、空として読む', () async {
      SharedPreferences.setMockInitialValues({'talkIconCache': 'not json'});
      expect(await loadInitialTalkIconCache(), isEmpty);
    });
  });

  test('覚えた画像の大きさを、焦点付きの画像の覚えへ、先に入れる', () {
    seedTalkIconSizes({
      'me/dm1': const TalkIconEntry(
        url: 'https://invalid.example/a.webp',
        width: 640,
        height: 480,
      ),
    });
    expect(
      focalImageSizeOf('https://invalid.example/a.webp'),
      const Size(640, 480),
    );
  });

  group('watchDmListIcon', () {
    Future<void> pump(
      WidgetTester tester,
      Stream<AppUser?> Function(String) watch,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userRepositoryProvider.overrideWithValue(_FakeUsers(watch)),
            initialTalkIconCacheProvider.overrideWithValue({
              'me/dm1': const TalkIconEntry(
                url: 'https://e.com/old.webp',
                focal: ImageFocal(dx: 0.5),
              ),
            }),
          ],
          child: const _Probe(),
        ),
      );
    }

    testWidgets('相手の文書が届く前も、最初のフレームから覚えたアイコンを返す', (tester) async {
      final never = StreamController<AppUser?>();
      addTearDown(never.close);
      await pump(tester, (_) => never.stream);
      expect(find.text('url=https://e.com/old.webp|dx=0.5'), findsOneWidget);
    });

    testWidgets('相手の文書が届いたら、その値に替わり、覚え直す', (tester) async {
      final controller = StreamController<AppUser?>();
      addTearDown(controller.close);
      await pump(tester, (_) => controller.stream);
      controller.add(_peer(url: 'https://e.com/new.webp'));
      await tester.pump();
      await tester.pump();
      expect(find.text('url=https://e.com/new.webp|dx=-'), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(_Probe)),
      );
      expect(
        container.read(talkIconCacheProvider).read('me', 'dm1')!.url,
        'https://e.com/new.webp',
      );
    });

    testWidgets('相手の文書が確定して、アイコンが無ければ、アイコン無しにする', (tester) async {
      final controller = StreamController<AppUser?>();
      addTearDown(controller.close);
      await pump(tester, (_) => controller.stream);
      controller.add(_peer());
      await tester.pump();
      await tester.pump();
      expect(find.text('url=-|dx=-'), findsOneWidget);
    });
  });
}
