import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_ui_style.dart';
import '../../models/sticker.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../theme/chalk/chalk_paint.dart';
import '../../widgets/transitioned_overlay.dart';
import 'sticker_picker_content.dart';

/// デスクトップ幅（`kTalksSplitBreakpoint`以上）でのぺったん送信アイコン
/// タップ時、及び所持済みぺったんの画像をメッセージ上でタップした際
/// （2026-08-14〜、`chat_screen.dart`の`_handleStickerTap`）に、アンカー
/// 近くに表示するポップアップ（2026-08-11追加）。メッセージ長押しメニュー
/// （`chat_screen.dart`の`_MessageBubbleTapAreaState._onLongPressStart`）と
/// 同じ「`Overlay`に直接`OverlayEntry`を差し込み、画面端でclampする」
/// パターンで実装する（狭い幅の`showAppDialog`中央配置ではなく、Discordの
/// ぺったんピッカーと同じくアンカー付近に浮かせたいという要望の為）。
/// アンカー矩形は呼び出し側で計算して渡す（送信アイコンは永続的な
/// `GlobalKey`から、メッセージタップは呼び出し時の`BuildContext`から、と
/// 起点が異なる為）。
Future<Sticker?> showStickerPickerPopup(
  BuildContext context, {
  required Rect anchorRect,
  String? initialPackId,
  String? conversationKey,
  Map<String, String> customEmojis = const {},
  void Function(String name)? onEmojiSelected,
}) {
  final overlayBox =
      Overlay.of(context).context.findRenderObject()! as RenderBox;
  final screenSize = overlayBox.size;
  final colorScheme = Theme.of(context).colorScheme;
  // 劇画UIでは、黒いパネルではなく劇画の背景色（アクセント）で表示する（2026-10-29）。
  final isGekiga =
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(appUiStyleProvider) ==
      AppUiStyle.gekiga;
  final isChalk =
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(appUiStyleProvider) ==
      AppUiStyle.chalk;

  const panelWidth = 360.0;
  const panelHeight = 420.0;
  const screenPad = 8.0;
  // 右下の「最新へジャンプ」ボタンに重ならないよう、右端をその分だけ左へずらす。
  const jumpButtonClearance = 64.0;
  final left = (anchorRect.right - panelWidth - jumpButtonClearance).clamp(
    screenPad,
    screenSize.width - panelWidth - screenPad,
  );
  final top = (anchorRect.top - panelHeight - 8).clamp(
    screenPad,
    screenSize.height - panelHeight - screenPad,
  );

  final completer = Completer<Sticker?>();
  late final TransitionedOverlayHandle handle;
  // 閉じ始めの合図。拡大プレビュー（別のオーバーレイ）を、閉じる動きを待たずに消す。
  final dismissing = ValueNotifier<bool>(false);

  // 閉じる動き（アプリの画面遷移の設定に従う、2026-11-21）を再生してから取り除く。
  void close(Sticker? sticker) {
    if (completer.isCompleted) return;
    dismissing.value = true;
    handle.close();
    completer.complete(sticker);
  }

  handle = showTransitionedOverlayHandle(
    Overlay.of(context),
    builder: (_, _) => Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            // translucent: 背面のメッセージ一覧のスクロール（ホイール・ドラッグ）を
            // ポップアップ表示中も通す。外側のタップは従来どおりこちらが受けて
            // 閉じる（背面のタップにはならない、2026-10-29）。
            behavior: HitTestBehavior.translucent,
            onTap: () => close(null),
            // ColoredBoxは常に当たり判定を持ち背面を塞ぐため使わない。
            child: const SizedBox.expand(),
          ),
        ),
        Positioned(
          left: left,
          top: top,
          width: panelWidth,
          height: panelHeight,
          child: Material(
            color: isGekiga
                ? colorScheme.surface
                : colorScheme.surfaceContainer,
            elevation: isChalk ? 0 : 8,
            shadowColor: colorScheme.shadow,
            borderRadius: isChalk
                ? null
                : const BorderRadius.all(Radius.circular(12)),
            shape: isChalk
                ? ChalkShapeBorder(
                    borderRadius: BorderRadius.circular(12),
                    color: colorScheme.onSurface,
                  )
                : null,
            clipBehavior: Clip.antiAlias,
            child: StickerPickerContent(
              railAxis: Axis.vertical,
              initialPackId: initialPackId,
              conversationKey: conversationKey,
              customEmojis: customEmojis,
              onEmojiSelected: onEmojiSelected == null
                  ? null
                  : (name) {
                      onEmojiSelected(name);
                      close(null);
                    },
              dismissing: dismissing,
              onStickerSelected: close,
            ),
          ),
        ),
      ],
    ),
  );
  return completer.future;
}
