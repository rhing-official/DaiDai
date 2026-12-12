import 'dart:convert';

import 'package:daidai/features/setup/taste_snapshot.dart';
import 'package:daidai/features/setup/ui_pack_layout_dialog.dart';
import 'package:daidai/features/setup/ui_packs.dart';
import 'package:daidai/providers/category_list_alignment_provider.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/models/chat_layout_style.dart';
import 'package:daidai/models/dark_variant.dart';
import 'package:daidai/models/font_design.dart';
import 'package:daidai/models/nav_chip_layout.dart';
import 'package:daidai/models/slide_transition_style.dart';
import 'package:daidai/models/talks_list_layout_style.dart';
import 'package:daidai/providers/appearance_colors_provider.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/providers/text_size_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

TasteSnapshot _snapshot({FontDesign font = FontDesign.kiwiMaru}) =>
    TasteSnapshot(
      uiStyle: AppUiStyle.glass,
      themeMode: ThemeMode.dark,
      darkVariant: DarkVariant.fromName(null),
      customEnabled: false,
      customColor: const Color(0xFF112233),
      accents: {AppUiStyle.glass: const Color(0xFFC2410C)},
      textColors: {for (final s in AppearanceSlot.values) s: null},
      fontDesign: font,
      textSize: AppTextSize.fromName(null),
      particles: true,
      selectionMotion: SelectionMotion.liquid,
      transition: SlideTransitionStyle.fromName(null),
      chat: ChatLayoutStyle.sideBySide,
      talksList: TalksListLayoutStyle.iconSplit,
      talksListWide: TalksListLayoutStyle.standard,
      chipAlignment: NavChipAlignment.fromName(null),
    );

ProviderContainer _container() {
  SharedPreferences.setMockInitialValues({});
  final c = ProviderContainer(
    overrides: [
      authStateProvider.overrideWithValue(const AsyncData(null)),
      initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
      initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('画面の種類ごとの配置は、JSONで往復でき、無い値はnullで読む', () {
    final snap = _snapshot().copyWith(
      chipAlignmentWide: () => NavChipAlignment.center,
      listVertical: () => CategoryListVertical.top,
      listHorizontal: () => ListAlign.follow,
      listVerticalWide: () => ListAlign.end,
    );
    final back = TasteSnapshot.fromJson(
      (jsonDecode(jsonEncode(snap.toJson())) as Map).cast<String, Object?>(),
    )!;
    expect(back.chipAlignmentWide, NavChipAlignment.center);
    expect(back.listVertical, CategoryListVertical.top);
    expect(back.listHorizontal, ListAlign.follow);
    expect(back.listVerticalWide, ListAlign.end);

    // 配置の項目を持たない、古い控えは、全てnull（適用しても変えない）。
    final old = TasteSnapshot.fromJson(
      (jsonDecode(jsonEncode(_snapshot().toJson())) as Map)
          .cast<String, Object?>(),
    )!;
    expect(old.chipAlignmentWide, isNull);
    expect(old.listVertical, isNull);
    expect(old.listHorizontal, isNull);
    expect(old.listVerticalWide, isNull);
  });

  test('ListAlignは、設定の値（nullは従う）と往復できる', () {
    expect(ListAlign.of(null), ListAlign.follow);
    expect(ListAlign.follow.alignment, isNull);
    for (final a in NavChipAlignment.values) {
      expect(ListAlign.of(a).alignment, a);
    }
    expect(ListAlign.tryParse('nope'), isNull);
  });

  testWidgets('配置を決めるポップアップで選ぶと、パックへ保存され、変えないはnullになる', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c = _container();
    await c
        .read(uiPacksProvider.notifier)
        .setSlot(
          0,
          UiPack(
            name: 'A',
            snapshot: _snapshot().copyWith(
              listVertical: () => CategoryListVertical.bottom,
            ),
          ),
        );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showUiPackLayoutDialog(context, 0),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 狭い画面のチップの揃え: 先頭の「左」。
    await tester.tap(find.text('左').first);
    await tester.pumpAndSettle();
    expect(
      c.read(uiPacksProvider)[0]!.snapshot.chipAlignment,
      NavChipAlignment.start,
    );
    // 項目一覧の縦位置: 先頭の「変えない」で、nullになる。
    await tester.tap(find.text('変えない').first);
    await tester.pumpAndSettle();
    expect(c.read(uiPacksProvider)[0]!.snapshot.listVertical, isNull);
  });

  test('パックは、名前と設定の控えを、JSONで往復できる', () {
    final pack = UiPack(name: '仕事用', snapshot: _snapshot());
    final back = UiPack.fromJson(jsonDecode(jsonEncode(pack.toJson())));
    expect(back, isNotNull);
    expect(back!.name, '仕事用');
    expect(back.snapshot.fontDesign, FontDesign.kiwiMaru);
    expect(back.snapshot.uiStyle, AppUiStyle.glass);
    expect(back.snapshot.talksList, TalksListLayoutStyle.iconSplit);
  });

  test('壊れた枠は空として読む', () {
    expect(UiPack.fromJson(null), isNull);
    expect(UiPack.fromJson({'name': 'x'}), isNull);
    expect(UiPack.fromJson({'name': 'x', 'data': {}}), isNull);
  });

  test('枠は3つで、保存・名前変更・削除ができる', () async {
    final c = _container();
    final n = c.read(uiPacksProvider.notifier);
    expect(c.read(uiPacksProvider), hasLength(kUiPackSlots));
    expect(c.read(uiPacksProvider).every((p) => p == null), isTrue);

    await n.setSlot(1, UiPack(name: 'A', snapshot: _snapshot()));
    expect(c.read(uiPacksProvider)[1]!.name, 'A');
    expect(c.read(uiPacksProvider)[0], isNull);

    await n.rename(1, 'B');
    expect(c.read(uiPacksProvider)[1]!.name, 'B');

    await n.setSlot(1, null);
    expect(c.read(uiPacksProvider)[1], isNull);
  });

  test('枠を消すと、後ろの枠が前へ詰まる', () async {
    final c = _container();
    final n = c.read(uiPacksProvider.notifier);
    await n.setSlot(0, UiPack(name: 'A', snapshot: _snapshot()));
    await n.setSlot(1, UiPack(name: 'B', snapshot: _snapshot()));

    await n.removeSlot(0);
    final packs = c.read(uiPacksProvider);
    expect(packs, hasLength(kUiPackSlots));
    expect(packs[0]!.name, 'B');
    expect(packs[1], isNull);
    expect(packs[2], isNull);

    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(prefs.getString('uiPacks')!) as List<dynamic>;
    expect(saved, hasLength(kUiPackSlots));
    expect((saved[0] as Map)['name'], 'B');
    expect(saved[1], isNull);
  });

  test('端末に保存され、アカウントからの値で上書きできる', () async {
    final c = _container();
    final n = c.read(uiPacksProvider.notifier);
    await n.setSlot(0, UiPack(name: 'A', snapshot: _snapshot()));
    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(prefs.getString('uiPacks')!) as List<dynamic>;
    expect(saved, hasLength(kUiPackSlots));
    expect(saved[1], isNull);

    // 別の端末で保存された値で、端末側を上書きする。
    await n.syncFromRemote([
      null,
      UiPack(name: 'Remote', snapshot: _snapshot()).toJson(),
    ]);
    final packs = c.read(uiPacksProvider);
    expect(packs[0], isNull);
    expect(packs[1]!.name, 'Remote');
    expect(packs, hasLength(kUiPackSlots));
  });
}
