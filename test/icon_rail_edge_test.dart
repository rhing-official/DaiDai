import 'package:daidai/features/guide/tutorial/practice_home.dart';
import 'package:daidai/features/guide/tutorial/tutorial_overlay.dart';
import 'package:daidai/features/guide/tutorial/tutorial_stage_screen.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/chat_layout_style.dart';
import 'package:daidai/models/conversation_sort_order.dart';
import 'package:daidai/models/message_time_format.dart';
import 'package:daidai/models/send_key_mode.dart';
import 'package:daidai/models/talks_list_layout_style.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/chat_layout_style_provider.dart';
import 'package:daidai/providers/conversation_sort_order_provider.dart';
import 'package:daidai/providers/draft_sync_enabled_provider.dart';
import 'package:daidai/providers/icon_split_mirrored_provider.dart';
import 'package:daidai/providers/last_opened_room_provider.dart';
import 'package:daidai/providers/message_time_format_provider.dart';
import 'package:daidai/providers/send_key_mode_provider.dart';
import 'package:daidai/providers/talks_list_layout_style_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

// アイコン列（アイコン+寄合一覧）の左右の端の位置を測る。
Future<void> _pump(
  WidgetTester tester,
  AppUiStyle style, {
  bool mirrored = false,
  double width = 411,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
        initialAppUiStyleProvider.overrideWithValue(style),
        initialSendKeyModeProvider.overrideWithValue(SendKeyMode.enterToSend),
        initialMessageTimeFormatProvider.overrideWithValue(
          MessageTimeFormat.h24,
        ),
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
        initialIconSplitMirroredProvider.overrideWithValue(mirrored),
        initialLastOpenedRoomsProvider.overrideWithValue(const {}),
        initialDraftSyncEnabledProvider.overrideWithValue(false),
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => const Stack(
                children: [
                  Positioned.fill(
                    child: TutorialStageScreen(child: PracticeHome()),
                  ),
                  TutorialOverlay(),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

// アイコン列の端が、縦の区切り線にぴったり重なる（2026-12-22）。上端の`Divider`の端、ページ送りの
// タイルが収まる位置、縦の区切り線が、同じ位置に揃うこと。
void main() {
  for (final style in [AppUiStyle.kinari, AppUiStyle.flat]) {
    for (final mirrored in [false, true]) {
      for (final width in [411.0, 900.0]) {
        testWidgets('列の端が縦の区切り線の中心に一致する: ${style.name} 反転=$mirrored 幅=$width', (
          tester,
        ) async {
          await _pump(tester, style, mirrored: mirrored, width: width);
          final pv = tester.getRect(find.byType(PageView).first);
          final line = tester.getRect(find.byType(VerticalDivider).first);
          if (mirrored) {
            expect(pv.left, closeTo(line.center.dx, 0.01));
            expect(pv.right, closeTo(width, 0.01));
          } else {
            expect(pv.right, closeTo(line.center.dx, 0.01));
            // 広い画面は、左端にメニューチップの列が有る。
            if (width < 600) {
              expect(pv.left, closeTo(0, 0.01));
            }
          }
        });
      }
    }
  }
}
