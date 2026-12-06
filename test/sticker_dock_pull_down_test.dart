import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daidai/features/chat/sticker_picker_content.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/sticker.dart';
import 'package:daidai/models/sticker_send_mode.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/owned_sticker_packs_provider.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/providers/sticker_picker_mode_provider.dart';
import 'package:daidai/providers/sticker_send_mode_provider.dart';

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'u1';
}

const _stickers = [
  Sticker(stickerId: 'a', name: 'a', imageUrl: 'http://invalid.test/a.png'),
  Sticker(stickerId: 'b', name: 'b', imageUrl: 'http://invalid.test/b.png'),
];

/// 拡大中のドック（縦画面）を、親と同じ形で組む。引いた量と、離した時の速度を記録する。
Future<void> _pump(
  WidgetTester tester, {
  required List<double> updates,
  required List<double> ends,
  bool scrollLocked = false,
  bool emoji = false,
  int stickerCount = 2,
  bool emojiToggle = false,
}) async {
  SharedPreferences.setMockInitialValues({
    if (emoji) 'stickerPickerEmojiMode': true,
  });
  await tester.binding.setSurfaceSize(const Size(400, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
        initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
        initialStickerSendModeProvider.overrideWithValue(StickerSendMode.line),
        authStateProvider.overrideWith((ref) => Stream.value(_FakeUser())),
        ownedStickerPacksProvider('u1').overrideWith(
          (ref) => Stream.value(const [
            StickerPack(
              packId: 'p',
              creatorId: 'c',
              name: 'p',
              price: 0,
              stickers: _stickers,
              category: '',
              tags: [],
              salesCount: 0,
            ),
          ]),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: 400,
              height: 600,
              child: StickerPickerContent(
                railAxis: Axis.horizontal,
                onStickerSelected: (_) {},
                customEmojis: emoji || emojiToggle
                    ? const {'a': 'assets/emoji/x.svg'}
                    : const {},
                onEmojiSelected: emoji || emojiToggle ? (_) {} : null,
                scrollLocked: scrollLocked,
                onGridVerticalDragUpdate: updates.add,
                onGridVerticalDragEnd: ends.add,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  // 拡大中、一覧が先頭にある時に下へ引くと、段で飛ばず、指に追従して縮む（2026-12-06）。
  testWidgets('拡大中の一覧を先頭から下へ引くと、ドックの高さが指に追従する', (tester) async {
    final updates = <double>[];
    final ends = <double>[];
    await _pump(tester, updates: updates, ends: ends);

    final gesture = await tester.startGesture(const Offset(200, 400));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(
        const Offset(0, 10),
        timeStamp: Duration(milliseconds: 16 * (i + 1)),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    // 引いた量（100px）の全てが、親へ渡る（始めの閾値の分も含む）。
    expect(updates.fold<double>(0, (a, b) => a + b), closeTo(100, 0.5));
    await gesture.up();
    await tester.pump();
    expect(ends, hasLength(1));
    // 下向きの速度は正。
    expect(ends.single, greaterThan(0));
  });

  testWidgets('上へ引いた時は、一覧のスクロールで、ドックは縮まない', (tester) async {
    final updates = <double>[];
    final ends = <double>[];
    await _pump(tester, updates: updates, ends: ends);

    final gesture = await tester.startGesture(const Offset(200, 400));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pump();
    expect(updates, isEmpty);
    expect(ends, isEmpty);
  });

  // 絵文字も、ぺったんと同じく、拡大中に先頭から下へ引くと、ドックが追従して縮む。
  testWidgets('絵文字の一覧も、先頭から下へ引くと、ドックの高さが指に追従する', (tester) async {
    final updates = <double>[];
    final ends = <double>[];
    await _pump(tester, updates: updates, ends: ends, emoji: true);
    expect(find.byType(CustomScrollView), findsWidgets);

    final gesture = await tester.startGesture(const Offset(200, 400));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(
        const Offset(0, 10),
        timeStamp: Duration(milliseconds: 16 * (i + 1)),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(updates.fold<double>(0, (a, b) => a + b), closeTo(100, 0.5));
    await gesture.up();
    await tester.pump();
    expect(ends, hasLength(1));
  });

  // ぺったん側で一覧を動かしてから絵文字へ切り替えても、絵文字の先頭からの下引きが効く。
  testWidgets('ぺったんの一覧が先頭に無い状態から、絵文字へ切り替えても、下引きが効く', (tester) async {
    final updates = <double>[];
    final ends = <double>[];
    await _pump(tester, updates: updates, ends: ends, emoji: true);
    final gesture = await tester.startGesture(const Offset(200, 400));
    await gesture.moveBy(
      const Offset(0, 60),
      timeStamp: const Duration(milliseconds: 30),
    );
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(updates, isNotEmpty);
  });

  // ぺったんの一覧を下へ動かして（先頭に無い状態にして）から、絵文字へ切り替えても、
  // 絵文字の一覧は先頭にある。そこからの下引きで、ドックが縮む。
  testWidgets('ぺったんの一覧を動かした後に絵文字へ切り替えても、下引きが効く', (tester) async {
    final updates = <double>[];
    final ends = <double>[];
    await _pump(
      tester,
      updates: updates,
      ends: ends,
      stickerCount: 120,
      emojiToggle: true,
    );
    // ぺったんの一覧を、上へ引いて、先頭から離す。
    await tester.drag(find.byType(GridView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    updates.clear();
    ends.clear();
    // 絵文字へ切り替える。
    final container = ProviderScope.containerOf(
      tester.element(find.byType(StickerPickerContent)),
    );
    await container.read(stickerPickerEmojiModeProvider.notifier).set(true);
    await tester.pumpAndSettle();
    expect(find.byType(CustomScrollView), findsWidgets);

    final gesture = await tester.startGesture(const Offset(200, 400));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(
        const Offset(0, 10),
        timeStamp: Duration(milliseconds: 16 * (i + 1)),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pump();
    expect(updates, isNotEmpty);
    expect(ends, hasLength(1));
  });
}
