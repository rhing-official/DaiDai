import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../router/back_stack.dart';
import '../../widgets/transitioned_overlay.dart';
import 'bgm/call_bgm_sheet.dart' show CallPanelSurface;
import 'call_hand_raise.dart';

/// リアクションを選ぶ小さなポップアップを、ボタン（[anchorRect]、画面座標）の真上に出す
/// （2026-12-22）。作りは、サウンドボードのポップアップと同じ。暗幕は出さず、外側のクリック・
/// Esc・戻るで閉じる。絵文字を選ぶと、[onSelected]を呼んで閉じる。
void showCallReactionPopup(
  BuildContext context, {
  required Rect anchorRect,
  required void Function(String emoji) onSelected,
}) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  final overlayBox = overlay.context.findRenderObject() as RenderBox?;
  final screen = overlayBox?.size ?? MediaQuery.sizeOf(context);
  const pad = 8.0;
  final width = math.min(320.0, screen.width - pad * 2);
  final left = (anchorRect.center.dx - width / 2)
      .clamp(pad, math.max(pad, screen.width - width - pad))
      .toDouble();
  final bottom = screen.height - anchorRect.top + 8;
  showTransitionedOverlay(
    overlay,
    builder: (context, close) => PointerInterceptor(
      child: BackEntry(
        scope: null,
        active: true,
        layer: true,
        onBack: close,
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: close,
              child: const SizedBox.expand(),
            ),
            Positioned(
              left: left,
              bottom: bottom,
              width: width,
              child: CallPanelSurface(
                allRounded: true,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      for (final emoji in kCallReactions)
                        InkResponse(
                          radius: 26,
                          onTap: () {
                            onSelected(emoji);
                            close();
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              emoji,
                              style: const TextStyle(fontSize: 28),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
