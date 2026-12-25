import 'dart:ui' as ui;

import 'package:daidai/features/chat/room_list_pane.dart';
import 'package:daidai/features/chat/talks_tab.dart';
import 'package:daidai/features/guide/tutorial/practice_home.dart';
import 'package:daidai/features/guide/tutorial/tutorial_stage_screen.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/chat_layout_style.dart';
import 'package:daidai/models/conversation_sort_order.dart';
import 'package:daidai/models/message_time_format.dart';
import 'package:daidai/models/send_key_mode.dart';
import 'package:daidai/models/talks_list_layout_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/custom_accent_colors_provider.dart';
import 'package:daidai/providers/removed_default_color_presets_provider.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/gekiga_background_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/chat_layout_style_provider.dart';
import 'package:daidai/providers/conversation_sort_order_provider.dart';
import 'package:daidai/providers/draft_sync_enabled_provider.dart';
import 'package:daidai/providers/icon_split_mirrored_provider.dart';
import 'package:daidai/providers/last_opened_room_provider.dart';
import 'package:daidai/providers/message_time_format_provider.dart';
import 'package:daidai/providers/selection_motion_provider.dart';
import 'package:daidai/providers/send_key_mode_provider.dart';
import 'package:daidai/providers/talks_list_layout_style_provider.dart';
import 'package:daidai/theme/slant/slant_surface.dart';
import 'package:daidai/widgets/flicker_motion.dart';
import 'package:daidai/widgets/liquid_tile_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/settings_harness.dart';

/// 揺らぎの時は、縦画面の語らいの列、「一対」「広場」、寄合の行が、面（塗り・枠）を持たない
/// （2026-12-25、ユーザー指示）。`PORTRAIT_DUMP_DIR`を指定すると、PNGも書き出す。
const _dump = String.fromEnvironment('PORTRAIT_DUMP_DIR');
const _accent = Color(0xFFD80000);

Finder _iconTiles() => find.byWidgetPredicate(
  (w) => w.runtimeType.toString() == '_ConversationIconTile',
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  while (tester.takeException() != null) {}
}

/// [item]の上端をまたぐ帯の色の数。面も枠も無ければ、背景の1色。
Future<int> _colorsOnTopEdge(
  WidgetTester tester,
  GlobalKey key,
  Rect item,
) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final colors = <int>{};
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    // 列の先頭の項目は、すぐ上に区切り線が有るので、上端の内側から調べる。
    for (var y = item.top.ceil() + 1; y < item.top + 8; y++) {
      for (
        var x = (item.left + item.width * 0.3).floor();
        x < item.right - item.width * 0.3;
        x++
      ) {
        colors.add(data.getUint32((y * image.width + x) * 4));
      }
    }
  });
  return colors.length;
}

Widget _app(
  AppUiStyle style,
  SelectionMotion motion,
  GlobalKey key,
  Widget home,
) => ProviderScope(
  overrides: [
    initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
    initialAppUiStyleProvider.overrideWithValue(style),
    initialAccentColorProvider.overrideWithValue(_accent),
    initialCustomAccentColorsProvider.overrideWithValue(const []),
    initialRemovedDefaultColorPresetsProvider.overrideWithValue(const {}),
    initialGekigaBackgroundColorProvider.overrideWithValue(
      const Color(0xFFC1272D),
    ),
    initialSelectionMotionProvider.overrideWithValue(motion),
    initialSendKeyModeProvider.overrideWithValue(SendKeyMode.enterToSend),
    initialMessageTimeFormatProvider.overrideWithValue(MessageTimeFormat.h24),
    initialChatLayoutStyleProvider.overrideWithValue(
      ChatLayoutStyle.sideBySide,
    ),
    initialTalksListLayoutStyleProvider.overrideWithValue(
      TalksListLayoutStyle.iconSplit,
    ),
    initialTalksListLayoutStyleWideProvider.overrideWithValue(
      TalksListLayoutStyle.iconSplit,
    ),
    initialConversationSortOrderProvider.overrideWithValue(
      ConversationSortOrder.recent,
    ),
    initialIconSplitMirroredProvider.overrideWithValue(false),
    initialLastOpenedRoomsProvider.overrideWithValue(const {}),
    initialDraftSyncEnabledProvider.overrideWithValue(false),
  ],
  child: MaterialApp.router(
    theme: themeForStyle(style, _accent),
    builder: (context, child) => RepaintBoundary(key: key, child: child),
    routerConfig: GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => home)],
    ),
  ),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final style in AppUiStyle.values) {
    testWidgets('揺らぎの時、左の列と一対・広場に面が無い（${style.name}）', (tester) async {
      tester.view.physicalSize = const Size(411, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await loadJapaneseFont();
      FlickerClock.instance.debugSetSeconds(0.2);
      final key = GlobalKey();
      await tester.pumpWidget(
        _app(
          style,
          SelectionMotion.flicker,
          key,
          const TutorialStageScreen(child: PracticeHome()),
        ),
      );
      await _settle(tester);
      if (_dump.isNotEmpty) {
        await writePng(tester, key, '$_dump/rail_${style.name}.png');
      }
      expect(_iconTiles(), findsWidgets);
      final tile = tester.getRect(_iconTiles().first);
      expect(await _colorsOnTopEdge(tester, key, tile), 1);
      // ラベルが選択中の項目と一緒にスクロールするよう、並びはスクロールの内側に置く。
      expect(
        find.ancestor(
          of: _iconTiles().first,
          matching: find.byType(LiquidTileGroup),
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: find
              .ancestor(
                of: _iconTiles().first,
                matching: find.byType(LiquidTileGroup),
              )
              .first,
          matching: find.byType(SingleChildScrollView),
        ),
        findsWidgets,
      );
      for (final m in tester.widgetList<Material>(
        find.descendant(
          of: find.byType(CategoryTab),
          matching: find.byType(Material),
        ),
      )) {
        expect(m.color?.a ?? 0, 0, reason: '一対・広場の塗り');
        expect(m.shape, isNot(isA<SlantAwareBorder>()), reason: '一対・広場の枠');
      }
      // 選んだ項目にも面は無く、後ろのラベルだけが付く。縦画面の練習では、押すと語らいが全画面で
      // 開くので、列が残る広い画面で選ぶ。
      tester.view.physicalSize = const Size(900, 800);
      await _settle(tester);
      await tester.tap(_iconTiles().first);
      await _settle(tester);
      if (_dump.isNotEmpty) {
        await writePng(tester, key, '$_dump/selected_${style.name}.png');
      }
      expect(
        find.ancestor(
          of: _iconTiles().first,
          matching: find.byType(FlickerSlideScope),
        ),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
      // 語らいを開くと、通話のプラグインが無いという例外が出る。面の確認には関係しない。
      while (tester.takeException() != null) {}
    });
  }

  testWidgets('揺らぎ以外では、左の列の面は今までどおり有る（斜陽）', (tester) async {
    tester.view.physicalSize = const Size(411, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      _app(
        AppUiStyle.slant,
        SelectionMotion.none,
        key,
        const TutorialStageScreen(child: PracticeHome()),
      ),
    );
    await _settle(tester);
    final tile = tester.getRect(_iconTiles().first);
    expect(await _colorsOnTopEdge(tester, key, tile), greaterThan(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  for (final style in AppUiStyle.values) {
    testWidgets('揺らぎの時、寄合などの行に面が無い（${style.name}）', (tester) async {
      tester.view.physicalSize = const Size(300, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await loadJapaneseFont();
      FlickerClock.instance.debugSetSeconds(0.2);
      final key = GlobalKey();
      await tester.pumpWidget(
        _app(
          style,
          SelectionMotion.flicker,
          key,
          Scaffold(
            body: RoomListPane(
              conversationName: 'g',
              rooms: const [
                (roomId: 'r1', name: 'ROOM-1', unreadCount: 0),
                (roomId: 'r2', name: 'ROOM-2', unreadCount: 0),
                (roomId: 'r3', name: 'ROOM-3', unreadCount: 0),
              ],
              selectedRoomId: 'r1',
              onSelectRoom: (_) {},
              onReorderItems: (_) async {},
            ),
          ),
        ),
      );
      await _settle(tester);
      if (_dump.isNotEmpty) {
        await writePng(tester, key, '$_dump/rooms_${style.name}.png');
      }
      final row = tester.getRect(
        find
                .ancestor(
                  of: find.text('ROOM-3'),
                  matching: find.byType(ListTile),
                )
                .evaluate()
                .isEmpty
            ? find
                  .ancestor(
                    of: find.text('ROOM-3'),
                    matching: find.byType(InkWell),
                  )
                  .first
            : find
                  .ancestor(
                    of: find.text('ROOM-3'),
                    matching: find.byType(ListTile),
                  )
                  .first,
      );
      expect(await _colorsOnTopEdge(tester, key, row), 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }
}
