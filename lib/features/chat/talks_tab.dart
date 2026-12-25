import '../../theme/slant/slant_theme.dart';
import '../../widgets/preserved_motion.dart';
import '../../utils/media_cache.dart';
import '../../utils/dialog_size.dart';
import '../../utils/no_vertical_overscroll_behavior.dart';
import '../call/urgent_call.dart';
import '../call/pinned_call_overlay.dart';
import '../../utils/avatar_backdrop.dart';
import '../../utils/contact_alias.dart';
import '../../providers/talk_icon_cache_provider.dart';
import '../../providers/talk_name_cache_provider.dart';
import '../../providers/contact_alias_providers.dart';
import '../../providers/talks_resume_provider.dart';
import 'dart:math' as math;
import '../../l10n/tutorial_content.dart';
import '../guide/tutorial/practice_repositories.dart' show practiceDmIdPrefix;
import '../guide/tutorial/tutorial_target.dart';
import 'dart:async';
import 'dart:collection';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart'
    show ValueListenable, kDebugMode, visibleForTesting;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../utils/user_watch_log.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import '../../theme/backdrop_base.dart';
import '../../theme/block/block_theme.dart';
import '../../theme/chalk/chalk_paint.dart';
import '../../theme/chalk/chalk_theme.dart';
import '../../theme/kinari/kinari_theme.dart';
import '../../widgets/nav_chip_halo.dart';
import '../../widgets/skeleton_shape.dart';
import '../../providers/talk_shape_cache_provider.dart';
import '../../widgets/kinari_surface.dart';
import 'talks_header_metrics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../l10n/public_plaza_strings.dart';
import '../../l10n/strings.dart';
import '../../l10n/vocabulary.dart';
import '../../models/app_ui_style.dart';
import '../../models/room_list_swipe_action.dart';
import '../../models/app_user.dart';
import '../../models/conversation_prefs.dart';
import '../../models/conversation_sort_order.dart';
import '../../models/direct_message.dart';
import '../../models/dm_room.dart';
import '../../models/friend_request.dart';
import '../../models/group.dart';
import '../../models/group_invite_preview.dart';
import '../../models/group_join_request.dart';
import '../../models/group_role.dart';
import '../../models/message.dart';
import '../../models/nav_chip_layout.dart';
import '../../providers/nav_chip_layout_provider.dart';
import '../../providers/selection_motion_provider.dart';
import '../../providers/icon_split_layout_provider.dart';
import '../../providers/text_size_provider.dart';
import '../../utils/sidebar_width.dart';
import '../../widgets/chalk_banner.dart';
import '../../widgets/nav_chip.dart';
import '../../widgets/liquid_tile_group.dart';
import '../../widgets/ring_list_scope.dart';
import '../../widgets/pick_zone.dart';
import '../../models/talks_list_layout_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/block_providers.dart';
import '../../providers/chat_navigation_providers.dart';
import '../../providers/chat_room_message_cache.dart';
import '../../providers/conversation_prefs_providers.dart';
import '../../providers/conversation_sort_order_provider.dart';
import '../../providers/icon_split_mirrored_provider.dart';
import '../../providers/friend_providers.dart';
import '../../providers/group_join_request_providers.dart';
import '../../providers/last_opened_room_provider.dart';
import '../../providers/message_time_format_provider.dart';
import '../../providers/repository_providers.dart';
import '../../providers/room_list_swipe_action_provider.dart';
import '../../providers/talks_list_layout_style_provider.dart';
import '../../providers/user_providers.dart';
import '../../router/app_router.dart';
import '../../theme/gekiga/gekiga_colors.dart';
import '../../theme/motion.dart';
import '../../theme/text_prominence_colors.dart';
import '../../utils/auto_dismiss_banner.dart';
import '../../l10n/board_strings.dart';
import '../../utils/drag_menu_geometry.dart';
import '../../utils/group_permissions.dart';
import '../../utils/pending_join_requests.dart';
import '../../utils/kana_sort.dart';
import '../../utils/message_time.dart';
import '../../utils/platform_info.dart';
import '../../widgets/gekiga/gekiga_icon_badge.dart';
import '../../widgets/two_choice_dialog.dart';
import '../../widgets/gekiga/gekiga_panel_box.dart';
import '../../widgets/glass/glass_avatar.dart';
import '../../widgets/focal_circle_avatar.dart';
import '../../widgets/glass/glass_icon_badge.dart';
import '../../widgets/glass/glass_surface.dart';
import '../../widgets/media_preview_frame.dart'
    show GekigaStraightMonochromeBox;
import '../../widgets/hover_profile_card.dart';
import '../../widgets/pane_visibility.dart';
import '../../providers/conversation_call_providers.dart';
import 'call_presence_mark.dart';
import '../../widgets/unread_badge.dart';
import '../../providers/home_shell_providers.dart';
import '../../widgets/home_tab_swipe.dart';
import '../../widgets/interactive_swipe_back.dart';
import '../../widgets/swipe_gestures.dart';
import '../../providers/public_plaza_browse_provider.dart';
import '../call/active_call_session.dart';
import '../../models/call.dart';
import 'add_chat_dialog.dart';
import 'chat_panes.dart';
import 'chat_screen.dart';
import 'create_group_dialog.dart';
import 'dm_settings_popup.dart';
import '../../router/back_stack.dart';
import 'group_settings_popup.dart';
import '../board/boards_popup.dart';
import 'room_member_memory.dart';
import '../../models/board.dart';
import '../../models/notice.dart';
import '../../models/profile_card.dart' show ImageFocal;
import '../notice/notice_pane.dart';
import '../../models/group_emoji.dart' show kEmojiTokenPattern;
import '../../models/standard_emoji.dart' show kStandardEmojiPaths;
import '../../providers/group_emoji_providers.dart';
import '../../widgets/linkified_text.dart' show textSpansWithCustomEmojis;
import '../../widgets/sticker_image.dart';
import 'private_room_dialogs.dart';
import '../../widgets/pane_divider_box.dart';
import 'public_plaza_browser.dart';
import 'room_list_pane.dart';
import 'room_slide.dart';
import 'talks_search.dart';
import 'talks_search_field.dart';
import 'talks_list_skeleton.dart';
import '../../theme/gekiga/gekiga_theme.dart';

enum _TalksCategory { dm, group }

/// 語らいタブの「どこを見ているか」（カテゴリ・選択中の会話・その会話で最後に
/// 開いた寄合）。戻る・進む（`BackStackController`）の履歴の1件分
/// （2026-10-06追加）。
@immutable
class _TalksLocation {
  const _TalksLocation({
    required this.category,
    this.dmId,
    this.groupId,
    this.roomId,
  });

  final _TalksCategory category;
  final String? dmId;
  final String? groupId;
  final String? roomId;

  @override
  bool operator ==(Object other) =>
      other is _TalksLocation &&
      other.category == category &&
      other.dmId == dmId &&
      other.groupId == groupId &&
      other.roomId == roomId;

  @override
  int get hashCode => Object.hash(category, dmId, groupId, roomId);
}

/// 画面幅がこれ以上あれば、一覧と会話を左右分割で同時表示する
/// （Discordのような「一覧は常に見えたまま、選んだ会話が右隣に開く」構成）。
/// これ未満の狭い画面では、従来通り会話をフルスクリーンで開く。
const kTalksSplitBreakpoint = 760.0;

/// [_TalksTabState._isSplit]と同じ判定（幅[kTalksSplitBreakpoint]以上・かつ
/// 横長）をウィジェット外から使うための公開関数（2026-11-23追加）。設定画面
/// （`settings_tab.dart`の`TalksListLayoutFolder`）が、縦画面用・横画面用の
/// どちらの語らい一覧レイアウト設定を読み書きするか判定するのに使う
/// （タブレット横画面で縦画面と異なるレイアウトを選べるようにする為、
/// ナビチップの揃え`alignment`/`wideAlignment`と同じ考え方で分離した）。
bool isTalksSplitLayout(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width >= kTalksSplitBreakpoint && size.width > size.height;
}

/// 「アイコンのみ」（標準の1列の一覧）のスマホ幅で、一覧を画面の下限まで伸ばし、下のメニュー
/// チップの下へ潜り込ませるか（2026-12-04）。一覧の末尾が、チップに隠れないよう、一覧の中で
/// 下の余白を取る。幅の基準はホームの狭い画面（600未満）と同じ。
bool standardListExtendsToBottom(
  BuildContext context, {
  required TalksListLayoutStyle style,
}) =>
    style == TalksListLayoutStyle.standard &&
    MediaQuery.sizeOf(context).width < kIconSplitPeekBreakpoint;

/// 「アイコン+寄合一覧」レイアウト（[TalksListLayoutStyle.iconSplit]）で、
/// 寄合一覧の右隣にメッセージ画面も同時表示するかどうかを判定する、論理サイズ
/// 短辺の閾値（`home_screen.dart`の`_kWideLayoutBreakpoint`・
/// `platform_info.dart`の`kTabletShortestSideThreshold`と同じ値、タブレット・
/// コンピューター相当、2026-09-12追加）。向きを問わず判定するため2026-09-14に
/// 幅から短辺基準へ変更した（[_TalksTabState._showIconSplitPeek]参照）。
/// これ未満の端末（スマホ相当）では、画面が狭くメッセージ画面を同時に収められ
/// ない為、従来通り寄合をタップした時点でフルスクリーンチャットへ遷移する。
const kIconSplitPeekBreakpoint = 600.0;

/// スマホ（短辺が[kIconSplitPeekBreakpoint]未満）のアイコン+寄合一覧で、アイコン列を
/// 画面の下限まで伸ばすか（2026-11-02）。下部のメニューチップが、アイコン列の側とは
/// 反対の側（又は中央）に寄っている時だけ伸ばす: アイコン列が左（通常）ならチップが
/// 中央・右揃えの時、アイコン列が右（反転）ならチップが中央・左揃えの時。
bool iconRailExtendsToBottom(
  BuildContext context, {
  required TalksListLayoutStyle style,
  required bool mirrored,
  required NavChipAlignment chipAlignment,
}) {
  if (style != TalksListLayoutStyle.iconSplit) return false;
  if (MediaQuery.sizeOf(context).shortestSide >= kIconSplitPeekBreakpoint) {
    return false;
  }
  return mirrored
      ? chipAlignment != NavChipAlignment.end
      : chipAlignment != NavChipAlignment.start;
}

/// [kIconSplitPeekBreakpoint]以上の端末で寄合一覧＋メッセージ画面を同時
/// 表示する時の、アイコン列＋寄合一覧（畳める部分）の合計幅（2026-09-12追加）。
/// アイコン列112px＋区切り線1px＋寄合一覧220px。ドラッグの進行度計算と、
/// 畳んだ時に実際に隠す幅の両方で使う。
const kIconSplitCollapseWidth = 112.0 + 1.0 + 220.0;

/// 区切り線のドラッグ中、チャット側・アイコン列の中身を元の幅で固定するか
/// （[_FrozenWidthPane]）。falseなら中身が指に追従して並び直す。
const kFreezePaneWidthWhileDragging = false;

/// 区切り線のつかみ代を含めた幅（見える線は中央の1px。2026-11-05）。
const kIconSplitHandleWidth = 14.0;

/// アイコン列の名前をアイコンの横に出す、列の幅の下限。これ未満はアイコンの下に出す。
const kIconSplitSideLabelMinWidth = 150.0;

/// アイコン列の名前を出さない（アイコンだけにする）、列の幅の上限。
const kIconSplitIconOnlyMaxWidth = 80.0;

/// 「アイコン＋寄合一覧」の、アイコン列と寄合一覧の幅（2026-11-05）。区切り線のドラッグで
/// 決めた割合があればそれを、無ければ標準（112px・220pxに「一覧の大きさ」の倍率を掛けた幅）を使い、
/// 画面に収まる範囲に丸める。[showPeek]は、寄合一覧の隣にメッセージ画面も出す広い画面。
({double rail, double list}) iconSplitWidths({
  required double scale,
  required double screenWidth,
  required IconSplitLayout layout,
  required bool showPeek,
}) {
  double clampRange(double v, double lo, double hi) =>
      math.max(lo, math.min(hi, v));
  final hasRail = layout.railFraction != null;
  var rail = hasRail ? layout.railFraction! * screenWidth : 112.0 * scale;
  if (!hasRail && !showPeek) rail = math.min(rail, screenWidth * 0.45);
  final maxRail = showPeek
      ? screenWidth - kIconSplitHandleWidth * 2 - 140 - 200
      : math.min(screenWidth * 0.6, screenWidth - kIconSplitHandleWidth - 120);
  rail = clampRange(rail, 64, math.max(64, maxRail));
  var list = layout.listFraction != null
      ? layout.listFraction! * screenWidth
      : 220.0 * scale;
  final maxList = screenWidth - rail - kIconSplitHandleWidth * 2 - 200;
  list = clampRange(list, 140, math.max(140, maxList));
  return (rail: rail, list: list);
}

/// 区切り線をドラッグして隣の幅を変える（2026-11-05）。見える線は中央の1pxで、左右の
/// つかみ代を含めて[kIconSplitHandleWidth]の幅を取る。指が触れただけで動かないよう、
/// 設定の「幅を調整する」（[iconSplitAdjustingProvider]）がオンの間だけ操作出来る
/// （ドラッグ・ダブルタップで標準の幅へ・タップで調整を終える）。PCも同じ。
class SplitDivider extends ConsumerStatefulWidget {
  const SplitDivider({
    required this.width,
    required this.mirrored,
    required this.onChanged,
    required this.onDragEnd,
    required this.onReset,
    super.key,
  });

  /// 隣の列の今の幅。ドラッグを始めた時の値を基準にする。
  final double width;

  /// 左右反転で、指の向きと幅の増減が逆になる時。
  final bool mirrored;

  /// 指の動きに合わせた、隣の列の新しい幅（画面の範囲への丸めは受け取り側）。
  final ValueChanged<double> onChanged;
  final VoidCallback onDragEnd;
  final VoidCallback onReset;

  @override
  ConsumerState<SplitDivider> createState() => _SplitDividerState();
}

class _SplitDividerState extends ConsumerState<SplitDivider> {
  // 再構築を待たずに指へ追従させる為、ドラッグ開始時の幅に移動量を足し込む
  // （イベント毎に「描画済みの幅＋その差分」で上書きすると、再構築が追いつかない
  // 間の動きが失われて指より遅れる）。
  double _start = 0;
  double _total = 0;

  /// 長押しで調整モードに入った、今の押下の間だけtrue。離さずに指を動かすと、そのまま幅を
  /// 変えられる（2026-12-22）。
  bool _dragViaPress = false;

  void _onLongPressStart() {
    final notifier = ref.read(iconSplitAdjustingProvider.notifier);
    HapticFeedback.mediumImpact();
    if (ref.read(iconSplitAdjustingProvider)) {
      // 調整中の長押しは、調整を終える。
      _dragViaPress = false;
      notifier.set(false);
      return;
    }
    // 普段の長押しは、調整を始める。そのまま動かせば、離さずにドラッグへ移る。
    _dragViaPress = true;
    _start = widget.width;
    _total = 0;
    notifier.set(true);
  }

  @override
  Widget build(BuildContext context) {
    final adjusting = ref.watch(iconSplitAdjustingProvider);
    return MouseRegion(
      cursor: adjusting ? SystemMouseCursors.resizeColumn : MouseCursor.defer,
      child: GestureDetector(
        // 普段は、背後の一覧のスクロールなどを妨げないよう、半透明にする。長押しだけを受ける。
        behavior: adjusting
            ? HitTestBehavior.opaque
            : HitTestBehavior.translucent,
        dragStartBehavior: DragStartBehavior.down,
        onLongPressStart: (_) => _onLongPressStart(),
        onLongPressMoveUpdate: (d) {
          if (!_dragViaPress) return;
          _total = d.offsetFromOrigin.dx;
          widget.onChanged(_start + (widget.mirrored ? -_total : _total));
        },
        onLongPressEnd: (_) {
          if (!_dragViaPress) return;
          _dragViaPress = false;
          if (_total != 0) widget.onDragEnd();
        },
        onHorizontalDragStart: adjusting
            ? (_) {
                _start = widget.width;
                _total = 0;
              }
            : null,
        onHorizontalDragUpdate: adjusting
            ? (d) {
                _total += d.delta.dx;
                widget.onChanged(_start + (widget.mirrored ? -_total : _total));
              }
            : null,
        onHorizontalDragEnd: adjusting ? (_) => widget.onDragEnd() : null,
        onHorizontalDragCancel: adjusting ? widget.onDragEnd : null,
        onDoubleTap: adjusting ? widget.onReset : null,
        child: adjusting
            ? SizedBox(
                width: kIconSplitHandleWidth,
                child: Center(
                  child: _AdjustGrip(
                    lineColor: Theme.of(context).colorScheme.primary,
                    gripColor: Theme.of(context).colorScheme.primary,
                    iconColor: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
              )
            : const PaneDividerBox(width: kIconSplitHandleWidth),
      ),
    );
  }
}

/// 「幅を調整する」中の区切り線の見た目（2026-11-06）。アクセントカラーの太い線を全高に通し、
/// 中央に、つかめると分かる縦長のつまみ（ドラッグの印付き）を置く。
class _AdjustGrip extends StatelessWidget {
  const _AdjustGrip({
    required this.lineColor,
    required this.gripColor,
    required this.iconColor,
  });

  final Color lineColor;
  final Color gripColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(width: 3, color: lineColor.withValues(alpha: 0.8)),
        Container(
          width: kIconSplitHandleWidth,
          height: 72,
          decoration: appBoxDecoration(
            context,
            color: gripColor,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(Icons.drag_indicator, size: 14, color: iconColor),
        ),
      ],
    );
  }
}

/// 区切り線のドラッグ中、チャット側を「ドラッグ前の幅」のままレイアウトし、境目で切り取って
/// 見せる部品（2026-11-05）。幅が変わるたびに全メッセージの文字の折り返しを計算し直すと
/// 指に追従出来ない為、ドラッグ中は中身の幅を固定する（指を離すと本来の幅で1回だけ
/// 計算し直す）。ドラッグしていない時は何もしない（木の形は常に同じ）。
class _FrozenWidthPane extends ConsumerStatefulWidget {
  const _FrozenWidthPane({
    required this.mirrored,
    required this.child,
    this.anchorOuter = false,
  });

  final bool mirrored;
  final Widget child;

  /// trueなら、中身を画面の外側の端（通常は左端、左右反転では右端）に寄せて固定する
  /// （アイコン列・語らい一覧用）。falseは境目（区切り線）の側に寄せる（チャット側用）。
  final bool anchorOuter;

  @override
  ConsumerState<_FrozenWidthPane> createState() => _FrozenWidthPaneState();
}

class _FrozenWidthPaneState extends ConsumerState<_FrozenWidthPane> {
  double? _lastWidth;

  @override
  Widget build(BuildContext context) {
    // 2026-11-14: ドラッグ中も中身が幅に追従して折り返すよう、固定を既定で無効にした
    // （固定すると、中身が動かず境目で切り取られるだけで追従して見えないため）。
    final dragging =
        kFreezePaneWidthWhileDragging &&
        ref.watch(iconSplitDragProvider) != null;
    return ClipRect(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (!dragging) _lastWidth = constraints.maxWidth;
          final frozen = dragging ? _lastWidth : null;
          return OverflowBox(
            alignment: (widget.mirrored != widget.anchorOuter)
                ? Alignment.centerLeft
                : Alignment.centerRight,
            minWidth: frozen,
            maxWidth: frozen,
            child: widget.child,
          );
        },
      ),
    );
  }
}

/// ドラッグ中だけ[iconSplitDragProvider]の幅に差し替える、幅を決める部品。[child]は
/// 作り直さず、幅だけを変える（語らいタブ全体の再構築を避けて指に追従させる）。
class _LiveWidth extends ConsumerWidget {
  const _LiveWidth({
    required this.base,
    required this.isRail,
    required this.builder,
    required this.child,
  });

  final double base;
  final bool isRail;
  final Widget Function(double width, Widget child) builder;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final drag = ref.watch(iconSplitDragProvider);
    final width = drag == null ? base : (isRail ? drag.rail : drag.list);
    return builder(width, child);
  }
}

/// アイコン列・寄合一覧のアイコンを[scale]倍にする（2026-11-05）。文字は全体のフォントサイズ
/// （`main.dart`の`MediaQuery`）で既に拡大されている為、ここでは二重に拡大しない。
/// 拡大率が1.0でも常に包み、木の形を変えない（再マウント防止）。
Widget scaledSplitPane(double scale, Widget child) {
  return Builder(
    builder: (context) {
      final iconTheme = IconTheme.of(context);
      return IconTheme(
        data: iconTheme.copyWith(size: (iconTheme.size ?? 24.0) * scale),
        child: child,
      );
    },
  );
}

/// 語らいタブの中身。上部の「一対」「広場」を横並びで切り替えて一覧表示する。
/// 相手の追加・広場の作成は、この画面内の＋ボタン（中央ポップアップ）から行う。
/// 一対タブの最上部には、届いている／送った友達申請が会話より先に表示される
/// （承認されて実際に会話が始まると、通常の一対リストの方へ下がっていく）。
class TalksTab extends ConsumerStatefulWidget {
  const TalksTab({
    required this.currentUser,
    this.onOpenDmFullscreen,
    super.key,
  });

  final AppUser currentUser;

  /// 狭い画面で一対のチャットを開く処理の差し替え（2026-10-17追加）。通常は
  /// `/chat/dm`ルートへ遷移するが、使い方ガイドの練習用の画面ではルートの外
  /// （本物のデータ）へ出ないよう、練習用の画面の中で開く処理を渡す。
  final void Function(DirectMessage dm, String roomId, String roomName)?
  onOpenDmFullscreen;

  @override
  ConsumerState<TalksTab> createState() => _TalksTabState();
}

/// 長く伸ばした検索欄の分だけ、寄合一覧の項目・区切り線の上を空ける量
/// （2026-11-09）。検索欄が長くなる横画面の間だけ0より大きく、最初の
/// フレームから固定の値を渡す（後から滑り落ちないように、アニメーション
/// はしない）。
/// 寄合一覧のヘッダー領域の高さは、トグルの高さ`H`から決める（2026-11-09）。
/// 帯（上余白8＋`H`）の下に8の余白を取る＝`H`+16。
double _roomHeaderZoneFor(double controlHeight) => controlHeight + 16;

/// 語らい一覧の項目の上端（検索欄の下端から 8＋`H`＋12＋一覧の上余白12＝`H`+32）に、
/// 寄合一覧の項目の上端（ヘッダー領域＋区切り線1＋この余白）を合わせる余白。
/// `H`+32 = (`H`+16) + 1 + 15。
const double _kRoomListTopPadding = 15;

/// 長い検索ボックスの右端と、寄合一覧の右端の区切り線との間の余白（2026-11-09）。
const double _kSearchRightGap = 12;

class _SearchInsetScope extends InheritedWidget {
  const _SearchInsetScope({
    required this.inset,
    required this.roomHeaderZone,
    required super.child,
  });
  final double inset;

  /// 寄合一覧のヘッダー領域の固定高。検索欄を長くしていない間はnull。
  /// [_roomHeaderZoneFor]参照。
  final double? roomHeaderZone;

  static double? headerZoneOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_SearchInsetScope>()
      ?.roomHeaderZone;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SearchInsetScope>()?.inset ??
      0;

  @override
  bool updateShouldNotify(_SearchInsetScope old) =>
      inset != old.inset || roomHeaderZone != old.roomHeaderZone;
}

class _SearchInsetPad extends StatelessWidget {
  const _SearchInsetPad({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: _SearchInsetScope.of(context)),
    child: child,
  );
}

class _TalksTabState extends ConsumerState<TalksTab>
    with TickerProviderStateMixin {
  _TalksCategory _category = _TalksCategory.dm;
  DirectMessage? _selectedDm;
  Group? _selectedGroup;

  /// [_buildIconRail]で検索欄を表示中か（2026-09-12追加）。この列は112px幅しか
  /// 無く、標準レイアウトの`_buildSearchField`のようにタブ＋検索欄を常設で
  /// 並べる余白が無い為、検索アイコンのタップでタブ表示と切り替える。
  bool _iconRailSearchOpen = false;

  /// [_buildIconSplitPane]の3ブロック同時表示（タブレット・コンピューター
  /// 縦表示のみ）で、寄合一覧を左スワイプした時の指追従アニメーションの
  /// 進行度（2026-09-12追加）。0=通常の3ブロック表示、1=アイコン列・
  /// 寄合一覧を完全に畳んでメッセージ画面を全画面表示。`ValueNotifier`に
  /// しているのは、ドラッグ中に毎フレーム`setState`すると（Firestore購読を
  /// 抱えた）タブ全体が再構築されてしまうのを避け、実際に畳む幅計算だけを
  /// 行う`_CollapsibleWidthPanel`だけを再描画する為。
  final ValueNotifier<double> _iconSplitCollapse = ValueNotifier(0);

  /// [_iconSplitCollapse]をドラッグ終了後に0/1へ収束させるアニメーション
  /// （[InteractiveSwipeBackController]と同じ設計、2026-09-12追加）。
  late final AnimationController _iconSplitCollapseAnimController =
      AnimationController(
        vsync: this,
        animationBehavior: AnimationBehavior.preserve,
      );

  /// ドラッグ中の累積移動量（px）。[_iconSplitCollapse]は0〜1の比率で
  /// 保持する為、ドラッグ開始時に現在の比率からpx換算で復元する。
  double _iconSplitCollapseDragCumulative = 0;

  /// 今回のドラッグジェスチャーで[_iconSplitCollapse]の変更を許可するか
  /// （2026-09-12追加）。「畳む」操作はメッセージ画面のクリック専用にした
  /// （[_DmDetailWithRoomsState]/[_GroupDetailWithRoomsState]の
  /// `onExpandTap`）ため、既に全開（`_iconSplitCollapse.value == 0`）の
  /// 状態から始まるドラッグは無視し、「開く」方向（既に畳まれている状態から
  /// の右ドラッグ）だけを受け付ける。
  bool _iconSplitDragEnabled = false;

  /// メッセージ吹き出しの上で右スワイプしても[_buildIconSplitPane]の
  /// 全画面表示から3ブロック表示へ戻れない不具合（2026-09-14発覚）の対応。
  /// 日付区切り行等の余白でしか反応しなかったのは、`chat_screen.dart`の
  /// `_MessageInteractionsState`が返信/編集用の横ドラッグをジェスチャー
  /// アリーナ上で先に受理してしまい、`_handleIconSplitDragStart`等の外側の
  /// `GestureDetector`（1182行目）まで伝播しない為。`_MessageInteractions`
  /// は元々右方向のドラッグを`InteractiveSwipeBackScope`（`slideBackRoute`/
  /// `app_router.dart`の`slideDetailPage`が提供）へ中継する仕組みを既に
  /// 持っているので、この3ブロック表示にも同じ型のスコープを提供し、
  /// メッセージ吹き出し上のドラッグもここへ中継させる。
  /// 進行度は[_iconSplitCollapse]と双方向に同期する（[_setIconSplitCollapse]
  /// が明示的な変更を、`progress`のリスナーがこのコントローラ主導の変更
  /// （中継されたドラッグ・その後の収束アニメーション）を反映する）。
  late final InteractiveSwipeBackController _iconSplitSwipeBackController =
      InteractiveSwipeBackController(
          vsync: this,
          onCommit: () {},
          // ルートをpopするジェスチャーではない。Navigatorへ通知すると、終了が
          // 呼ばれなかった時に全画面がタッチ不能になる（2026-10-07）。
          notifyNavigator: false,
        )
        ..maxDrag =
            kIconSplitCollapseWidth; // 拡大率に応じて[_buildIconSplitPane]で更新する。

  /// `standard`レイアウト（タブレット横画面等の固定幅分割）で、語らい
  /// 一覧を畳んでメッセージ画面を全画面表示にする進行度（2026-11-23追加、
  /// ユーザー指示で「アイコン+寄合一覧」の[_iconSplitCollapse]と全く
  /// 同じスライドアニメーション方式に統一した）。0=一覧+区切り線+
  /// メッセージ画面の通常表示、1=メッセージ画面のみの全画面表示。
  final ValueNotifier<double> _chatExpandCollapse = ValueNotifier(0);

  /// [_chatExpandCollapse]をドラッグ終了後に0/1へ収束させるアニメーション
  /// （[_iconSplitCollapseAnimController]と同じ設計）。
  late final AnimationController _chatExpandAnimController =
      AnimationController(
        vsync: this,
        animationBehavior: AnimationBehavior.preserve,
      );

  /// ドラッグ中の累積移動量（px）。[_iconSplitCollapseDragCumulative]と同じ。
  double _chatExpandDragCumulative = 0;

  /// 今回のドラッグジェスチャーで[_chatExpandCollapse]の変更を許可するか
  /// （[_iconSplitDragEnabled]と同じ設計）。「畳む」操作はメッセージ画面の
  /// タップ専用にしたため、既に全開（値0）の状態から始まるドラッグは無視し、
  /// 「開く」方向（既に畳まれている状態からの右ドラッグ）だけを受け付ける。
  bool _chatExpandDragEnabled = false;

  /// `standard`レイアウトで、メッセージ画面を全画面表示にした後、メッセージ
  /// 吹き出しの上で右スワイプしても戻れない不具合（2026-11-23、ユーザー
  /// 報告）の対応。[_iconSplitSwipeBackController]と全く同じ理由
  /// （`_MessageInteractions`が返信/編集用の横ドラッグをジェスチャー
  /// アリーナ上で先に受理し、外側の`GestureDetector`まで伝播しない）で、
  /// `InteractiveSwipeBackScope`を提供してメッセージ吹き出し上のドラッグを
  /// ここへ中継させる。ルートをpopするジェスチャーではない為、
  /// `notifyNavigator: false`にする（2026-10-07の教訓と同じ）。実際の状態
  /// 変更は`initState`で登録する`progress`のリスナー経由で
  /// [_chatExpandCollapse]へ反映するため、[onCommit]は空でよい
  /// （[_iconSplitSwipeBackController]と同じ）。
  late final InteractiveSwipeBackController _chatExpandedSwipeBackController =
      InteractiveSwipeBackController(
        vsync: this,
        onCommit: () {},
        notifyNavigator: false,
      );

  // 一覧の購読。`build()`のたびに`watchGroups`/`watchDirectMessages`を呼ぶと
  // 毎回別のStreamになり、`StreamBuilder`が再購読して一覧が点滅していた
  // （2026-10-12に点滅の根本原因として発見）。ユーザーが変わらない限り同じ
  // Streamを使い回す。
  late Stream<List<Group>> _groupsStream;
  late Stream<List<DirectMessage>> _directMessagesStream;

  void _resubscribeLists() {
    final userId = widget.currentUser.userId;
    _groupsStream = ref.read(groupRepositoryProvider).watchGroups(userId);
    _directMessagesStream = ref
        .read(directMessageRepositoryProvider)
        .watchDirectMessages(userId);
  }

  @override
  void didUpdateWidget(TalksTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentUser.userId != widget.currentUser.userId) {
      _resubscribeLists();
    }
  }

  @override
  void initState() {
    super.initState();
    _resubscribeLists();
    // 全画面になっている間だけ、吹き出し上の右ドラッグを一覧へ戻す動きとして使う。
    _iconSplitSwipeBackController.relayEnabled = () =>
        _iconSplitCollapse.value > 0;
    _chatExpandedSwipeBackController.relayEnabled = () =>
        _chatExpandCollapse.value > 0;
    _iconSplitSwipeBackController.progress.addListener(() {
      final controller = _iconSplitSwipeBackController;
      _iconSplitCollapse.value =
          (1 - controller.progress.value / controller.maxDrag).clamp(0.0, 1.0);
    });
    _chatExpandedSwipeBackController.progress.addListener(() {
      final controller = _chatExpandedSwipeBackController;
      _chatExpandCollapse.value =
          (1 - controller.progress.value / controller.maxDrag).clamp(0.0, 1.0);
    });
    // 起動直後の招待リンク・通知タップ（cold start）では、`pending…`の値が
    // このWidgetのbuildより先にセットされ、`build()`内の`ref.listen`は
    // 「購読開始後の変化」しか受け取れず取りこぼす。初回フレームの後に、既に
    // 値が入っていればここで消費する（2026-10-11追加）。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _consumePendingSelections();
    });
  }

  /// 身だしなみの仕立てへ移る前に開いていた会話を、語らいへ戻った時に開き直す（2026-11-06）。
  /// 開く深さは画面で決まる:
  /// - 横画面（[_isSplit]）: 会話・寄合を選び、右のメッセージ画面まで開く。
  /// - 縦画面で「アイコン＋寄合一覧」: 会話を選んで寄合一覧まで開く（メッセージ画面は開かない）。
  /// - 縦画面でそれ以外（寄合一覧の無い標準の一覧）: 全画面のメッセージ画面へ直接pushする。
  ///   寄合一覧の取得を待たない（取得が空だと黙ってやめる経路を通さない）。入場の動きは
  ///   `enterFromRight`で、設定の「画面遷移」に従う。
  /// 既に同じ会話が選ばれている時（状態が残っている時）は何もしない。
  Future<void> _reopenSavedChat(OpenChat saved) async {
    final dm = saved.dm;
    final group = saved.group;
    final ViewedConversation conversation = dm != null
        ? ViewedDm(dm.dmId)
        : ViewedGroup(group!.groupId);
    final roomsEnabled = dm?.roomsEnabled ?? group!.roomsEnabled;
    final alreadySelected = dm != null
        ? _selectedDm?.dmId == dm.dmId
        : _selectedGroup?.groupId == group!.groupId;
    // 寄合を覚え直す（メッセージ画面・寄合一覧は、最後に開いた寄合を読む）。
    await ref
        .read(lastOpenedRoomProvider.notifier)
        .setLastRoom(conversation, saved.roomId);
    if (!mounted) return;
    final inline =
        _isSplit ||
        (ref.read(_talksListLayoutStyleProviderForContext) ==
                TalksListLayoutStyle.iconSplit &&
            (roomsEnabled || _showIconSplitPeek));
    if (kDebugMode) {
      debugPrint(
        '[RESUME] restore ${saved.conversationId} room=${saved.roomId} '
        'inline=$inline alreadySelected=$alreadySelected split=$_isSplit',
      );
    }
    if (inline) {
      if (alreadySelected) return;
      if (dm != null) {
        _selectCategory(_TalksCategory.dm);
        await _openDirectMessage(dm);
      } else {
        _selectCategory(_TalksCategory.group);
        await _openGroup(group!);
      }
      return;
    }
    final router = ref.read(goRouterProvider);
    // 全画面のメッセージ画面へ入る時は、区切り線の幅の調整を終える（2026-12-22）。
    ref.read(iconSplitAdjustingProvider.notifier).set(false);
    if (dm != null) {
      _selectCategory(_TalksCategory.dm);
      router.push(
        '/chat/dm',
        extra: DmChatArgs(
          currentUser: widget.currentUser,
          dm: dm,
          roomId: saved.roomId,
          roomName: saved.roomName,
          showRoomTabBar: saved.showRoomTabBar,
          enterFromRight: true,
        ),
      );
    } else {
      _selectCategory(_TalksCategory.group);
      router.push(
        '/chat/group',
        extra: GroupChatArgs(
          currentUser: widget.currentUser,
          group: group!,
          roomId: saved.roomId,
          roomName: saved.roomName,
          showRoomTabBar: saved.showRoomTabBar,
          enterFromRight: true,
        ),
      );
    }
  }

  /// [pendingGroupSelectionProvider]/[pendingDmSelectionProvider]に既に
  /// 入っている値を、`build()`の`ref.listen`と同じ処理で開く。
  void _consumePendingSelections() {
    final group = ref.read(pendingGroupSelectionProvider);
    if (group != null) {
      ref.read(pendingGroupSelectionProvider.notifier).clear();
      _selectCategory(_TalksCategory.group);
      _openGroup(group, fullscreen: _takePendingFullscreen());
      return;
    }
    final dm = ref.read(pendingDmSelectionProvider);
    if (dm != null) {
      ref.read(pendingDmSelectionProvider.notifier).clear();
      _selectCategory(_TalksCategory.dm);
      _openDirectMessage(dm, fullscreen: _takePendingFullscreen());
      return;
    }
    final hit = ref.read(pendingMessageSearchHitProvider);
    if (hit != null) {
      ref.read(pendingMessageSearchHitProvider.notifier).clear();
      _openMessageSearchHit(hit);
    }
  }

  /// [_iconSplitCollapse]を明示的に変更する箇所（ドラッグ中の直接計算・
  /// タップ時のアニメーション・会話切り替え時のリセット）は、必ずこの
  /// メソッドを経由して[_iconSplitSwipeBackController]の`progress`も
  /// 同じ状態に同期させる（2026-09-14追加）。これを怠ると、次に
  /// メッセージ吹き出し上で右スワイプした際の中継（[_iconSplitSwipeBackController]
  /// 参照）が古い`progress`値から再開してしまい、実際の開閉状態と
  /// ズレて誤動作する。
  void _setIconSplitCollapse(double value) {
    final clamped = value.clamp(0.0, 1.0);
    _iconSplitCollapse.value = clamped;
    _iconSplitSwipeBackController.progress.value =
        (1 - clamped) * _iconSplitSwipeBackController.maxDrag;
  }

  /// 一対⇄広場の横スワイプ切り替え用（2026-08-09追加、`SwipeBackDetector`の
  /// 速度しきい値判定から`PageView`へ変更。手描きの速度判定だと片方向だけ
  /// ジェスチャーアリーナで負けて反応しないことがあった為、この用途では
  /// 双方向のスワイプ切り替えが実績豊富な`PageView`に任せる）。
  /// 「滑り」の塗りを、一対/広場のスワイプ（`PageView`）に追従させる位置（0が一対、1が広場。
  /// 止まっている間は`null`で、塗りが自前で滑る、2026-11-27）。
  final ValueNotifier<double?> _categorySlidePos = ValueNotifier(null);

  bool _onCategoryScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.horizontal) return false;
    if (n is ScrollEndNotification) {
      _categorySlidePos.value = null;
    } else if (n is ScrollUpdateNotification || n is ScrollStartNotification) {
      final extent = n.metrics.viewportDimension;
      if (extent > 0) {
        _categorySlidePos.value = (n.metrics.pixels / extent).clamp(0.0, 1.0);
      }
    }
    return false;
  }

  late PageController _categoryPageController = PageController(
    initialPage: _category.index,
  );

  /// [_categoryPageController]を[category]のページに合わせる。`PageView`が
  /// 表示中（`hasClients`）ならアニメーションで追従する。検索中などで
  /// `PageView`がツリーから外れている間は、後で再マウントされた時に古い
  /// `initialPage`で開いてトグルと一覧がズレる為、コントローラを
  /// `initialPage`付きで作り直す（2026-10-12追加）。
  void _syncCategoryPage(_TalksCategory category) {
    if (_categoryPageController.hasClients) {
      if (_categoryPageController.page?.round() != category.index) {
        _categoryPageController.animateToPage(
          category.index,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
      return;
    }
    _categoryPageController.dispose();
    _categoryPageController = PageController(initialPage: category.index);
  }

  /// `_category`を直接切り替え、[_categoryPageController]も合わせる。
  void _selectCategory(_TalksCategory category) {
    setState(() => _category = category);
    _syncCategoryPage(category);
  }

  /// 一対・広場を横断して検索する為の入力欄（2026-08-30追加）。
  final _searchController = TextEditingController();

  /// 寄合一覧が有る語らい⇄無い語らいの切り替えの動き（2026-11-26、コンピューターの左右分割）。
  /// 有る→無い: 前の語らいの寄合一覧だけが、左へスライドして消える（[_exitingKey]）。
  /// 無い→有る: 新しい語らいの寄合一覧が、左からスライドして現れる（[_entryKey]）。
  late final AnimationController _roomSlideCtl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    animationBehavior: AnimationBehavior.preserve,
  );
  bool _searchHolding = false;
  String? _exitingKey;
  String? _entryKey;
  String? _lastActiveKey;
  bool _lastActiveRooms = false;

  final _searchOverlay = OverlayPortalController();
  final _searchLink = LayerLink();
  final _searchBoxKey = GlobalKey();

  /// 長い検索欄の高さ。最初のフレームから位置を固定する為、測定前は標準値。
  double _searchFieldHeight = 56;

  /// 語らい一覧の幅（`build`で更新）。検索ボックスを寄合一覧の右端まで伸ばす長さの計算に使う。
  double _lastComputerListWidth = 260;

  /// 見出しが収まる最小幅の変化（未読バッジが付く・消える・件数の桁が変わる）に合わせて、
  /// 一覧の幅をスライドさせる（2026-12-06）。区切り線のドラッグは、この最小幅を動かさない
  /// ので、ドラッグ中の幅は、遅れずに追従する。
  late final AnimationController _minWidthAnim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  )..addListener(() => setState(() {}));
  double? _minWidthFrom;
  double? _minWidthTo;
  double? _minWidthTarget;

  /// [target]（その時点で必要な最小幅）へ向かう途中の値。最初の1回は、動かさずに[target]を返す。
  double _animatedMinWidth(double target) {
    if (_minWidthTarget == null) {
      _minWidthTarget = _minWidthFrom = _minWidthTo = target;
      return target;
    }
    if (target != _minWidthTarget) {
      _minWidthTarget = target;
      // `build`の最中に、アニメーションを始めない（始めの通知で`setState`が走る為）。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _minWidthFrom = _lerpMinWidth();
        _minWidthTo = _minWidthTarget;
        _minWidthAnim.forward(from: 0);
      });
    }
    return _lerpMinWidth();
  }

  double _lerpMinWidth() {
    final from = _minWidthFrom!;
    final to = _minWidthTo!;
    return from +
        (to - from) * Curves.easeOutCubic.transform(_minWidthAnim.value);
  }

  /// 置き物（元の位置の検索欄）の幅。寄合一覧が無い語らいで、浮いた検索欄をこの幅にする。
  double _searchPlaceholderWidth = 228;

  /// 検索欄の下端。寄合一覧の項目・区切り線は、ここから下に置く。
  double get _searchInset => _searchWide ? 12 + _searchFieldHeight : 0;

  /// 寄合一覧が有る語らいを表示していた間の、検索欄ぶんの余白と、寄合一覧のヘッダー領域の高さ。
  /// 寄合一覧が左へ収納される間は、この値で縦の位置を固定する（上へ上がってから消えない為）。
  double _lastWideSearchInset = 0;
  double? _lastWideHeaderZone;

  /// メッセージ内容検索のセッション（2026-09-12追加、検索欄を開いている間の
  /// 取得済みメッセージのメモ化キャッシュを持つ）。`_buildSearchResults`と
  /// `_buildIconRail`のインライン検索の両方で共用する（画面幅・向きで
  /// どちらか一方しか同時に表示されない為）。
  final _messageSearchSession = TalksMessageSearchSession();

  /// [_messageSearchSession]のデバウンス用タイマー。
  Timer? _messageSearchDebounce;

  /// 直近のメッセージ内容検索結果（2026-09-12追加）。`_onSearchTextChanged`が
  /// デバウンス後に更新する。
  List<MessageSearchHit> _messageMatches = const [];

  void _onSearchTextChanged() {
    setState(() {});
    _messageSearchDebounce?.cancel();
    final query = _searchController.text.trim();
    if (query.length < kMinMessageSearchQueryLength) {
      _messageSearchSession.clear();
      if (_messageMatches.isNotEmpty) {
        setState(() => _messageMatches = const []);
      }
      return;
    }
    _messageSearchDebounce = Timer(kMessageSearchDebounce, () async {
      // 個々の会話の取得失敗は`TalksMessageSearchSession`内で既に捕捉して
      // いるが、念のためここでも捕捉し、予期しない例外で検索欄が無反応の
      // ままにならないようにする（2026-09-13追加）。
      List<MessageSearchHit> hits;
      try {
        hits = await _messageSearchSession.search(
          query: query,
          currentUserId: widget.currentUser.userId,
          directMessages: _lastDirectMessages,
          groups: _lastGroups,
          blockedIds: _lastBlockedIds,
          dmRepository: ref.read(directMessageRepositoryProvider),
          groupRepository: ref.read(groupRepositoryProvider),
          cacheManager: ref.read(chatRoomMessageCacheManagerProvider),
        );
      } catch (error, stackTrace) {
        debugPrint('メッセージ検索に失敗: $error\n$stackTrace');
        hits = const [];
      }
      if (!mounted || _searchController.text.trim() != query) return;
      setState(() => _messageMatches = hits);
    });
  }

  /// [_onSearchTextChanged]がデバウンス後の検索実行時に参照する、直近の
  /// build()時点の一対・広場・ブロック一覧のスナップショット（2026-09-12
  /// 追加）。`build()`はStreamBuilderのネストの奥で組み立てられる為、
  /// デバウンスタイマーのコールバック（build()の外）から直接参照出来る
  /// 場所にキャッシュしておく。
  List<DirectMessage> _lastDirectMessages = const [];
  List<Group> _lastGroups = const [];
  Set<String> _lastBlockedIds = const {};

  @override
  void dispose() {
    _roomSlideCtl.dispose();
    _categorySlidePos.dispose();
    _categoryPageController.dispose();
    _searchController.dispose();
    _messageSearchDebounce?.cancel();
    _iconSplitCollapse.dispose();
    _iconSplitCollapseAnimController.dispose();
    _iconSplitSwipeBackController.dispose();
    _chatExpandCollapse.dispose();
    _minWidthAnim.dispose();
    _chatExpandAnimController.dispose();
    _chatExpandedSwipeBackController.dispose();
    super.dispose();
  }

  /// [_buildIconSplitPane]の寄合一覧（＋アイコン列）を右にドラッグして開き
  /// 直す時のハンドラ（2026-09-12追加）。[InteractiveSwipeBackTransition]の
  /// 「戻る」ドラッグと同じ設計で、ドラッグ中は指の位置にリアルタイムに
  /// 追従し、離した時点の速度／位置で開く・畳んだままを確定してアニメーション
  /// で収束させる。「畳む」操作自体はメッセージ画面のクリック専用
  /// （`onExpandTap`）にした為、[_iconSplitDragEnabled]が立っている
  /// （＝既に畳まれている）時しか反応しない。
  /// 畳む時に隠す幅（アイコン列＋区切り線＋寄合一覧、今の幅設定に応じる）。
  double _iconSplitCollapseWidthNow() {
    final widths = iconSplitWidths(
      scale: ref.read(animatedTextScaleProvider),
      screenWidth: MediaQuery.sizeOf(context).width,
      layout: ref.read(iconSplitLayoutProvider),
      showPeek: true,
    );
    return widths.rail + kIconSplitHandleWidth + widths.list;
  }

  void _handleIconSplitDragStart(DragStartDetails details) {
    _iconSplitDragEnabled = _iconSplitCollapse.value > 0;
    if (!_iconSplitDragEnabled) return;
    _iconSplitCollapseAnimController.stop();
    _iconSplitCollapseDragCumulative =
        _iconSplitCollapse.value * _iconSplitCollapseWidthNow();
  }

  void _handleIconSplitDragUpdate(DragUpdateDetails details) {
    if (!_iconSplitDragEnabled) return;
    // 左ドラッグ（dx負）で畳む＝progress増加、右ドラッグ（dx正）で開く＝
    // progress減少という向きにする為、dxを引く。
    // 左右反転中も向きは変えない（吹き出し上の左スワイプ＝返信・右スワイプ＝戻る、と
    // 衝突しない為、2026-11-01）。
    _iconSplitCollapseDragCumulative -= details.delta.dx;
    _setIconSplitCollapse(
      _iconSplitCollapseDragCumulative / _iconSplitCollapseWidthNow(),
    );
  }

  void _handleIconSplitDragEnd(DragEndDetails details) {
    if (!_iconSplitDragEnabled) return;
    final velocity = details.primaryVelocity ?? 0;
    final bool collapse;
    if (velocity <= -kSwipeGestureVelocityThreshold) {
      collapse = true;
    } else if (velocity >= kSwipeGestureVelocityThreshold) {
      collapse = false;
    } else {
      collapse = _iconSplitCollapse.value >= 0.5;
    }
    _animateIconSplitCollapse(collapse ? 1.0 : 0.0);
  }

  void _animateIconSplitCollapse(double target) {
    final start = _iconSplitCollapse.value;
    final fraction = (target - start).abs();
    final duration = Duration(
      milliseconds: (popSlideDuration.inMilliseconds * fraction).round().clamp(
        120,
        popSlideDuration.inMilliseconds,
      ),
    );
    _iconSplitCollapseAnimController
      ..duration = duration
      ..value = 0;
    final animation = Tween<double>(begin: start, end: target).animate(
      CurvedAnimation(
        parent: _iconSplitCollapseAnimController,
        curve: popSlideCurve,
      ),
    );
    void listener() => _setIconSplitCollapse(animation.value);
    animation.addListener(listener);
    _iconSplitCollapseAnimController.forward().whenCompleteOrCancel(
      () => animation.removeListener(listener),
    );
  }

  /// [_setIconSplitCollapse]と同じ設計（2026-11-23追加）。[_chatExpandCollapse]
  /// を明示的に変更する箇所は、必ずこのメソッドを経由して
  /// [_chatExpandedSwipeBackController]の`progress`も同じ状態に同期させる。
  void _setChatExpandCollapse(double value) {
    final clamped = value.clamp(0.0, 1.0);
    _chatExpandCollapse.value = clamped;
    _chatExpandedSwipeBackController.progress.value =
        (1 - clamped) * _chatExpandedSwipeBackController.maxDrag;
  }

  /// [_handleIconSplitDragStart]/[_handleIconSplitDragUpdate]/
  /// [_handleIconSplitDragEnd]と同じ設計（2026-11-23追加）。`standard`
  /// レイアウトの会話ペイン全体をドラッグして、語らい一覧の表示・全画面
  /// 表示を指の位置にリアルタイムに追従させる。「畳む」操作自体はメッセージ
  /// 画面のタップ専用（[_showIconSplitExpandOnTap]）にした為、
  /// [_chatExpandDragEnabled]が立っている（＝既に畳まれている）時しか
  /// 反応しない。
  void _handleChatExpandDragStart(DragStartDetails details) {
    _chatExpandDragEnabled = _chatExpandCollapse.value > 0;
    if (!_chatExpandDragEnabled) return;
    _chatExpandAnimController.stop();
    _chatExpandDragCumulative =
        _chatExpandCollapse.value * _lastComputerListWidth;
  }

  void _handleChatExpandDragUpdate(DragUpdateDetails details) {
    if (!_chatExpandDragEnabled) return;
    // 左ドラッグ（dx負）で畳む＝progress増加、右ドラッグ（dx正）で開く＝
    // progress減少という向きにする為、dxを引く（[_handleIconSplitDragUpdate]
    // と同じ向き）。
    _chatExpandDragCumulative -= details.delta.dx;
    _setChatExpandCollapse(_chatExpandDragCumulative / _lastComputerListWidth);
  }

  void _handleChatExpandDragEnd(DragEndDetails details) {
    if (!_chatExpandDragEnabled) return;
    final velocity = details.primaryVelocity ?? 0;
    final bool collapse;
    if (velocity <= -kSwipeGestureVelocityThreshold) {
      collapse = true;
    } else if (velocity >= kSwipeGestureVelocityThreshold) {
      collapse = false;
    } else {
      collapse = _chatExpandCollapse.value >= 0.5;
    }
    _animateChatExpandCollapse(collapse ? 1.0 : 0.0);
  }

  /// [_animateIconSplitCollapse]と同じ設計。
  void _animateChatExpandCollapse(double target) {
    final start = _chatExpandCollapse.value;
    final fraction = (target - start).abs();
    final duration = Duration(
      milliseconds: (popSlideDuration.inMilliseconds * fraction).round().clamp(
        120,
        popSlideDuration.inMilliseconds,
      ),
    );
    _chatExpandAnimController
      ..duration = duration
      ..value = 0;
    final animation = Tween<double>(begin: start, end: target).animate(
      CurvedAnimation(parent: _chatExpandAnimController, curve: popSlideCurve),
    );
    void listener() => _setChatExpandCollapse(animation.value);
    animation.addListener(listener);
    _chatExpandAnimController.forward().whenCompleteOrCancel(
      () => animation.removeListener(listener),
    );
  }

  /// 承認待ちの一対・広場を選択中の場合の会話ペイン（2026-08-05追加）。
  /// `_selectedDm`/`_selectedGroup`と異なり、選択した時点で組み立てた
  /// `ChatScreen`（`disabled: true`）そのものをそのまま保持する。承認待ちの
  /// 間は実データが読めず、内容が更新されることも無い為、`_selectedDm`/
  /// `_selectedGroup`のような「最新スナップショットへの再解決」は不要。
  Widget? _selectedPendingScreen;

  /// モバイルに限らず、縦表示（幅より高さの方が大きい）の場合は常に
  /// 横スクロールタブバー（[RoomTabBar]）でのドリルダウン表示にする
  /// （2026-08-04追加。以前は幅のみで判定しており、幅が広いタブレット等を
  /// 縦持ちにしても分割表示のままになっていた）。
  bool get _isSplit => isTalksSplitLayout(context);

  /// [_isSplit]（横画面）かどうかで、縦画面用・横画面用のどちらの語らい
  /// 一覧レイアウト設定（[TalksListLayoutStyle]）を読み書きするか選ぶ
  /// （2026-11-23追加）。タブレットは縦画面・横画面で見た目の最適解が
  /// 異なる為、ナビチップの揃え（`alignment`/`wideAlignment`）と同じ
  /// 考え方で、画面幅いっぱいに見える向きごとに別々に保存する。
  ProviderListenable<TalksListLayoutStyle>
  get _talksListLayoutStyleProviderForContext => _isSplit
      ? talksListLayoutStyleWideProvider
      : talksListLayoutStyleProvider;

  /// [_buildIconSplitPane]（`TalksListLayoutStyle.iconSplit`）で、寄合一覧の
  /// 右隣にメッセージ画面本体も同時表示する「3ブロック表示」を使うか
  /// （2026-09-12追加）。タブレット・コンピューター相当の端末でのみtrueに
  /// なる（[kIconSplitPeekBreakpoint]は`platform_info.dart`の
  /// `kTabletShortestSideThreshold`と同じ600を踏襲した値、コメント参照）。
  /// [_openDirectMessage]/[_openGroup]が「寄合を複数化していない会話でも
  /// ローカル表示にするか」の判定にも使うため、`_buildIconSplitPane`内だけに
  /// 閉じていたローカル変数から昇格させた。
  ///
  /// 判定は論理サイズの短辺（`shortestSide`）で行う（2026-09-14修正）。
  /// 以前は`size.width >= kIconSplitPeekBreakpoint && size.height > size.width`
  /// （＝縦表示限定）としており、iPadを横向きにすると常にfalseになって
  /// この3ブロック表示自体に到達出来ない不具合があった（横向きでは
  /// `size.width`が最長辺になる為）。タブレット判定は向きに関わらず
  /// 短辺で行うのが正しく（`classifyDevice`の`kTabletShortestSideThreshold`
  /// と同じ考え方）、この修正で横向きのタブレットも対象になる一方、
  /// 横向きの大型スマホ（短辺＝縦の高さが600未満）は引き続き対象外のまま
  /// になる。
  bool get _showIconSplitPeek {
    return MediaQuery.sizeOf(context).shortestSide >= kIconSplitPeekBreakpoint;
  }

  /// [_showIconSplitPeek]が真の3ブロック表示中、メッセージ画面をクリックして
  /// 寄合一覧ごと畳み全画面化する機能を使うかどうか（2026-09-15追加）。
  /// コンピューター（`classifyDevice`が[DeviceClass.computer]）では、
  /// メッセージ画面をクリックしただけで意図せず全画面化してしまうという
  /// ユーザー報告を受け無効化する。タブレットはモバイル相当として引き続き
  /// 対象に含める（ユーザー確認済み）。[_showIconSplitPeek]自体（3ブロック
  /// 表示にするかどうか）はこの変更と独立で変えない。左ドラッグでの畳み込み
  /// （`_handleIconSplitDragStart`等）はクリックとは別経路のため影響しない。
  bool get _showIconSplitExpandOnTap =>
      classifyDevice(context) != DeviceClass.computer;

  /// [_buildIconSplitPane]の3ブロック表示で、選択中の語らいアイコンを再タップ
  /// した時に全画面表示へ畳むか（2026-10-07追加）。メッセージ画面クリックでの
  /// 全画面化（[_showIconSplitExpandOnTap]）と同じくタブレットのみ。
  bool get _iconSplitExpandActive =>
      ref.read(_talksListLayoutStyleProviderForContext) ==
          TalksListLayoutStyle.iconSplit &&
      _showIconSplitPeek &&
      _showIconSplitExpandOnTap;

  /// 分割表示でこのセッション中に一度でも開いた会話（`'dm-$dmId'`/
  /// `'group-$groupId'`）を挿入順に記録する（2026-08-20追加、語らい切り替え
  /// ラグの解消）。[_buildDetailPane]がこの集合の全件を`IndexedStack`で
  /// 裏側に保持し続けることで、別の会話に切り替えて戻ってきてもChatScreenの
  /// 作り直し（Firestore購読のやり直し）が起きなくなる。会話が削除されると
  /// [_buildDetailPane]が集合から取り除く。上限は設けない（ページ再読み込み
  /// でリセットされるため許容、ユーザー確認済み）。
  final LinkedHashSet<String> _visitedConversationKeys =
      LinkedHashSet<String>();

  /// 現在の表示位置（戻る・進むの履歴の1件、2026-10-06追加）。選択中の会話の
  /// 寄合がまだ分からない間（チャット本体が`setLastRoom`する前）はnullを返し、
  /// 記録を見送る（1回の操作が「寄合なし」「寄合あり」の2件になるのを防ぐ）。
  _TalksLocation? _currentLocation(Map<String, String> lastRooms) {
    final ViewedConversation? conversation = _selectedDm != null
        ? ViewedDm(_selectedDm!.dmId)
        : _selectedGroup != null
        ? ViewedGroup(_selectedGroup!.groupId)
        : null;
    final roomId = conversation == null
        ? null
        : lastOpenedRoomIn(lastRooms, conversation);
    if (conversation != null && roomId == null) return null;
    return _TalksLocation(
      category: _category,
      dmId: _selectedDm?.dmId,
      groupId: _selectedGroup?.groupId,
      roomId: roomId,
    );
  }

  /// 履歴上の位置へ表示を戻す（カテゴリ・会話の選択・その会話の寄合）。
  void _applyLocation(_TalksLocation location) {
    setState(() {
      _category = location.category;
      _selectedPendingScreen = null;
      _selectedDm = location.dmId == null
          ? null
          : _lastDirectMessages.firstWhereOrNull(
              (d) => d.dmId == location.dmId,
            );
      _selectedGroup = location.groupId == null
          ? null
          : _lastGroups.firstWhereOrNull((g) => g.groupId == location.groupId);
    });
    _syncCategoryPage(location.category);
    final roomId = location.roomId;
    final ViewedConversation? conversation = location.dmId != null
        ? ViewedDm(location.dmId!)
        : location.groupId != null
        ? ViewedGroup(location.groupId!)
        : null;
    if (conversation != null && roomId != null) {
      ref
          .read(lastOpenedRoomProvider.notifier)
          .setLastRoom(conversation, roomId);
      ref
          .read(roomSelectionRequestProvider.notifier)
          .request(conversation, roomId);
    }
  }

  /// 一対/広場タブを切り替える（タブ見出しのタップ用）。承認待ちペイン
  /// （[_selectedPendingScreen]）は表示中のタブに紐づくため、切り替え時に
  /// クリアする（2026-08-05追加）。`_categoryPageController`がまだ
  /// 該当ページを表示していなければアニメーションで追従させる
  /// （2026-08-09追加、スワイプ側の[_handleCategoryPageChanged]と役割分担）。
  void _setCategory(_TalksCategory category) {
    setState(() {
      _category = category;
      _selectedPendingScreen = null;
    });
    _syncCategoryPage(category);
  }

  /// `_categoryPageController`のスワイプでページが確定した時に呼ばれる
  /// （2026-08-09追加）。[_setCategory]と異なり、既にその位置までページが
  /// 動き終えているためコントローラのアニメーションは行わない。
  void _handleCategoryPageChanged(int index) {
    setState(() {
      _category = _TalksCategory.values[index];
      _selectedPendingScreen = null;
    });
  }

  /// 開いている友達申請のid（一覧の箱の選択表示用、2026-11-17）。
  String? _selectedPendingRequestId;

  bool _isPendingSelected(FriendRequest request) =>
      _selectedPendingScreen != null &&
      _selectedPendingRequestId == request.requestId;

  /// 友達申請（届いた・送った）の一覧の箱。普段の一対と同じ箱で描き、未読数の代わりに
  /// 「!」を出す。承認・拒否などの中身は、開いたメッセージ画面のバナーに出す（2026-11-17）。
  Widget _pendingRequestTile(FriendRequest request, {required bool compact}) {
    final dm = DirectMessage.pendingFrom(request);
    void open() => _openFriendRequest(request, split: !compact && _isSplit);
    if (compact) {
      return _DirectMessageIconTile(
        currentUser: widget.currentUser,
        dm: dm,
        unreadCount: 0,
        pinned: false,
        muted: false,
        selected: _isPendingSelected(request),
        onTap: open,
        pendingRequest: request,
      );
    }
    return DirectMessageTile(
      currentUser: widget.currentUser,
      dm: dm,
      pinned: false,
      muted: false,
      unreadCount: 0,
      selected: _isPendingSelected(request),
      onTap: open,
      pendingRequest: request,
    );
  }

  /// 友達申請の箱を押した時の、メッセージ画面（承認前は一対が存在せず、メッセージは
  /// 空・送信不可の画面にバナーだけを出す）。届いた申請は、バナーで承認・拒否できる。
  /// [split]なら一覧を見せたまま右のペインに、そうでなければ別ページで開く。
  void _openFriendRequest(FriendRequest request, {required bool split}) {
    final strings = ref.read(appStringsProvider);
    final currentUserId = widget.currentUser.userId;
    // 呼び名が分かれば呼び名、分からなければ最後の手段としてSeed（2026-12-10）。
    final otherUserId = request.fromUserId == currentUserId
        ? request.toUserId
        : request.fromUserId;
    final titleText =
        aliasOf(ref.read(myContactAliasesProvider).value, otherUserId) ??
        '@${request.otherRhingSeed(currentUserId)}';
    final incoming = request.toUserId == currentUserId;
    // 狭い画面で、保留中の画面（下で`push`する[screen]）の`Route`。承認後に一対の画面を
    // 開いたあと、これを取り除く（一覧を経由せずに入れ替える）。
    Route<void>? pendingRoute;
    final banner = incoming
        ? _FriendRequestDecisionBanner(
            request: request,
            onDone: (accepted) => unawaited(
              _finishFriendRequest(
                request,
                accepted: accepted,
                split: split,
                pendingRoute: () => pendingRoute,
              ),
            ),
          )
        : _PendingApprovalBanner(
            message: strings.friendRequestOutgoingSubtitle,
          );
    final screen = ChatScreen(
      title: titleText,
      currentUserId: currentUserId,
      isDm: true,
      messagesStream: Stream.value(const <Message>[]),
      onSend:
          (
            _, {
            silent = false,
            replyTo,
            mentions = MessageMentions.none,
            sendAt,
          }) async {},
      disabled: true,
      banner: banner,
    );
    if (split) {
      // 承認前はdirectMessagesドキュメント自体が存在せず実データの寄合は持てない
      // （firestore.rulesで承認後の作成のみ許可）。寄合一覧の列は出さず、寄合機能がオフの
      // 一対と同じ、メッセージ画面だけを見せる（2026-12-10、ユーザー指示）。
      _selectedPendingRequestId = request.requestId;
      _selectPendingScreen(screen);
    } else {
      // 承認待ち画面は常にメッセージが空（吹き出しが無い＝全面が余白）で、通常の
      // 語らいのように吹き出し上の右スワイプで戻る仕組みが機能する余地が無い。通常の
      // 一対・広場（app_router.dartの`slideDetailPage`）と同じ、指追従の右スワイプ
      // 戻る＋画面右外からのスライドインを`slideBackRoute`で適用する
      // （2026-08-12追加、2026-09-12にインタラクティブなスライドへ変更）。
      final route = slideBackRoute<void>(builder: (context) => screen);
      pendingRoute = route;
      Navigator.of(context).push(route);
    }
  }

  /// 友達申請の承認・拒否が終わった後（2026-11-17）。承認なら、できた一対のメッセージ画面を
  /// そのまま開く（語らい一覧へ戻さない）。一対は`respondFriendRequest`が作り終えてから返る。
  /// 取れなかった・拒否の時は、従来どおり保留中の画面を閉じる。一対の画面の開き方（分割・
  /// アイコン＋寄合一覧・狭い画面）は[_openDirectMessage]に任せる。
  Future<void> _finishFriendRequest(
    FriendRequest request, {
    required bool accepted,
    required bool split,
    required Route<void>? Function() pendingRoute,
  }) async {
    if (!mounted) return;
    DirectMessage? dm;
    if (accepted) {
      try {
        // 一対のidは友達申請のidと同じ組み立て（`FriendRequest.idFor`）。
        dm = await ref
            .read(directMessageRepositoryProvider)
            .getDirectMessage(request.requestId);
      } catch (e) {
        debugPrint('[ROOMS] open accepted dm failed: $e');
      }
      if (!mounted) return;
    }
    if (split) {
      setState(() => _selectedPendingRequestId = null);
      if (dm != null) {
        await _openDirectMessage(dm);
      } else {
        _selectPendingScreen(null);
      }
      return;
    }
    final route = pendingRoute();
    if (dm == null) {
      if (route != null && route.isActive) {
        route.navigator?.pop();
      } else {
        Navigator.of(context).maybePop();
      }
      return;
    }
    await _openDirectMessage(dm);
    // 一対の画面を上に開いたあと、下の保留中の画面だけを取り除く（一覧を映さない）。
    if (route != null && route.isActive) {
      route.navigator?.removeRoute(route);
    }
  }

  /// 承認待ちの一対・広場のタイルをタップした時、分割表示なら一覧を
  /// 表示したまま右側のペインにその場で表示する（2026-08-05追加。
  /// 別ページを開く従来挙動は、分割表示ではない狭い画面でのみ使う）。
  ///
  /// [screen]がnullなら、表示中の承認待ちの画面を閉じる（承認された・却下を
  /// 削除した時、2026-10-13）。選択中の会話には触れない。
  void _selectPendingScreen(Widget? screen) {
    setState(() {
      if (screen != null) {
        _selectedDm = null;
        _selectedGroup = null;
      }
      _selectedPendingScreen = screen;
    });
  }

  /// [pendingChatFullscreenProvider]（通知のタップ用）を読んで消す。
  bool _takePendingFullscreen() {
    final value = ref.read(pendingChatFullscreenProvider);
    if (value) ref.read(pendingChatFullscreenProvider.notifier).set(false);
    return value;
  }

  /// [fullscreen]がtrueなら、アイコン＋寄合一覧のレイアウトで会話を「選択」するだけで
  /// 止めず、チャット画面を直接開く（通知のタップ、2026-11-12）。アイコン＋寄合一覧では
  /// 会話を選択した状態にして、寄合のタブバー無しの見た目で開く（寄合一覧から開いた時と
  /// 同じ）。分割表示・タブレットの同時表示では、選択するだけでチャット本体が見えるので、
  /// 従来どおり。
  Future<void> _openDirectMessage(
    DirectMessage dm, {
    bool fullscreen = false,
  }) async {
    if (fullscreen && !_isSplit && !_showIconSplitPeek) {
      // アイコン＋寄合一覧のレイアウト（複数寄合の会話）では、その会話を選択した状態
      // （戻った時に寄合一覧が出る）にした上で、寄合一覧の寄合をタップして開いた時と
      // 同じ見た目（寄合のタブバー無し）のチャット画面を開く。
      final iconSplit =
          dm.roomsEnabled &&
          ref.read(_talksListLayoutStyleProviderForContext) ==
              TalksListLayoutStyle.iconSplit;
      if (iconSplit) {
        _setIconSplitCollapse(0);
        setState(() {
          _selectedDm = dm;
          _selectedPendingScreen = null;
        });
      }
      await _pushDmRoomFullscreen(dm, showRoomTabBar: !iconSplit);
      return;
    }
    // 縦表示のアイコン＋寄合一覧レイアウト（`TalksListLayoutStyle.iconSplit`）
    // では、複数寄合モードの会話は広い画面の分割表示と同じく選択状態にして
    // 右側に寄合一覧を出す。タブレット・コンピューター縦表示
    // （[_showIconSplitPeek]）では単一モードの会話もアイコン列を残したまま
    // その場でチャット本体のみ表示する。一方スマホ幅×単一モードは右ペインを
    // 経由する意味が無い為、[_isSplit]でない狭い画面の従来経路と同じく
    // フルスクリーン遷移する（2026-09-16修正、[_openMessageSearchHit]と同じ
    // 条件に統一。2026-09-15に一度`roomsEnabled`の判定が誤って落ち、スマホ幅
    // でも単一モードがインライン表示になってしまう回帰が入っていた）。
    final useIconSplitSelection =
        !_isSplit &&
        (dm.roomsEnabled || _showIconSplitPeek) &&
        ref.read(_talksListLayoutStyleProviderForContext) ==
            TalksListLayoutStyle.iconSplit;
    if (_isSplit || useIconSplitSelection) {
      // 既にこの一対が選択中（＝寄合一覧が表示済み）のアイコンを、モバイル幅
      // （[_showIconSplitPeek]がfalse、チャット本体を同時表示しないため
      // タップの2回目に意味がある）でもう一度タップした場合は、選択のやり
      // 直しではなく選択中の寄合へ直接フルスクリーン遷移する（2026-09-26
      // 追加のUX改善、要望「アイコン2回タップで開く」）。
      if (!_showIconSplitPeek &&
          !_isSplit &&
          _selectedDm?.dmId == dm.dmId &&
          dm.roomsEnabled) {
        await _pushDmRoomFullscreen(dm, showRoomTabBar: false);
        return;
      }
      // タブレットで選択中の一対のアイコンを再タップしたら、選択中の寄合の
      // メッセージ画面を全画面表示する（2026-10-07、ユーザー指示）。
      if (_iconSplitExpandActive && _selectedDm?.dmId == dm.dmId) {
        _animateIconSplitCollapse(1.0);
        return;
      }
      // 別の会話に切り替えたら、直前の会話で畳んでいた状態
      // （[_iconSplitCollapse]）を引き継がず、寄合一覧から見せ直す
      // （2026-09-12追加）。
      _setIconSplitCollapse(0);
      setState(() {
        _selectedDm = dm;
        _selectedPendingScreen = null;
      });
      return;
    }
    // 狭い画面では、複数モードでも寄合一覧のドリルダウン画面を経由せず、
    // 直接チャット画面へ遷移する。寄合の切り替えはチャット画面上部の横
    // スクロールタブバー（`RoomTabBar`）から行う（2026-08-03変更、以前は
    // 複数モードのみ`/chat/dm-rooms`を経由していた）。
    await _pushDmRoomFullscreen(dm);
  }

  /// [dm]のチャット画面へフルスクリーン遷移する。開く寄合は、この一対で
  /// 最後に開いていた寄合（[lastOpenedRoomProvider]）が実在すればそれを、
  /// 無ければ一番上（最古）の寄合を使う（2026-09-26変更、以前は常に
  /// 一番上の寄合へ決め打ちしていた）。
  ///
  /// [showRoomTabBar]は寄合タブバーを出すか。アイコン＋寄合一覧モードの
  /// 2回目タップ（寄合一覧サイドバーが別にある文脈）ではfalseにして、
  /// 寄合一覧の寄合をタップして開いた画面と同じ見た目にする（2026-10-04）。
  Future<void> _pushDmRoomFullscreen(
    DirectMessage dm, {
    bool showRoomTabBar = true,
  }) async {
    final rooms = await ref
        .read(directMessageRepositoryProvider)
        .watchRooms(dmId: dm.dmId, userId: widget.currentUser.userId)
        .first;
    // 健全な一対は常に1件以上の寄合を持つため、空になるのは移行漏れ等の
    // 壊れたデータのみ（`DirectMessageRepository.getOrCreateDirectMessage`の
    // 自己修復ロジック参照）。その場合は遷移をあきらめる。
    if (rooms.isEmpty) {
      // 黙って何も起きないと原因が分からないため、見せて記録する（2026-11-17）。
      debugPrint('[ROOMS] open dm failed: no rooms dm=${dm.dmId}');
      if (mounted) {
        final overlay = Overlay.maybeOf(context);
        if (overlay != null) {
          showAutoDismissBannerIn(
            overlay,
            message: ref.read(appStringsProvider).roomsLoadFailed,
          );
        }
      }
      return;
    }
    final lastRoomId = ref
        .read(lastOpenedRoomProvider.notifier)
        .lastRoomFor(ViewedDm(dm.dmId));
    final targetRoomId =
        (lastRoomId != null && rooms.any((r) => r.roomId == lastRoomId))
        ? lastRoomId
        : rooms.first.roomId;
    final roomName =
        rooms.firstWhereOrNull((r) => r.roomId == targetRoomId)?.name ??
        ref.read(appStringsProvider).roomDefaultName;
    final override = widget.onOpenDmFullscreen;
    if (override != null) {
      override(dm, targetRoomId, roomName);
      return;
    }
    // 全画面のメッセージ画面へ入る時は、区切り線の幅の調整を終える（2026-12-22）。
    ref.read(iconSplitAdjustingProvider.notifier).set(false);
    ref
        .read(goRouterProvider)
        .push(
          '/chat/dm',
          extra: DmChatArgs(
            currentUser: widget.currentUser,
            dm: dm,
            roomId: targetRoomId,
            roomName: roomName,
            showRoomTabBar: showRoomTabBar,
            enterFromRight: true,
          ),
        );
  }

  Future<void> _openGroup(Group group, {bool fullscreen = false}) async {
    // [_openDirectMessage]と同じ（通知のタップ）。
    if (fullscreen && !_isSplit && !_showIconSplitPeek) {
      final iconSplit =
          group.roomsEnabled &&
          ref.read(_talksListLayoutStyleProviderForContext) ==
              TalksListLayoutStyle.iconSplit;
      if (iconSplit) {
        _setIconSplitCollapse(0);
        setState(() {
          _selectedGroup = group;
          _selectedPendingScreen = null;
        });
      }
      await _pushGroupRoomFullscreen(group, showRoomTabBar: !iconSplit);
      return;
    }
    // [_openDirectMessage]と同じ理由（2026-09-11追加、2026-09-12更新、
    // 2026-09-16修正）。
    final useIconSplitSelection =
        !_isSplit &&
        (group.roomsEnabled || _showIconSplitPeek) &&
        ref.read(_talksListLayoutStyleProviderForContext) ==
            TalksListLayoutStyle.iconSplit;
    if (_isSplit || useIconSplitSelection) {
      // [_openDirectMessage]と同じ理由（2026-09-12追加、2026-09-26に2回目
      // タップの直接遷移を追加）。
      if (!_showIconSplitPeek &&
          !_isSplit &&
          _selectedGroup?.groupId == group.groupId &&
          group.roomsEnabled) {
        await _pushGroupRoomFullscreen(group, showRoomTabBar: false);
        return;
      }
      // [_openDirectMessage]と同じ（2026-10-07）。
      if (_iconSplitExpandActive && _selectedGroup?.groupId == group.groupId) {
        _animateIconSplitCollapse(1.0);
        return;
      }
      _setIconSplitCollapse(0);
      setState(() {
        _selectedGroup = group;
        _selectedPendingScreen = null;
      });
      return;
    }
    // [_openDirectMessage]と同じ理由。
    await _pushGroupRoomFullscreen(group);
  }

  /// [_pushDmRoomFullscreen]の広場版（2026-09-26追加）。
  Future<void> _pushGroupRoomFullscreen(
    Group group, {
    bool showRoomTabBar = true,
  }) async {
    final rooms = await ref
        .read(groupRepositoryProvider)
        .watchRooms(groupId: group.groupId, userId: widget.currentUser.userId)
        .first;
    // [_pushDmRoomFullscreen]と同じ理由。
    if (rooms.isEmpty) return;
    final lastRoomId = ref
        .read(lastOpenedRoomProvider.notifier)
        .lastRoomFor(ViewedGroup(group.groupId));
    final targetRoomId =
        (lastRoomId != null && rooms.any((r) => r.roomId == lastRoomId))
        ? lastRoomId
        : rooms.first.roomId;
    final roomName =
        rooms.firstWhereOrNull((r) => r.roomId == targetRoomId)?.name ??
        ref.read(appStringsProvider).roomDefaultName;
    // 全画面のメッセージ画面へ入る時は、区切り線の幅の調整を終える（2026-12-22）。
    ref.read(iconSplitAdjustingProvider.notifier).set(false);
    ref
        .read(goRouterProvider)
        .push(
          '/chat/group',
          extra: GroupChatArgs(
            currentUser: widget.currentUser,
            group: group,
            roomId: targetRoomId,
            roomName: roomName,
            showRoomTabBar: showRoomTabBar,
            enterFromRight: true,
          ),
        );
  }

  /// 語らい検索のメッセージ内容一致（[MessageSearchHit]）をタップした時に
  /// 開く（2026-09-12追加）。[_openDirectMessage]/[_openGroup]と同じ
  /// 分割表示・アイコン+寄合一覧の判定を踏襲するが、メッセージ内容検索は
  /// 会話が持つ全寄合が対象（2026-09-14変更）なため、`topRoomId`解決を
  /// 経由せず必ず[hit.roomId]（＝実際にヒットした寄合）を直接開く。
  /// 該当メッセージまでのジャンプ＆ハイライトは[pendingMessageJumpProvider]
  /// 経由で`ChatScreen`側に伝える（`chat_navigation_providers.dart`参照）。
  /// 分割表示の場合は`_DmDetailWithRoomsState`/`_GroupDetailWithRoomsState`
  /// 側も同じ状態を監視して選択中の寄合を[hit.roomId]へ切り替える。
  Future<void> _openMessageSearchHit(MessageSearchHit hit) async {
    final conversation = hit.isDm
        ? ViewedDm(hit.dm!.dmId)
        : ViewedGroup(hit.group!.groupId);
    final roomsEnabled = hit.isDm
        ? hit.dm!.roomsEnabled
        : hit.group!.roomsEnabled;
    final useIconSplitSelection =
        !_isSplit &&
        (roomsEnabled || _showIconSplitPeek) &&
        ref.read(_talksListLayoutStyleProviderForContext) ==
            TalksListLayoutStyle.iconSplit;

    ref
        .read(pendingMessageJumpProvider.notifier)
        .set(conversation, hit.message.messageId, hit.roomId);

    if (_isSplit || useIconSplitSelection) {
      _setIconSplitCollapse(0);
      setState(() {
        if (hit.isDm) {
          _category = _TalksCategory.dm;
          _selectedDm = hit.dm;
          _selectedGroup = null;
        } else {
          _category = _TalksCategory.group;
          _selectedGroup = hit.group;
          _selectedDm = null;
        }
        _selectedPendingScreen = null;
      });
      return;
    }

    if (hit.isDm) {
      final dm = hit.dm!;
      final rooms = await ref
          .read(directMessageRepositoryProvider)
          .watchRooms(dmId: dm.dmId, userId: widget.currentUser.userId)
          .first;
      final roomName =
          rooms.firstWhereOrNull((r) => r.roomId == hit.roomId)?.name ??
          ref.read(appStringsProvider).roomDefaultName;
      // 全画面のメッセージ画面へ入る時は、区切り線の幅の調整を終える（2026-12-22）。
      ref.read(iconSplitAdjustingProvider.notifier).set(false);
      ref
          .read(goRouterProvider)
          .push(
            '/chat/dm',
            extra: DmChatArgs(
              currentUser: widget.currentUser,
              dm: dm,
              roomId: hit.roomId,
              roomName: roomName,
              enterFromRight: true,
            ),
          );
    } else {
      final group = hit.group!;
      final rooms = await ref
          .read(groupRepositoryProvider)
          .watchRooms(groupId: group.groupId, userId: widget.currentUser.userId)
          .first;
      final roomName =
          rooms.firstWhereOrNull((r) => r.roomId == hit.roomId)?.name ??
          ref.read(appStringsProvider).roomDefaultName;
      // 全画面のメッセージ画面へ入る時は、区切り線の幅の調整を終える（2026-12-22）。
      ref.read(iconSplitAdjustingProvider.notifier).set(false);
      ref
          .read(goRouterProvider)
          .push(
            '/chat/group',
            extra: GroupChatArgs(
              currentUser: widget.currentUser,
              group: group,
              roomId: hit.roomId,
              roomName: roomName,
              enterFromRight: true,
            ),
          );
    }
  }

  /// 「＋」メニューポップアップの上に重ねて表示する2階層目のポップアップ
  /// （一対追加・広場作成、2026-07-29に画面遷移からポップアップ化）。
  /// [context]には呼び出し元のポップアップ自身のBuildContext（`dialogContext`）
  /// を渡す。1階層目を閉じずに開くことで、下に重なった状態で表示される。
  Future<void> _showStackedDialog(
    BuildContext context,
    Widget Function(VoidCallback closeSelf) contentBuilder,
  ) {
    final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
    final isKinari = ref.read(appUiStyleProvider) == AppUiStyle.kinari;
    return showPreservedGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (stackedContext, animation, secondaryAnimation) {
        final content = ConstrainedBox(
          // 広い画面では幅を広げ、低い画面（横向きのスマホ）では高さを画面に合わせる。
          constraints: BoxConstraints(
            maxWidth: dialogMaxWidth(
              MediaQuery.sizeOf(stackedContext),
              DialogSize.form,
            ).clamp(420.0, 720.0),
            maxHeight: dialogHeightFor(stackedContext, 640),
          ),
          child: contentBuilder(() => Navigator.of(stackedContext).pop()),
        );
        return Center(
          child: Dialog(
            backgroundColor: isGlass ? Colors.transparent : null,
            // 紙肌は、テーマの、へこんだ形（既読のポップアップと同じ）に従う。
            shape: isKinari ? null : appShape(context, 20),
            child: isGlass
                ? GlassSurface(
                    variant: GlassVariant.floating,
                    borderRadius: BorderRadius.circular(20),
                    child: content,
                  )
                : content,
          ),
        );
      },
      // 設定の画面遷移の種類に従う（2026-11-06、以前は固定の弾む動き）。
      transitionBuilder: (context, animation, secondaryAnimation, child) =>
          buildDialogTransition(animation, child),
    );
  }

  Future<void> _showPublicPlazaBrowser({String initialQuery = ''}) {
    // 使わない設定の人は、開かず、一覧を取りに行かない（2026-12-04）。
    if (!ref.read(publicPlazaBrowseEnabledProvider)) return Future.value();
    return showPublicPlazaBrowser(
      context,
      currentUser: widget.currentUser,
      initialQuery: initialQuery,
    );
  }

  /// 検索結果の下の「公開の広場で『〇〇』を探す」の行の文言。入口を出さない設定ならnull。
  String? _publicSearchLabel(String query) {
    if (!ref.watch(publicPlazaBrowseEnabledProvider) || query.isEmpty) {
      return null;
    }
    return ref
        .watch(publicPlazaStringsProvider)
        .searchPublicRow(ref.watch(vocabularyProvider).publicPlaza, query);
  }

  Future<void> _showAddMenu() async {
    final strings = ref.read(appStringsProvider);
    final vocab = ref.read(vocabularyProvider);
    await showTwoChoiceDialog<void>(
      context: context,
      barrierLabel: strings.navTalk,
      left: TwoChoiceOption(
        icon: Icons.person_add_outlined,
        title: strings.addMenuDmTitleTemplate(vocab.dm),
        subtitle: strings.addMenuDmSubtitle,
        onTap: (dialogContext) => _showStackedDialog(
          dialogContext,
          (closeSelf) => AddChatDialogContent(
            currentUser: widget.currentUser,
            onClose: closeSelf,
            onCompleted: () {
              closeSelf();
              Navigator.of(dialogContext).pop();
            },
          ),
        ),
      ),
      right: TwoChoiceOption(
        icon: Icons.groups_outlined,
        title: strings.addMenuGroupTitleTemplate(vocab.plaza),
        subtitle: strings.addMenuGroupSubtitle,
        onTap: (dialogContext) => _showStackedDialog(
          dialogContext,
          (closeSelf) => CreateGroupDialogContent(
            currentUser: widget.currentUser,
            onClose: closeSelf,
            onCompleted: () {
              closeSelf();
              Navigator.of(dialogContext).pop();
            },
          ),
        ),
      ),
      // 公開の広場を探す入口（設定がオンの時だけ、2026-12-04）。ポップアップを閉じてから開く。
      bottom: ref.read(publicPlazaBrowseEnabledProvider)
          ? TwoChoiceOption(
              icon: Icons.travel_explore,
              title: ref
                  .read(publicPlazaStringsProvider)
                  .browseSettingTitle(vocab.publicPlaza),
              subtitle: ref.read(publicPlazaStringsProvider).browseMenuSubtitle,
              onTap: (dialogContext) {
                Navigator.of(dialogContext).pop();
                _showPublicPlazaBrowser();
              },
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    // プロフィールカードダイアログ等、このWidgetツリーの外側から
    // 「この一対を開いてほしい」と伝えられた場合、一覧をクリックした時と
    // 全く同じ_openDirectMessageに渡す（サイドバー込みの表示を保つため、
    // 2026-07-29追加）。
    // 身だしなみの仕立てへ移る時に閉じた会話（スマホの全画面のメッセージ画面）を、
    // 語らいタブへ戻った時に開き直す（作業をすぐ再開できるように、2026-11-06）。
    ref.listen<int>(homeSelectedTabProvider, (previous, next) {
      if (next != kTalksTabIndex || previous == kTalksTabIndex) return;
      final saved = ref.read(talksResumeProvider.notifier).consume();
      if (kDebugMode) {
        debugPrint(
          '[RESUME] consume: ${saved == null ? 'nothing saved' : saved.conversationId}',
        );
      }
      if (saved != null) _reopenSavedChat(saved);
    });
    ref.listen<DirectMessage?>(pendingDmSelectionProvider, (previous, next) {
      if (next == null) return;
      ref.read(pendingDmSelectionProvider.notifier).clear();
      // 広場を見ている最中に相手の一対へジャンプした場合でも一対タブに
      // 切り替える（_categoryが広場のままだと_buildDetailPaneが広場側を
      // 表示し続けてしまうため）。
      _selectCategory(_TalksCategory.dm);
      _openDirectMessage(next, fullscreen: _takePendingFullscreen());
    });
    // 通話ミニ表示（PinnedCallOverlay）タップでの復帰用（2026-08-19追加）。
    // 上のDM版と同じ橋渡しパターン。
    ref.listen<Group?>(pendingGroupSelectionProvider, (previous, next) {
      if (next == null) return;
      ref.read(pendingGroupSelectionProvider.notifier).clear();
      _selectCategory(_TalksCategory.group);
      _openGroup(next, fullscreen: _takePendingFullscreen());
    });
    // 語らい検索フルページ（`TalksSearchScreen`）からのメッセージ内容一致
    // （2026-10-11追加）。
    ref.listen<MessageSearchHit?>(pendingMessageSearchHitProvider, (
      previous,
      next,
    ) {
      if (next == null) return;
      ref.read(pendingMessageSearchHitProvider.notifier).clear();
      _openMessageSearchHit(next);
    });

    final vocab = ref.watch(vocabularyProvider);
    final strings = ref.watch(appStringsProvider);
    final searchQuery = _searchController.text.trim().toLowerCase();
    final groupsStream = _groupsStream;
    final directMessagesStream = _directMessagesStream;
    final allIncomingRequests =
        ref
            .watch(incomingFriendRequestsProvider(widget.currentUser.userId))
            .value ??
        const <FriendRequest>[];
    final outgoingRequests =
        ref
            .watch(outgoingFriendRequestsProvider(widget.currentUser.userId))
            .value ??
        const [];
    final prefsById =
        ref.watch(conversationPrefsProvider(widget.currentUser.userId)).value ??
        const {};
    final blockedIds =
        ref.watch(blockedUserIdsProvider(widget.currentUser.userId)).value ??
        const {};
    // ブロック中の相手からの友達申請は出さない（2026-10-11）。
    final incomingRequests = [
      for (final request in allIncomingRequests)
        if (!blockedIds.contains(request.fromUserId)) request,
    ];
    final pendingGroupRequests =
        ref
            .watch(myGroupJoinRequestsProvider(widget.currentUser.userId))
            .value ??
        const [];

    final isSplit = _isSplit;
    final talksListLayoutStyle = ref.watch(
      _talksListLayoutStyleProviderForContext,
    );
    // PC（`classifyDevice`が[DeviceClass.computer]）かつ広い横画面（[isSplit]）
    // の場合のみ、[TalksListLayoutStyle.iconSplit]設定を無視して固定のRow
    // （260px一覧+会話ペイン）を使う（2026-09-24修正、当初の2026-09-11時点の
    // 仕様に復元）。[isSplit]自体は画面サイズのみの判定でタブレット横向きと
    // 区別出来ない為、`classifyDevice`を追加で見てPCのみに絞る（単純に
    // 2026-09-14以前の判定に戻すと、[isSplit]が真であるタブレット横向きでも
    // 常にiconSplitが無視され、`bc57c56`が本来修正したかった「iPad横向きで
    // 3ブロック表示に到達出来ない」不具合が再発してしまうため）。
    final ignoreIconSplitOnComputer =
        isSplit && classifyDevice(context) == DeviceClass.computer;

    // 戻る・進むは会話・寄合・カテゴリの履歴を辿る（2026-10-06変更、以前は
    // 広い画面で選択中の会話を解除するだけの1ビットのエントリだった。
    // `BackStackController`参照）。
    return CollapsedBackEntry(
      // タブレットの3ブロック表示で全画面にしている間は、戻る操作（ブラウザの
      // 戻る・端からの右スワイプ）でまず3ブロック表示へ戻す（2026-10-12）。
      progress: _iconSplitCollapse,
      scope: BackScope.talks,
      onBack: () => _animateIconSplitCollapse(0.0),
      child: NavHistoryBackEntry<_TalksLocation>(
        scope: BackScope.talks,
        location: _currentLocation(ref.watch(lastOpenedRoomProvider)),
        onRestore: _applyLocation,
        child: Scaffold(
          // 劇画スタイル時にホーム画面の背景装飾（ハーフトーン柄）を透過させる
          // 変更を一度試したが、リスト項目の隙間からドット柄が中途半端に透けて
          // しまい「赤一色の塗りつぶし」に見えないとの指摘を受け撤回した
          // （2026-08-04）。既定（`backgroundColor`未指定）のまま、テーマの
          // `scaffoldBackgroundColor`＝`GekigaColors.background`で不透明に塗る。
          body: StreamBuilder<List<DirectMessage>>(
            stream: directMessagesStream,
            builder: (context, dmSnapshot) {
              final directMessages = dmSnapshot.data ?? [];
              return StreamBuilder<List<Group>>(
                stream: groupsStream,
                builder: (context, groupSnapshot) {
                  final groups = groupSnapshot.data ?? [];
                  // `_onSearchTextChanged`のデバウンスコールバック（build()の外）
                  // から参照する為のスナップショット（2026-09-12追加）。
                  _lastDirectMessages = directMessages;
                  _lastGroups = groups;
                  _lastBlockedIds = blockedIds;
                  _dmListWaiting =
                      dmSnapshot.connectionState == ConnectionState.waiting;
                  _groupListWaiting =
                      groupSnapshot.connectionState == ConnectionState.waiting;

                  final listPane = Column(
                    // 既定値（center）のままだと、一覧の中身（`GekigaJointedTileList`）
                    // が自身の内容に応じた幅だけを主張し、その幅ぶん中央寄せされて
                    // しまう。一対一覧と広場一覧では中身の最大幅が異なる為、
                    // 中央寄せの基準がズレて左端の位置が一致しない不具合があった
                    // （2026-08-04発覚・修正。`room_list_pane.dart`は元々`start`
                    // 指定済みだったため同じ問題は起きていなかった）。
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 一対/広場切り替えタブの上に検索欄を置く（2026-08-30追加、
                      // 2026-11-09にタブの上へ移動）。検索中は下のExpandedの中身が
                      // カテゴリ別スワイプ表示から検索結果一覧に切り替わる。
                      // 並べ替え・＋ボタンはタブの右隣に置く。
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: Row(
                          children: [
                            Expanded(child: _buildPopSearchField(strings)),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Row(
                          children: [
                            // 言語によってはラベルが長くなる（例: 英語の
                            // "Private"/"Plaza"は日本語の「一対」「広場」より幅を
                            // 取る）。以前は幅が収まらない場合`Wrap`で折り返す形に
                            // していたが、英語表示時に2つのチップの合計幅が
                            // 入りきらず縦並びに見えてしまう不具合があった。横
                            // スクロールで逃がす方式も試したが、常に横並びで
                            // スクロール無しに収めたいとのユーザー要望のため
                            // 採用せず、代わりに`CategoryTab`側のパディング・
                            // フォントサイズを詰めて260px幅のサイドバーに折り返し・
                            // スクロールいずれも無しで収まるようにした
                            // （2026-08-27発覚・修正）。
                            Expanded(
                              // 劇画の個別の箱。囲みの時は、他のデザインと同じ並びにする。
                              child: ref.watch(gekigaBoxedListProvider)
                                  ? LiquidTileGroup(
                                      itemCount: 2,
                                      slidePosition: _categorySlidePos,
                                      selectedIndex:
                                          _category == _TalksCategory.dm
                                          ? 0
                                          : 1,
                                      child: SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        physics: const ClampingScrollPhysics(),
                                        child: GekigaJointedPair(
                                          leftSeed: vocab.dm.hashCode,
                                          leftSelected:
                                              _category == _TalksCategory.dm,
                                          left: CategoryTab(
                                            liquidIndex: 0,
                                            tutorialTargetId: TutorialTargetIds
                                                .talkCategoryDm,
                                            label: vocab.dm,
                                            count: directMessages.length,
                                            unread: _dmUnreadTotal(
                                              directMessages,
                                              prefsById,
                                            ),
                                            selected:
                                                _category == _TalksCategory.dm,
                                            onTap: () =>
                                                _setCategory(_TalksCategory.dm),
                                          ),
                                          rightSeed: vocab.plaza.hashCode,
                                          rightSelected:
                                              _category == _TalksCategory.group,
                                          right: CategoryTab(
                                            liquidIndex: 1,
                                            tutorialTargetId: TutorialTargetIds
                                                .talkCategoryGroup,
                                            label: vocab.plaza,
                                            count: groups.length,
                                            unread: _groupUnreadTotal(
                                              groups,
                                              prefsById,
                                            ),
                                            selected:
                                                _category ==
                                                _TalksCategory.group,
                                            onTap: () => _setCategory(
                                              _TalksCategory.group,
                                            ),
                                          ),
                                        ),
                                      ),
                                    )
                                  // 囲みの大きなブロックは、置かれた幅いっぱいに広がるため、
                                  // 左に寄せて、タブの幅までで区切る（2026-11-26）。
                                  : Align(
                                      alignment: Alignment.centerLeft,
                                      heightFactor: 1,
                                      child: LiquidTileGroup(
                                        itemCount: 2,
                                        slidePosition: _categorySlidePos,
                                        chipRing: true,
                                        selectedIndex:
                                            _category == _TalksCategory.dm
                                            ? 0
                                            : 1,
                                        child: () {
                                          // 2つのタブの幅は、囲みの時も、各テキストの長さに合わせる
                                          // （2026-11-27、ユーザー指示。以前は囲みの時だけ同じ幅）。
                                          Widget fit(Widget tab) => tab;
                                          final row = Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              fit(
                                                CategoryTab(
                                                  liquidIndex: 0,
                                                  tutorialTargetId:
                                                      TutorialTargetIds
                                                          .talkCategoryDm,
                                                  label: vocab.dm,
                                                  count: directMessages.length,
                                                  unread: _dmUnreadTotal(
                                                    directMessages,
                                                    prefsById,
                                                  ),
                                                  selected:
                                                      _category ==
                                                      _TalksCategory.dm,
                                                  onTap: () => _setCategory(
                                                    _TalksCategory.dm,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              fit(
                                                CategoryTab(
                                                  liquidIndex: 1,
                                                  tutorialTargetId:
                                                      TutorialTargetIds
                                                          .talkCategoryGroup,
                                                  label: vocab.plaza,
                                                  count: groups.length,
                                                  unread: _groupUnreadTotal(
                                                    groups,
                                                    prefsById,
                                                  ),
                                                  selected:
                                                      _category ==
                                                      _TalksCategory.group,
                                                  onTap: () => _setCategory(
                                                    _TalksCategory.group,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          );
                                          return row;
                                        }(),
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 8),
                            _buildSortButton(
                              strings,
                              size: talksControlHeight(
                                context,
                                ref.watch(appUiStyleProvider),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TutorialTarget(
                              id: TutorialTargetIds.talkAdd,
                              child: PickZone(
                                onCommit: _showAddMenu,
                                child: TalksControlButton(
                                  icon: Icons.add,
                                  onPressed: _showAddMenu,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // ヘッダー（一対/広場切り替えタブ）と一覧の間に隙間を空ける
                      // （2026-08-04追加、劇画スタイルのみ→2026-08-12全スタイル
                      // 共通に変更）。劇画スタイルはジグザグ枠の箱が隙間無く
                      // ヘッダーのタブに接してしまい被って見える不具合、フラット
                      // スタイルは選択中チップの塗り潰しと一覧の先頭行が隙間無く
                      // 接して重なって見える不具合が、それぞれあった。
                      const SizedBox(height: 12),
                      Expanded(
                        child: searchQuery.isEmpty
                            ? _NoHorizontalOverscroll(
                                child: NotificationListener<ScrollNotification>(
                                  onNotification: _onCategoryScroll,
                                  // 一対・広場の端から更に引くと、隣のタブへ移る。
                                  child: Listener(
                                    onPointerDown: _listPointerDown,
                                    onPointerMove: _listPointerMove,
                                    onPointerUp: _listPointerEnd,
                                    onPointerCancel: _listPointerEnd,
                                    child: PageView(
                                      // 横スワイプで一対⇄広場を切り替える。速度しきい値
                                      // 判定の自前ジェスチャー（`SwipeBackDetector`）だと
                                      // 片方向だけジェスチャーアリーナで負けて反応しない
                                      // ことがあった為、双方向のページ送りが実績豊富な
                                      // `PageView`に置き換えた（2026-08-09変更、
                                      // 2026-08-06時点では速度しきい値の条件式自体を
                                      // 両方向常時有効にする修正をしていたが、それでも
                                      // 一対→広場方向が反応しない場合が残っていた）。
                                      controller: _categoryPageController,
                                      // 一対・広場の端でそれ以上横に動かない
                                      // ようにする（2026-11-23追加、iOS/macOSの
                                      // 既定のバウンス＝ゴムのような跳ね返りを止める）。
                                      physics: const ClampingScrollPhysics(),
                                      onPageChanged: _handleCategoryPageChanged,
                                      children: [
                                        _buildDirectMessages(
                                          dmSnapshot,
                                          directMessages,
                                          incomingRequests,
                                          outgoingRequests,
                                          prefsById,
                                          blockedIds,
                                        ),
                                        _buildGroups(
                                          groupSnapshot,
                                          groups,
                                          prefsById,
                                          pendingGroupRequests,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            : _buildSearchResults(
                                searchQuery,
                                directMessages,
                                groups,
                                prefsById,
                                blockedIds,
                                strings,
                              ),
                      ),
                    ],
                  );

                  // アイコン+寄合一覧レイアウト（[TalksListLayoutStyle.iconSplit]）を
                  // 選んでいる場合、[ignoreIconSplitOnComputer]（PCの広い横画面）
                  // でない限り[_buildIconSplitPane]を使う（2026-09-24修正、当初の
                  // 2026-09-11時点の仕様に復元。2026-09-14に画面幅のみで判定する
                  // 下の[isSplit]分岐を常に優先する実装に一旦変更していたが、
                  // それだとPCでも常にiconSplitが強制される回帰になっていた）。
                  // タブレットを横にした場合はこの設定が引き続き適用され、
                  // タップで全画面化・右スワイプで3ブロック表示に戻る挙動になる
                  // （[ignoreIconSplitOnComputer]の判定理由は定義箇所参照）。
                  // `_buildIconSplitPane`自身が画面が狭い場合のフォールバック
                  // （寄合一覧のみ表示しタップでフルスクリーン遷移）も内包して
                  // いる為、狭い画面側の向き判定は不要。
                  if (talksListLayoutStyle == TalksListLayoutStyle.iconSplit &&
                      !ignoreIconSplitOnComputer) {
                    return _buildIconSplitPane(
                      directMessages,
                      groups,
                      prefsById,
                      incomingRequests,
                      outgoingRequests,
                      pendingGroupRequests,
                      blockedIds,
                    );
                  }

                  if (!isSplit) {
                    // 一覧がチップの下へ潜り込む時は、チップの周りを滲ませる（木の形は変えない）。
                    return NavChipHalo(
                      enabled: standardListExtendsToBottom(
                        context,
                        style: talksListLayoutStyle,
                      ),
                      child: listPane,
                    );
                  }

                  // 標準は260px。「幅を調整する」モードの間だけ区切り線で変えられる
                  // （2026-11-05）。メッセージ画面側が狭くなりすぎない範囲に収める。
                  // 標準の幅は設定・身だしなみと同じ（フォントサイズ別、2026-11-06）。
                  // 下限は、ヘッダー行（タブ・並べ替え・探す・＋）が収まる幅（2026-12-04）。探すボタンが
                  // 有る設定なら、一対のタブを見ている時も、同じ広い幅で固定する。
                  final minListWidth = _animatedMinWidth(
                    talksListMinWidth(
                      context,
                      ref.watch(appUiStyleProvider),
                      dmLabel: vocab.dm,
                      dmCount: directMessages.length,
                      groupLabel: vocab.plaza,
                      groupCount: groups.length,
                      dmUnread: _dmUnreadTotal(directMessages, prefsById),
                      groupUnread: _groupUnreadTotal(groups, prefsById),
                    ),
                  );
                  final computerListWidth =
                      (ref.watch(iconSplitLayoutProvider).computerListWidth ??
                              math.max(
                                sidebarWidthForScale(
                                  ref.watch(animatedTextScaleProvider),
                                ),
                                minListWidth,
                              ))
                          .clamp(
                            math.max(200.0, minListWidth),
                            math.max(
                              math.max(200.0, minListWidth),
                              math.min(
                                560.0,
                                MediaQuery.sizeOf(context).width * 0.5,
                              ),
                            ),
                          )
                          .toDouble();
                  _lastComputerListWidth = computerListWidth;
                  if (_searchWide) {
                    // 寄合一覧の幅（ドラッグ中を含む）が変わったら検索ボックスも追従させる。
                    ref.watch(iconSplitDragProvider);
                    ref.watch(animatedTextScaleProvider);
                  }

                  // 語らい一覧を畳んでメッセージ画面を全画面表示にするアニメーション
                  // （2026-11-23、ユーザー指示）。「アイコン+寄合一覧」の3ブロック
                  // 表示（[_buildIconSplitPane]）と全く同じ方式に統一した：
                  // [_chatExpandCollapse]の進行度に[_CollapsibleWidthPanel]/
                  // [_CollapsibleDivider]で一覧+区切り線を追従させ、メッセージ画面
                  // タップでの全画面化は[buildExpandableChatPane]、メッセージ
                  // 吹き出し上の右スワイプでの中継は[InteractiveSwipeBackScope]
                  // （[_chatExpandedSwipeBackController]）、一覧側の余白からの
                  // ドラッグは外側の[GestureDetector]（[_handleChatExpandDragStart]等）
                  // がそれぞれ担う。
                  _chatExpandedSwipeBackController.maxDrag = computerListWidth;
                  if (_searchWide) {
                    // 寄合一覧が左へ収納される間、一覧の縦の位置を動かさない為に、直前の値を残す。
                    _lastWideSearchInset = _searchInset;
                    _lastWideHeaderZone = _roomHeaderZoneFor(
                      talksControlHeight(
                        context,
                        ref.watch(appUiStyleProvider),
                      ),
                    );
                  }
                  final chatContent = InteractiveSwipeBackScope(
                    controller: _chatExpandedSwipeBackController,
                    child: _SearchInsetScope(
                      inset: _searchInset,
                      roomHeaderZone: _searchWide
                          ? _roomHeaderZoneFor(
                              talksControlHeight(
                                context,
                                ref.watch(appUiStyleProvider),
                              ),
                            )
                          : null,
                      child: _buildDetailPane(directMessages, groups),
                    ),
                  );
                  final detailPane = buildExpandableChatPane(
                    collapseProgress: _chatExpandCollapse,
                    onExpandTap: _showIconSplitExpandOnTap
                        ? () => _animateChatExpandCollapse(1.0)
                        : null,
                    chatPane: chatContent,
                  );

                  return GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragStart: _handleChatExpandDragStart,
                    onHorizontalDragUpdate: _handleChatExpandDragUpdate,
                    onHorizontalDragEnd: _handleChatExpandDragEnd,
                    // キャンセル時も、途中の位置に残さず最寄りの開閉へ収束させる
                    // （[_buildIconSplitPane]と同じ、2026-10-07）。
                    onHorizontalDragCancel: () => _handleChatExpandDragEnd(
                      DragEndDetails(primaryVelocity: 0),
                    ),
                    child: Row(
                      children: [
                        // 260px: 語らい一覧のブロック（アイコン＋名前＋ピン/ミュート
                        // アイコン）が重ならない範囲で出来るだけ狭め、メッセージ画面
                        // 側に幅を譲っている（2026-08-05再変更、360→300→240。2026-08-13に
                        // 一旦300へ戻したのは、240だとEnglish表示時の一対/広場切り替え
                        // タブ（"Private N"/"Plaza N"）＋追加ボタンが収まりきらなかった
                        // ため。2026-08-14、区切り線の位置を設定サイドバー
                        // （`_kSettingsSidebarWidth`）・身だしなみサイドバー
                        // （`_kProfileSidebarWidth`）と揃える目的で一旦240へ戻したところ、
                        // 劇画UIで一対/広場タブ（`GekigaJointedPair`、横スクロール式で
                        // 折り返せない）が「+」ボタン手前でクリップされ欠けて見える
                        // 不具合が発生したため260へ広げ（250へ微調整後、再度260へ
                        // 戻した）、3画面とも同じ値で揃える。
                        _CollapsibleWidthPanel(
                          progress: _chatExpandCollapse,
                          width: computerListWidth,
                          child: listPane,
                        ),
                        // 検索欄の下で区切り線を切る（検索欄の分は線を引かない）。
                        _CollapsibleDivider(
                          progress: _chatExpandCollapse,
                          dragHandle: Padding(
                            padding: EdgeInsets.only(top: _searchInset),
                            child: SplitDivider(
                              width: computerListWidth,
                              mirrored: false,
                              onChanged: (w) => ref
                                  .read(iconSplitLayoutProvider.notifier)
                                  .setComputerList(w),
                              onDragEnd: () => ref
                                  .read(iconSplitLayoutProvider.notifier)
                                  .persist(),
                              onReset: () => ref
                                  .read(iconSplitLayoutProvider.notifier)
                                  .resetComputerList(),
                            ),
                          ),
                        ),
                        Expanded(child: detailPane),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  /// 選択中の会話ペインを、その時点の会話一覧（Firestoreの最新スナップショット）
  /// から解決して構築する。`_selectedDm`/`_selectedGroup`は選択した瞬間の
  /// スナップショットのままなので、これをそのまま`DmChatPane`/`GroupChatPane`に
  /// 渡すと、選択後に相手側でプロフィールカード等を更新しても、一覧の再選択や
  /// 画面再読み込みをするまで古い内容のまま表示され続けてしまう（一覧自体は
  /// 各StreamBuilderで直接再描画されるため最新化されるが、選択状態はここでしか
  /// 保持していない為）。選択中IDに一致する最新の要素があればそちらを使う。
  ///
  /// 別の会話に切り替えて戻ってきた時にChatScreenを作り直さない（Firestore
  /// 購読をやり直さない）ため、このセッション中に一度でも開いた会話
  /// （[_visitedConversationKeys]）は全て`IndexedStack`で裏側に保持し続ける
  /// （2026-08-20追加）。会話が削除された場合のみ追跡から取り除く。
  Widget _buildDetailPane(
    List<DirectMessage> directMessages,
    List<Group> groups,
  ) {
    final pending = _selectedPendingScreen;
    if (pending != null) return pending;

    String? activeKey;
    if (_category == _TalksCategory.dm) {
      final selected = _selectedDm;
      final dm = selected == null
          ? null
          : directMessages.firstWhereOrNull((d) => d.dmId == selected.dmId);
      if (dm != null) activeKey = 'dm-${dm.dmId}';
    } else {
      final selected = _selectedGroup;
      final group = selected == null
          ? null
          : groups.firstWhereOrNull((g) => g.groupId == selected.groupId);
      if (group != null) activeKey = 'group-${group.groupId}';
    }
    if (activeKey != null) _visitedConversationKeys.add(activeKey);

    // 選択中の一対・広場が一覧から消えた（削除された）場合、削除前の
    // スナップショットへフォールバックすると既に存在しないmessages/rooms
    // サブコレクションを購読し続けpermission-deniedになる為、訪問履歴
    // からも取り除く（2026-08-13修正、2026-08-20にキャッシュ全体へ拡張）。
    // 併せて`ChatRoomMessageCacheManager`（寄合単位のメッセージ購読キャッシュ、
    // 2026-09-10追加）側のエントリも破棄し、削除済み会話に対する購読が
    // 裏で残り続けないようにする。
    final removedKeys = _visitedConversationKeys.where((key) {
      if (key.startsWith('dm-')) {
        final dmId = key.substring('dm-'.length);
        return !directMessages.any((d) => d.dmId == dmId);
      }
      final groupId = key.substring('group-'.length);
      return !groups.any((g) => g.groupId == groupId);
    }).toList();
    if (removedKeys.isNotEmpty) {
      _visitedConversationKeys.removeAll(removedKeys);
      final cacheManager = ref.read(chatRoomMessageCacheManagerProvider);
      for (final key in removedKeys) {
        final conversationId = key.startsWith('dm-')
            ? key.substring('dm-'.length)
            : key.substring('group-'.length);
        cacheManager.evictConversation(conversationId);
      }
    }

    // 寄合一覧が有る語らい⇄無い語らいへ移った時の、寄合一覧のスライド。
    bool roomsOf(String? key) {
      if (key == null) return false;
      if (key.startsWith('dm-')) {
        return directMessages
                .firstWhereOrNull((d) => d.dmId == key.substring('dm-'.length))
                ?.roomsEnabled ??
            false;
      }
      return groups
              .firstWhereOrNull(
                (g) => g.groupId == key.substring('group-'.length),
              )
              ?.roomsEnabled ??
          false;
    }

    final activeRooms = roomsOf(activeKey);
    if (activeKey != _lastActiveKey) {
      final previousKey = _lastActiveKey;
      if (previousKey != null && activeKey != null) {
        if (_lastActiveRooms && !activeRooms) {
          _exitingKey = previousKey;
          _entryKey = null;
          _roomSlideCtl.value = 0;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _roomSlideCtl.forward(from: 0).whenComplete(() {
              if (mounted) setState(() => _exitingKey = null);
            });
          });
        } else if (!_lastActiveRooms && activeRooms) {
          _entryKey = activeKey;
          _exitingKey = null;
          _roomSlideCtl.value = 0;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _roomSlideCtl.forward(from: 0).whenComplete(() {
              if (mounted) setState(() => _entryKey = null);
            });
          });
        }
      }
      _lastActiveKey = activeKey;
      _lastActiveRooms = activeRooms;
    }
    final slotWidth = _roomSlotWidth();

    final visitedList = _visitedConversationKeys.toList();
    // 消えていく寄合一覧は、新しい語らいの上に重ねる（最後に描く）。
    final ordered = [
      for (final key in visitedList)
        if (key != _exitingKey) key,
      if (_exitingKey != null && visitedList.contains(_exitingKey))
        _exitingKey!,
    ];
    final children = <Widget>[
      Offstage(
        offstage: activeKey != null,
        child: const _EmptyDetailPlaceholder(),
      ),
      for (final key in ordered)
        // 非選択の会話もマウントされたままの為、見えている会話だけを
        // `PaneVisibility`で「表示中」と伝える（通話ミニ表示の出し分け用）。
        Offstage(
          key: ValueKey('offstage-$key'),
          offstage: key != activeKey && key != _exitingKey,
          child: PaneVisibility(
            key: ValueKey('visibility-$key'),
            visible: key == activeKey,
            child: RoomPaneFollow(
              animation: _exitingKey != null && key == activeKey
                  ? _roomSlideCtl
                  : null,
              slotWidth: slotWidth,
              child: _RoomPaneExit(
                animation: key == _exitingKey ? _roomSlideCtl : null,
                slotWidth: slotWidth,
                frozenInset: key == _exitingKey ? _lastWideSearchInset : null,
                frozenHeaderZone: key == _exitingKey
                    ? _lastWideHeaderZone
                    : null,
                child: key.startsWith('dm-')
                    ? _DmDetailWithRooms(
                        key: ValueKey(key),
                        currentUser: widget.currentUser,
                        roomEntry: key == _entryKey ? _roomSlideCtl : null,
                        dm: directMessages.firstWhere(
                          (d) => d.dmId == key.substring('dm-'.length),
                        ),
                      )
                    : _GroupDetailWithRooms(
                        key: ValueKey(key),
                        currentUser: widget.currentUser,
                        roomEntry: key == _entryKey ? _roomSlideCtl : null,
                        group: groups.firstWhere(
                          (g) => g.groupId == key.substring('group-'.length),
                        ),
                      ),
              ),
            ),
          ),
        ),
    ];
    return ClipRect(child: Stack(children: children));
  }

  /// 寄合一覧と区切り線の幅（左右分割）。
  double _roomSlotWidth() {
    final media = MediaQuery.of(context);
    final drag = ref.read(iconSplitDragProvider);
    final list =
        drag?.list ??
        iconSplitWidths(
          scale: ref.read(animatedTextScaleProvider),
          screenWidth: media.size.width,
          layout: ref.read(iconSplitLayoutProvider),
          showPeek: true,
        ).list;
    return list + kIconSplitHandleWidth;
  }

  /// 新レイアウト（`TalksListLayoutStyle.iconSplit`、設定＞語らいで選択可能、
  /// 2026-09-11追加）。左にアイコン一覧（[_buildIconRail]）、右に選択中の
  /// 会話の寄合一覧（[_DmDetailWithRooms]/[_GroupDetailWithRooms]）を表示する。
  /// PC（`classifyDevice`が[DeviceClass.computer]）の広い横画面（[_isSplit]）
  /// を除き、この設定を選んでいる限りこのメソッドが使われる
  /// （[_TalksTabState.build]の`ignoreIconSplitOnComputer`参照、2026-09-24
  /// 修正。タブレットを横にした場合は引き続きこのメソッドが使われる）。
  ///
  /// [_showIconSplitPeek]（タブレット・コンピューター相当の端末、向き不問）
  /// では、寄合一覧の右隣にメッセージ画面本体も同時表示する
  /// （`roomListOnly: false`で流用、2026-09-12追加）。この時、アイコン列＋
  /// 寄合一覧をまとめて左にドラッグすると、[_iconSplitCollapse]の進行度に
  /// リアルタイムに追従して畳まれていき（[_CollapsibleWidthPanel]）、
  /// 指を離すと速度／位置に応じて全開（寄合一覧を表示）又は全畳み
  /// （既に同時表示中のメッセージ画面本体が全画面表示）のどちらかへ
  /// アニメーションで収束する（既存の`InteractiveSwipeBackTransition`の
  /// 「戻る」ドラッグと対称の設計）。画面遷移は発生させない
  /// （既に埋め込み表示している`DmChatPane`/`GroupChatPane`がそのまま
  /// 全幅になるだけで、別ルートを積まない）。
  ///
  /// [_showIconSplitPeek]がfalseの端末（スマホ相当）では画面が狭く
  /// メッセージ画面を同時に収められない為、従来通り`roomListOnly: true`の
  /// まま、寄合をタップした時点でフルスクリーンチャットへ遷移する。
  Widget _buildIconSplitPane(
    List<DirectMessage> directMessages,
    List<Group> groups,
    Map<String, ConversationPrefs> prefsById,
    List<FriendRequest> incomingRequests,
    List<FriendRequest> outgoingRequests,
    List<GroupJoinRequest> pendingGroupRequests,
    Set<String> blockedIds,
  ) {
    final splitScale = ref.watch(animatedTextScaleProvider);
    final splitLayout = ref.watch(iconSplitLayoutProvider);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final splitWidths = iconSplitWidths(
      scale: splitScale,
      screenWidth: screenWidth,
      layout: splitLayout,
      showPeek: _showIconSplitPeek,
    );
    _iconSplitSwipeBackController.maxDrag =
        splitWidths.rail + kIconSplitHandleWidth + splitWidths.list;
    // 語らい一覧（アイコン列）の幅をドラッグしている間は、中身を「ドラッグ前の幅」のまま
    // 並べて境目で切り取る（幅が変わるたびに全タイルを並べ直すと、指に追従出来ない。
    // チャット側の[_FrozenWidthPane]と同じ考え方、2026-11-06）。指を離すと本来の幅で
    // 1回だけ並べ直す。
    final iconRail = _FrozenWidthPane(
      mirrored: ref.watch(iconSplitMirroredProvider),
      anchorOuter: true,
      child: scaledSplitPane(
        splitScale,
        _buildIconRail(
          directMessages,
          groups,
          prefsById,
          incomingRequests,
          outgoingRequests,
          pendingGroupRequests,
          blockedIds,
        ),
      ),
    );

    final showPeek = _showIconSplitPeek;
    final mirrored = ref.watch(iconSplitMirroredProvider);
    final rowDirection = mirrored ? TextDirection.rtl : TextDirection.ltr;

    // アイコン列と寄合一覧の間の区切り線（ドラッグでアイコン列の幅を変える）。
    Widget railDivider(double currentRail) => SplitDivider(
      width: currentRail,
      mirrored: mirrored,
      onChanged: (w) => ref
          .read(iconSplitDragProvider.notifier)
          .set(
            iconSplitWidths(
              scale: splitScale,
              screenWidth: screenWidth,
              layout: splitLayout.copyWith(railFraction: w / screenWidth),
              showPeek: _showIconSplitPeek,
            ),
          ),
      onDragEnd: () {
        final drag = ref.read(iconSplitDragProvider);
        final layoutNotifier = ref.read(iconSplitLayoutProvider.notifier);
        if (drag != null) layoutNotifier.setRail(drag.rail / screenWidth);
        ref.read(iconSplitDragProvider.notifier).clear();
        layoutNotifier.persist();
      },
      onReset: () => ref.read(iconSplitLayoutProvider.notifier).resetRail(),
    );

    final Widget detail;
    if (_category == _TalksCategory.dm) {
      final selected = _selectedDm;
      final dm = selected == null
          ? null
          : directMessages.firstWhereOrNull((d) => d.dmId == selected.dmId);
      detail = dm == null
          ? const HomeTabSwipe(child: SizedBox.expand())
          : _DmDetailWithRooms(
              key: ValueKey('icon-split-dm-${dm.dmId}'),
              currentUser: widget.currentUser,
              dm: dm,
              // 単一モード（`roomsEnabled == false`）の会話は寄合一覧列を
              // 出す意味が無い為、スマホ幅でもタブレット縦画面と同じく
              // チャット本体を直接インライン表示する（2026-09-15追加）。
              roomListOnly: !showPeek && dm.roomsEnabled,
              collapseProgress: showPeek ? _iconSplitCollapse : null,
              mirrored: mirrored,
              onExpandTap: showPeek && _showIconSplitExpandOnTap
                  ? () => _animateIconSplitCollapse(1.0)
                  : null,
            );
    } else {
      final selected = _selectedGroup;
      final group = selected == null
          ? null
          : groups.firstWhereOrNull((g) => g.groupId == selected.groupId);
      detail = group == null
          ? const HomeTabSwipe(child: SizedBox.expand())
          : _GroupDetailWithRooms(
              key: ValueKey('icon-split-group-${group.groupId}'),
              currentUser: widget.currentUser,
              group: group,
              // [_DmDetailWithRooms]と同じ理由（2026-09-15追加）。
              roomListOnly: !showPeek && group.roomsEnabled,
              collapseProgress: showPeek ? _iconSplitCollapse : null,
              mirrored: mirrored,
              onExpandTap: showPeek && _showIconSplitExpandOnTap
                  ? () => _animateIconSplitCollapse(1.0)
                  : null,
            );
    }

    if (!showPeek) {
      // アイコン列を画面の下限まで伸ばす場合、ホーム側が語らいタブの下余白を外すため、
      // 寄合一覧側だけメニューチップの分の余白を自分で取る（[iconRailExtendsToBottom]）。
      final extend = iconRailExtendsToBottom(
        context,
        style: TalksListLayoutStyle.iconSplit,
        mirrored: mirrored,
        chipAlignment: ref.watch(navChipLayoutProvider).alignment,
      );
      return Row(
        textDirection: rowDirection,
        children: [
          _LiveWidth(
            base: splitWidths.rail,
            isRail: true,
            // 列の右端（反転では左端）は、縦の区切り線の位置まで、つかみ代の半分だけ広げる。
            // 上端の`Divider`の端、ページ送りのタイルが収まる位置、縦の線が、同じ位置に揃う
            // （2026-12-22）。区切りの箱は後ろの子なので、重なる側のつかみ代が先に当たる。
            builder: (w, child) => SizedBox(
              width: w,
              child: OverflowBox(
                alignment: mirrored
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                minWidth: w + kIconSplitHandleWidth / 2,
                maxWidth: w + kIconSplitHandleWidth / 2,
                child: child,
              ),
            ),
            // 列が下端まで伸びてチップの下へ潜り込む時だけ、チップの周りを滲ませる。
            // 木の形が変わらないよう、常に`NavChipHalo`で包む（伸ばさない時は帯をnullと同じ扱い）。
            child: NavChipHalo(enabled: extend, child: iconRail),
          ),
          railDivider(splitWidths.rail),
          // 余白の有無で子の木の形が変わらないよう、常に`Padding`で包む。
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: extend ? kNavChipSize + kNavChipMargin * 2 : 0,
              ),
              child: detail,
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _handleIconSplitDragStart,
      onHorizontalDragUpdate: _handleIconSplitDragUpdate,
      onHorizontalDragEnd: _handleIconSplitDragEnd,
      // キャンセル時も、途中の位置に残さず最寄りの開閉へ収束させる
      // （2026-10-07）。
      onHorizontalDragCancel: () =>
          _handleIconSplitDragEnd(DragEndDetails(primaryVelocity: 0)),
      child: Row(
        textDirection: rowDirection,
        children: [
          _LiveWidth(
            base: splitWidths.rail,
            isRail: true,
            builder: (w, child) => _CollapsibleWidthPanel(
              progress: _iconSplitCollapse,
              width: w,
              mirrored: mirrored,
              overflow: kIconSplitHandleWidth / 2,
              child: child,
            ),
            child: iconRail,
          ),
          _CollapsibleDivider(
            progress: _iconSplitCollapse,
            dragHandle: railDivider(splitWidths.rail),
          ),
          // メッセージ吹き出しの上の右スワイプでも全画面表示から3ブロック
          // 表示に戻れるよう、`chat_screen.dart`の`_MessageInteractions`が
          // 中継先を探す`InteractiveSwipeBackScope`を提供する（2026-09-14
          // 追加、[_iconSplitSwipeBackController]参照）。
          Expanded(
            child: InteractiveSwipeBackScope(
              controller: _iconSplitSwipeBackController,
              child: detail,
            ),
          ),
        ],
      ),
    );
  }

  /// アイコン列の検索ボタンの処理。コンピューターはこの列内の検索欄の開閉、
  /// スマホ・タブレットは専用のフルページ検索（`/talks/search`）へ遷移する
  /// （2026-09-12追加、2026-10-12にタブレットも対象へ拡大。判定は画面サイズ＋
  /// アスペクト比の`classifyDevice`）。メニューチップから滑らせてきた指を
  /// 離した時（`PickZone`）にも同じ処理を呼ぶため、メソッドに切り出した
  /// （2026-11-03）。
  void _onIconRailSearchPressed() {
    if (opensTalksSearchPage(classifyDevice(context))) {
      ref
          .read(goRouterProvider)
          .push('/talks/search', extra: widget.currentUser);
      return;
    }
    setState(() {
      _iconRailSearchOpen = !_iconRailSearchOpen;
      if (!_iconRailSearchOpen) {
        _searchController.clear();
        _messageSearchDebounce?.cancel();
        _messageSearchSession.clear();
        _messageMatches = const [];
      }
    });
  }

  /// [_buildIconSplitPane]の左側ペイン。一対/広場の切り替えは[CategoryTab]を
  /// そのまま使い、本体は[_buildDirectMessages]/[_buildGroups]と同じソート・
  /// ピン留めロジック（[_applyDmSortOrder]/[_applyGroupSortOrder]/
  /// [_sortedByPin]）を使い回した上で、通常のリストタイルの代わりに
  /// コンパクトなアイコンタイル（[_DirectMessageIconTile]/[_GroupIconTile]）を
  /// 並べる。友達申請・広場参加リクエストは幅の制約上アイコン化せず、
  /// 縦表示の標準レイアウトと同じ`isSplit: false`挙動（タップでフルスクリーン
  /// 遷移）のタイルをそのまま流用する。
  ///
  /// 検索・並べ替え（2026-09-12追加、それまではこのレイアウトには無かった）:
  /// 並べ替えは標準レイアウトと同じ[_buildSortButton]をそのままアイコンボタンで
  /// 並べる。検索は112px幅にタブと検索欄を同時に置けない為、検索アイコンの
  /// タップで[_iconRailSearchOpen]を切り替え、タブ表示と標準レイアウトの
  /// [_buildSearchField]を差し替える形にした（一対・広場を横断する標準の
  /// [_buildSearchResults]とは異なり、この列では現在のタブ内で
  /// [_DirectMessageIconTile]/[_GroupIconTile]を絞り込むだけに留めている）。
  ///
  /// ヘッダー（切り替えピル＋検索・並べ替え・＋ボタン＋Divider）は固定表示の
  /// まま、本体のタイル一覧だけを標準レイアウト（[_categoryPageController]
  /// 参照）と同じ`PageView`にして、このアイコン列の幅の中だけで一対⇄広場を
  /// 横スワイプ切り替え出来るようにする（2026-09-11追加。右隣の寄合一覧側は
  /// 項目4の別のスワイプ挙動を持つため、`VerticalDivider`の左側に閉じる
  /// 必要がある）。この列は112px幅しか無く、タブ（一対/広場ピル）・検索・
  /// 並べ替え・＋ボタンのいずれも横並びにすると文字やボタンが収まりきらず
  /// オーバーフローする為、画面の向き（縦表示/横表示）に関わらず**常に
  /// 縦積み**にする（2026-09-11追加時は縦表示時のみ縦積みだったが、
  /// 2026-09-12にタブレット横表示でも縦積みのままにする方針へ変更し、
  /// 向き判定自体を廃止した）。劇画UIではその縦積みに合わせて
  /// [GekigaJointedTileList]（既定で縦積み対応・`axis`で横積みも可）で
  /// 箱枠を描く（標準レイアウトのヘッダーが使う[GekigaJointedPair]は横並び
  /// 2個専用の為、縦積みにも対応出来るこちらを使う）。
  Widget _buildIconRail(
    List<DirectMessage> directMessages,
    List<Group> groups,
    Map<String, ConversationPrefs> prefsById,
    List<FriendRequest> incomingRequests,
    List<FriendRequest> outgoingRequests,
    List<GroupJoinRequest> pendingGroupRequests,
    Set<String> blockedIds,
  ) {
    final vocab = ref.watch(vocabularyProvider);
    final strings = ref.watch(appStringsProvider);
    final sortOrder = ref.watch(conversationSortOrderProvider);
    final isGekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    // 検索結果は一対・広場・メッセージを横断する共通の[TalksSearchResultsView]
    // （`showSearchResults`側）で表示する為、ここでは非検索時の一覧
    // （`buildCategoryTiles`）にクエリでの絞り込みを持たせない
    // （2026-09-12変更、以前はこの列だけ現在のタブ内フィルタに留めていた）。
    final searchQuery = _iconRailSearchOpen
        ? _searchController.text.trim()
        : '';
    final showSearchResults = searchQuery.isNotEmpty;

    final dmTab = CategoryTab(
      liquidIndex: 0,
      labelAlignment: Alignment.centerLeft,
      tutorialTargetId: TutorialTargetIds.talkCategoryDm,
      label: vocab.dm,
      count: directMessages.length,
      unread: _dmUnreadTotal(directMessages, prefsById),
      selected: _category == _TalksCategory.dm,
      onTap: () => _setCategory(_TalksCategory.dm),
    );
    final groupTab = CategoryTab(
      liquidIndex: 1,
      labelAlignment: Alignment.centerLeft,
      tutorialTargetId: TutorialTargetIds.talkCategoryGroup,
      label: vocab.plaza,
      count: groups.length,
      unread: _groupUnreadTotal(groups, prefsById),
      selected: _category == _TalksCategory.group,
      onTap: () => _setCategory(_TalksCategory.group),
    );

    // 縦に並ぶ2つのトグルは、バッジを除いた文字の長いほうの幅を標準にして揃える（2026-11-27）。
    // 未読バッジの有る箱だけ、その分を広げる。通知の無い方は広げない（2026-12-07、ユーザー指示）。
    // 劇画は箱の寸法を別に計算するため、文字の幅を測る（太字の幅で測る）。
    double gekigaTabWidth(int ownUnread) {
      double textWidth(String text) {
        final painter = TextPainter(
          text: TextSpan(
            text: text,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        return painter.width;
      }

      // 左右の余白（14ずつ）を足す。
      // 未読バッジが有る時は、その分（余白4＋バッジ幅）を足す。
      double badgeWidth(int unread) {
        if (unread <= 0) return 0;
        final digits = unread > 99 ? 3 : '$unread'.length;
        return 4 + 10 + digits * 7;
      }

      return math.max(
            textWidth('${vocab.dm} ${directMessages.length}'),
            textWidth('${vocab.plaza} ${groups.length}'),
          ) +
          badgeWidth(ownUnread) +
          28;
    }

    // 劇画以外の箱。もう片方のバッジ無しの文字を、高さ0の見えない行として重ね、
    // 幅の下限にする。測らないので、フォントや文字の大きさの設定に追従する。
    Widget sized(CategoryTab tab, String otherText) => IntrinsicWidth(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 0,
            child: Visibility(
              visible: false,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  otherText,
                  softWrap: false,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),
          ),
          tab,
        ],
      ),
    );

    // 囲みの時の、大きなブロックの幅。2つの箱の幅に合わせる（列いっぱいに広げない）。
    final ringMerged = ref.watch(navBandMergedProvider);
    final tabsGroup = ref.watch(gekigaBoxedListProvider)
        ? LiquidTileGroup(
            itemCount: 2,
            slidePosition: _categorySlidePos,
            selectedIndex: _category == _TalksCategory.dm ? 0 : 1,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // 列の幅より文字が広い時は、箱の幅を列に収め、文字を縮める。
                double widthFor(int unread) => constraints.hasBoundedWidth
                    ? math.min(gekigaTabWidth(unread), constraints.maxWidth)
                    : gekigaTabWidth(unread);
                return Center(
                  heightFactor: 1,
                  child: GekigaJointedTileList(
                    axis: Axis.vertical,
                    seeds: [vocab.dm.hashCode, vocab.plaza.hashCode],
                    selectedFlags: [
                      _category == _TalksCategory.dm,
                      _category == _TalksCategory.group,
                    ],
                    children: [
                      SizedBox(width: widthFor(dmTab.unread), child: dmTab),
                      SizedBox(
                        width: widthFor(groupTab.unread),
                        child: groupTab,
                      ),
                    ],
                  ),
                );
              },
            ),
          )
        : LiquidTileGroup(
            itemCount: 2,
            slidePosition: _categorySlidePos,
            chipRing: true,
            selectedIndex: _category == _TalksCategory.dm ? 0 : 1,
            // 2つの箱は左端を揃え、広いほうに合わせて全体を中央に置く。文字は箱の中で左に寄せる
            // （2026-12-07、ユーザー指示）。囲みの時は、大きなブロックを箱の幅に合わせる為、ここでは
            // 幅を広げず、下で、グループごと中央に置く。
            child: Center(
              heightFactor: 1,
              widthFactor: ringMerged ? 1 : null,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sized(dmTab, '${vocab.plaza} ${groups.length}'),
                  const SizedBox(height: 4),
                  sized(groupTab, '${vocab.dm} ${directMessages.length}'),
                ],
              ),
            ),
          );

    final tabs = ringMerged && !ref.watch(gekigaBoxedListProvider)
        ? Center(heightFactor: 1, child: tabsGroup)
        : tabsGroup;

    Widget buildCategoryTiles(
      _TalksCategory category, {
      List<DirectMessage>? placeholder,
    }) {
      final isDm = placeholder != null || category == _TalksCategory.dm;
      final waiting = category == _TalksCategory.dm
          ? _dmListWaiting &&
                incomingRequests.isEmpty &&
                outgoingRequests.isEmpty
          : _groupListWaiting &&
                visiblePendingGroupRequests(
                  pendingGroupRequests,
                  groups,
                ).isEmpty;
      if (placeholder == null && waiting) {
        return _listSkeleton(
          (dms) => buildCategoryTiles(category, placeholder: dms),
          forGroups: category == _TalksCategory.group,
        );
      }
      final tiles = <Widget>[];
      if (isDm) {
        final visibleDms = (placeholder ?? directMessages)
            .where(
              (dm) => !blockedIds.contains(
                dm.otherUserId(widget.currentUser.userId),
              ),
            )
            .toList();
        final orderedDms = _applyDmSortOrder(visibleDms, sortOrder, prefsById);
        final sortedDms = _sortedByPin(orderedDms, prefsById, (dm) => dm.dmId);
        if (placeholder == null && !_dmListWaiting) {
          _rememberTalkShape(
            sortedDms,
            incomingRequests.length + outgoingRequests.length,
          );
        }
        tiles.addAll([
          if (placeholder == null) ...[
            for (final request in incomingRequests)
              _pendingRequestTile(request, compact: true),
            for (final request in outgoingRequests)
              _pendingRequestTile(request, compact: true),
          ],
          for (final dm in sortedDms)
            _DirectMessageIconTile(
              currentUser: widget.currentUser,
              dm: dm,
              unreadCount: prefsById[dm.dmId]?.unreadCount ?? 0,
              pinned: prefsById[dm.dmId]?.pinned ?? false,
              muted: prefsById[dm.dmId]?.notificationsMuted ?? false,
              selected: _selectedDm?.dmId == dm.dmId,
              onTap: () => _openDirectMessage(dm),
            ),
        ]);
      } else {
        final orderedGroups = _applyGroupSortOrder(
          groups,
          sortOrder,
          prefsById,
        );
        final sortedGroups = _sortedByPin(
          orderedGroups,
          prefsById,
          (g) => g.groupId,
        );
        tiles.addAll([
          for (final request in visiblePendingGroupRequests(
            pendingGroupRequests,
            groups,
          ))
            _PendingGroupJoinRequestTile(
              request: request,
              isSplit: false,
              onSelectPending: _selectPendingScreen,
              compact: true,
            ),
          for (final group in sortedGroups)
            _GroupIconTile(
              currentUserId: widget.currentUser.userId,
              group: group,
              unreadCount: prefsById[group.groupId]?.unreadCount ?? 0,
              pinned: prefsById[group.groupId]?.pinned ?? false,
              muted: prefsById[group.groupId]?.notificationsMuted ?? false,
              selected: _selectedGroup?.groupId == group.groupId,
              onTap: () => _openGroup(group),
            ),
        ]);
      }
      // 一対・広場を切り替えても、それぞれのスクロール位置を覚える（2026-11-14）。
      // 揺らぎのラベルは、横画面の一覧と同じ並び（[LiquidTileGroup]）で滑らせる（2026-12-25、
      // ユーザー指示）。ラベルがスクロールに付いて動くよう、並びはスクロールの内側に置く。
      final selectedId = category == _TalksCategory.dm
          ? _selectedDm?.dmId
          : _selectedGroup?.groupId;
      final selectedIndex = tiles.indexWhere(
        (t) => switch (t) {
          _DirectMessageIconTile(:final dm) => dm.dmId == selectedId,
          _GroupIconTile(:final group) => group.groupId == selectedId,
          _ => false,
        },
      );
      return SingleChildScrollView(
        key: PageStorageKey<String>('talksIconRailList-${category.name}'),
        // 上下端で跳ね返らないようにする（2026-11-23追加）。
        physics: const ClampingScrollPhysics(),
        // 列が下限まで伸びてチップの下へ潜る時は、最後のアイコンがチップの上まで上がって
        // 止まるよう、末尾にチップの帯の高さを足す（2026-12-10、[iconRailExtendsToBottom]）。
        padding: EdgeInsets.only(
          bottom:
              iconRailExtendsToBottom(
                context,
                style: TalksListLayoutStyle.iconSplit,
                mirrored: ref.watch(iconSplitMirroredProvider),
                chipAlignment: ref.watch(navChipLayoutProvider).alignment,
              )
              ? kNavChipSize + kNavChipMargin * 2
              : 0,
        ),
        child: LiquidTileGroup(
          enabled: ref.watch(selectionFlickerProvider),
          itemCount: tiles.length,
          selectedIndex: selectedIndex < 0 ? null : selectedIndex,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, tile) in tiles.indexed)
                LiquidRowIndex(index: i, child: tile),
            ],
          ),
        ),
      );
    }

    // 縦に並ぶ検索・＋のボタン。劇画UIでは並べ替えボタンと同じモノクロの箱のバッジ
    // （40px）にする（2026-11-01）。
    final isGekigaRail = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    final isBlockRail = ref.watch(appUiStyleProvider).isBoxed;
    Widget railButton({
      required IconData icon,
      required VoidCallback onPressed,
    }) {
      if (isBlockRail) {
        return Padding(
          padding: const EdgeInsets.all(2),
          child: SkeletonShape(
            child: blockIconButton(
              context,
              icon: icon,
              size: 40,
              onPressed: onPressed,
            ),
          ),
        );
      }
      if (isGekigaRail) {
        return Padding(
          padding: const EdgeInsets.all(4),
          child: SkeletonShape(
            child: GekigaIconButton(icon: icon, size: 40, onPressed: onPressed),
          ),
        );
      }
      if (ref.watch(appUiStyleProvider) == AppUiStyle.glass) {
        return Padding(
          padding: const EdgeInsets.all(4),
          child: SkeletonShape(
            child: GlassIconButton(
              icon: icon,
              size: 40,
              accentColorOverride: Theme.of(
                context,
              ).colorScheme.onSurfaceVariant,
              onPressed: onPressed,
            ),
          ),
        );
      }
      return Padding(
        padding: const EdgeInsets.all(4),
        child: SkeletonShape(
          child: flatCircleIconButton(
            context,
            icon: icon,
            size: 40,
            onPressed: onPressed,
          ),
        ),
      );
    }

    return Material(
      // 背景の粒子が出ている間は透明にして、ブロックの周りの余白にも粒子を見せる。
      color: Theme.of(context).paneFillColor,
      child: Column(
        children: [
          Padding(
            // 画面の端との余白は、アプリ共通の外周（[ScreenEdgeInset]、12）が持つ。
            // ここでは足さない（2026-12-10、ユーザー指示）。
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 4),
            child: _iconRailSearchOpen
                ? _buildSearchField(strings)
                : SingleChildScrollView(
                    scrollDirection: Axis.vertical,
                    physics: const ClampingScrollPhysics(),
                    // 余白を空けて幅が足りない時は、ブロックを縮めて収める。
                    child: ringMerged
                        ? FittedBox(fit: BoxFit.scaleDown, child: tabs)
                        : tabs,
                  ),
          ),
          // 検索・並べ替え・＋（2026-09-12追加、以前はこのレイアウトには
          // 無かった）。112px幅では横並びだとアイコンボタン3つ分の幅が収まらず
          // オーバーフローする為、常に縦並びにする（検索欄とタブを同時に
          // 並べる余白も無い為、検索アイコンのタップで上のタブ表示と
          // 切り替える）。
          Column(
            children: [
              PickZone(
                onCommit: _onIconRailSearchPressed,
                child: railButton(
                  icon: _iconRailSearchOpen ? Icons.close : Icons.search,
                  onPressed: _onIconRailSearchPressed,
                ),
              ),
              _buildSortButton(strings),
              TutorialTarget(
                id: TutorialTargetIds.talkAdd,
                child: PickZone(
                  onCommit: _showAddMenu,
                  child: railButton(icon: Icons.add, onPressed: _showAddMenu),
                ),
              ),
            ],
          ),
          const Divider(height: 1),
          Expanded(
            child: LayoutBuilder(
              builder: (context, railBox) {
                return showSearchResults
                    ? TalksSearchResultsView(
                        publicSearchLabel: _publicSearchLabel(searchQuery),
                        publicSearchBottomInset:
                            iconRailExtendsToBottom(
                              context,
                              style: TalksListLayoutStyle.iconSplit,
                              mirrored: ref.watch(iconSplitMirroredProvider),
                              chipAlignment: ref
                                  .watch(navChipLayoutProvider)
                                  .alignment,
                            )
                            ? kNavChipSize + kNavChipMargin * 2
                            : 0,
                        onSearchPublic: () =>
                            _showPublicPlazaBrowser(initialQuery: searchQuery),
                        sections: computeTalksSearchSections(
                          query: searchQuery,
                          directMessages: directMessages,
                          groups: groups,
                          blockedIds: blockedIds,
                          currentUserId: widget.currentUser.userId,
                          dmLabelResolver: (dm) => watchDmListLabel(
                            ref,
                            dm,
                            widget.currentUser.userId,
                          ),
                          messageMatches: _messageMatches,
                        ),
                        dmSectionLabel: vocab.dm,
                        groupSectionLabel: vocab.plaza,
                        messageSectionLabel: strings.talksSearchSectionMessages,
                        noResultsLabel: strings.talksSearchNoResults,
                        isGekiga: isGekiga,
                        padding: EdgeInsets.zero,
                        // 112px幅のアイコン列には絞り込みチップが収まらない。
                        showFilter: false,
                        dmSelected: (dm) => _selectedDm?.dmId == dm.dmId,
                        groupSelected: (g) =>
                            _selectedGroup?.groupId == g.groupId,
                        dmTileBuilder: (context, dm) => _DirectMessageIconTile(
                          currentUser: widget.currentUser,
                          dm: dm,
                          unreadCount: prefsById[dm.dmId]?.unreadCount ?? 0,
                          pinned: prefsById[dm.dmId]?.pinned ?? false,
                          muted:
                              prefsById[dm.dmId]?.notificationsMuted ?? false,
                          selected: _selectedDm?.dmId == dm.dmId,
                          onTap: () => _openDirectMessage(dm),
                        ),
                        groupTileBuilder: (context, group) => _GroupIconTile(
                          currentUserId: widget.currentUser.userId,
                          group: group,
                          unreadCount:
                              prefsById[group.groupId]?.unreadCount ?? 0,
                          pinned: prefsById[group.groupId]?.pinned ?? false,
                          muted:
                              prefsById[group.groupId]?.notificationsMuted ??
                              false,
                          selected: _selectedGroup?.groupId == group.groupId,
                          onTap: () => _openGroup(group),
                        ),
                        messageTileBuilder: (context, hit) =>
                            MessageSearchHitTile(
                              currentUser: widget.currentUser,
                              hit: hit,
                              compact: true,
                              onTap: () => _openMessageSearchHit(hit),
                            ),
                      )
                    : _NoHorizontalOverscroll(
                        child: NotificationListener<ScrollNotification>(
                          onNotification: _onCategoryScroll,
                          child: PageView(
                            controller: _categoryPageController,
                            // 上の通常レイアウトと同じく、端での跳ね返りを止める
                            // （2026-11-23追加）。
                            physics: const ClampingScrollPhysics(),
                            onPageChanged: _handleCategoryPageChanged,
                            children: [
                              buildCategoryTiles(_TalksCategory.dm),
                              buildCategoryTiles(_TalksCategory.group),
                            ],
                          ),
                        ),
                      );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ---- 語らい一覧（アイコンのみ）から隣のホームのタブへ（2026-12-03） ----
  // 一対・広場のページ送り（`PageView`）の端から更に引いた時だけ、ホームのタブ切り替えへ
  // 指に追従して伝える。ページ送りの通知（はみ出し）に頼らず、生のポインタで見る。
  // `Listener`は他のジェスチャーの判定に参加しないので、ページ送り・縦スクロールの邪魔をしない。
  int? _listPointer;
  Offset _listTotal = Offset.zero;
  _TalksCategory _listStartCategory = _TalksCategory.dm;

  /// 0=未判定、1=タブ切り替えとして伝えている、2=対象外（ページ送り等）。
  int _listMode = 0;
  VelocityTracker? _listVelocity;

  void _listPointerDown(PointerDownEvent e) {
    if (_listPointer != null) return;
    _listPointer = e.pointer;
    _listTotal = Offset.zero;
    _listStartCategory = _category;
    _listMode = 0;
    _listVelocity = VelocityTracker.withKind(e.kind)
      ..addPosition(e.timeStamp, e.position);
  }

  void _listPointerMove(PointerMoveEvent e) {
    if (e.pointer != _listPointer) return;
    _listVelocity?.addPosition(e.timeStamp, e.position);
    if (_listMode == 2) return;
    final drag = ref.read(homeTabDragControllerProvider);
    if (_listMode == 1) {
      drag.onDelta?.call(e.delta.dx);
      return;
    }
    _listTotal += e.delta;
    if (_listTotal.distance < kTouchSlop) return;
    final horizontal = _listTotal.dx.abs() > _listTotal.dy.abs() * 1.5;
    // 広場から左へ（次のタブ）、又は一対から右へ（前のタブ）の時だけ。それ以外は、一対⇄広場のページ送り。
    final atEdge = _listStartCategory == _TalksCategory.group
        ? _listTotal.dx < 0
        : _listTotal.dx > 0;
    if (!horizontal || !atEdge) {
      // 縦に動いた、又はページ送りの向き。以後は伝えない。
      _listMode = 2;
      return;
    }
    _listMode = 1;
    drag.onDelta?.call(_listTotal.dx);
  }

  void _listPointerEnd(PointerEvent e) {
    if (e.pointer != _listPointer) return;
    _listPointer = null;
    if (_listMode == 1) {
      final velocity = e is PointerUpEvent
          ? (_listVelocity?.getVelocity().pixelsPerSecond.dx ?? 0)
          : 0.0;
      ref.read(homeTabDragControllerProvider).onEnd?.call(velocity);
    }
    _listMode = 0;
    _listVelocity = null;
  }

  /// 一覧のデータを待っている間（アイコンの列が使う）。
  bool _dmListWaiting = false;
  bool _groupListWaiting = false;

  /// ログイン中の骨組みを、次回も同じ件数と名前の幅で出す為に覚える（2026-12-23）。
  void _rememberTalkShape(List<DirectMessage> sortedDms, int requestCount) {
    final names = ref.read(talkNameCacheProvider);
    ref.read(talkShapeCacheProvider).remember([
      for (var i = 0; i < requestCount; i++) kSkeletonNameLength,
      for (final dm in sortedDms)
        names.read(widget.currentUser.userId, dm.dmId)?.length ??
            kSkeletonNameLength,
    ]);
  }

  Widget _buildDirectMessages(
    AsyncSnapshot<List<DirectMessage>> snapshot,
    List<DirectMessage> directMessages,
    List<FriendRequest> incomingRequests,
    List<FriendRequest> outgoingRequests,
    Map<String, ConversationPrefs> prefsById,
    Set<String> blockedIds, {
    bool placeholder = false,
  }) {
    if (snapshot.connectionState == ConnectionState.waiting &&
        incomingRequests.isEmpty &&
        outgoingRequests.isEmpty) {
      return _listSkeleton(
        (dms) => _buildDirectMessages(
          AsyncSnapshot.withData(ConnectionState.active, dms),
          dms,
          const [],
          const [],
          const {},
          const {},
          placeholder: true,
        ),
      );
    }
    final remember =
        !placeholder && snapshot.connectionState != ConnectionState.waiting;
    // ブロックした相手は一対の一覧から非表示にする（会話・ブロック状態自体は
    // 保持したまま、一覧に出さないだけ。ブロック解除は設定＞語らいから行う）。
    final visibleDms = directMessages
        .where(
          (dm) =>
              !blockedIds.contains(dm.otherUserId(widget.currentUser.userId)),
        )
        .toList();
    if (visibleDms.isEmpty &&
        incomingRequests.isEmpty &&
        outgoingRequests.isEmpty) {
      if (remember) _rememberTalkShape(const [], 0);
      final dmTerm = ref.read(vocabularyProvider).dm;
      return Center(
        child: Text(
          ref.read(appStringsProvider).talksEmptyDmTemplate(dmTerm),
          style: TextStyle(color: gekigaBackgroundInk(context)),
        ),
      );
    }

    final sortOrder = ref.watch(conversationSortOrderProvider);
    final orderedDms = _applyDmSortOrder(visibleDms, sortOrder, prefsById);
    final sortedDms = _sortedByPin(orderedDms, prefsById, (dm) => dm.dmId);
    if (remember) {
      _rememberTalkShape(
        sortedDms,
        incomingRequests.length + outgoingRequests.length,
      );
    }

    if (ref.watch(gekigaBoxedListProvider)) {
      final seeds = <int>[
        for (final request in incomingRequests) request.requestId.hashCode,
        for (final request in outgoingRequests) request.requestId.hashCode,
        for (final dm in sortedDms) dm.dmId.hashCode,
      ];
      final selectedFlags = <bool>[
        for (final request in incomingRequests) _isPendingSelected(request),
        for (final request in outgoingRequests) _isPendingSelected(request),
        for (final dm in sortedDms) _isSplit && _selectedDm?.dmId == dm.dmId,
      ];
      final children = <Widget>[
        for (final request in incomingRequests)
          _pendingRequestTile(request, compact: false),
        for (final request in outgoingRequests)
          _pendingRequestTile(request, compact: false),
        for (final dm in sortedDms)
          DirectMessageTile(
            currentUser: widget.currentUser,
            dm: dm,
            pinned: prefsById[dm.dmId]?.pinned ?? false,
            muted: prefsById[dm.dmId]?.notificationsMuted ?? false,
            unreadCount: prefsById[dm.dmId]?.unreadCount ?? 0,
            selected: _isSplit && _selectedDm?.dmId == dm.dmId,
            onTap: () => _openDirectMessage(dm),
          ),
      ];
      return SingleChildScrollView(
        key: const PageStorageKey<String>('talksDmListGekiga'),
        // 上下端で跳ね返らないようにする（2026-11-23追加）。
        physics: const ClampingScrollPhysics(),
        // ヘッダー（一対/広場切り替えタブの行）と同じ左右の余白
        // （`EdgeInsets.fromLTRB(16, 12, 16, 0)`）に揃える（2026-08-04
        // 修正。以前は左右の余白が無く、一覧の箱がサイドバーの左端に
        // ぴったり付いてしまい、ヘッダーのタブより左に飛び出して見える
        // 不具合があった）。
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: FlickerFaceHidden(
          child: GekigaJointedTileList(
            seeds: seeds,
            selectedFlags: selectedFlags,
            children: children,
          ),
        ),
      );
    }

    // 囲みの時は、大きなブロックを、語らいの有る所までで区切る（2026-11-26）。
    final ringFit = ref.watch(navBandMergedProvider);
    final dmPending = incomingRequests.length + outgoingRequests.length;
    final dmSelected = sortedDms.indexWhere(
      (dm) => _isSplit && _selectedDm?.dmId == dm.dmId,
    );
    final dmList = RingListBlock(
      fitContent: true,
      child: ListView(
        shrinkWrap: ringFit,
        key: const PageStorageKey<String>('talksDmList'),
        // 上下端で跳ね返らないようにする（2026-11-23追加）。
        physics: const ClampingScrollPhysics(),
        // 選択中タイルの塗り潰し（selectedTileColor）がカラム間の
        // VerticalDividerに接して重なって見えないよう左右に余白を持たせる
        // （2026-08-12追加、settings_tab.dart/profile_tab.dartの一覧と
        // 同じ手法）。
        padding: ringListPadding(ringFit),
        children: [
          for (final request in incomingRequests)
            _pendingRequestTile(request, compact: false),
          for (final request in outgoingRequests)
            _pendingRequestTile(request, compact: false),
          for (final (i, dm) in sortedDms.indexed)
            LiquidRowIndex(
              index: dmPending + i,
              child: DirectMessageTile(
                currentUser: widget.currentUser,
                dm: dm,
                pinned: prefsById[dm.dmId]?.pinned ?? false,
                muted: prefsById[dm.dmId]?.notificationsMuted ?? false,
                unreadCount: prefsById[dm.dmId]?.unreadCount ?? 0,
                selected: _isSplit && _selectedDm?.dmId == dm.dmId,
                onTap: () => _openDirectMessage(dm),
              ),
            ),
        ],
      ),
    );
    // 囲みでない時は、選択色を、並びの動き（液体・描き・滑り）で移す（2026-11-27）。
    return ringFit
        ? dmList
        : LiquidTileGroup(
            itemCount: dmPending + sortedDms.length,
            selectedIndex: dmSelected < 0 ? null : dmPending + dmSelected,
            ringRadius: kRingListOutlineRadius,
            child: dmList,
          );
  }

  /// 一覧のデータを待っている間の骨組み。[build]には代わりの一対を渡し、本物の一覧と
  /// 同じ組み立てで描かせる（2026-12-25）。直前の全画面の骨組みから途切れないよう、待たずに出す。
  Widget _listSkeleton(
    Widget Function(List<DirectMessage> dms) build, {
    bool forGroups = false,
  }) {
    final remembered = ref.read(talkShapeCacheProvider).read();
    // 一対が無いと覚えている時は、一対には何も出さない。広場の件数は覚えていない。
    if (!forGroups && remembered != null && remembered.isEmpty) {
      return const SizedBox.shrink();
    }
    return TalksListSkeleton(
      child: build(
        talksPlaceholderDms(
          widget.currentUser.userId,
          remembered == null || remembered.isEmpty
              ? List.filled(
                  (MediaQuery.sizeOf(context).height / 64).ceil(),
                  kSkeletonNameLength,
                )
              : remembered,
        ),
      ),
    );
  }

  Widget _buildGroups(
    AsyncSnapshot<List<Group>> snapshot,
    List<Group> groups,
    Map<String, ConversationPrefs> prefsById,
    List<GroupJoinRequest> allPendingRequests,
  ) {
    // 承認済み（既にメンバー）の広場の承認待ちは出さない。
    final pendingRequests = visiblePendingGroupRequests(
      allPendingRequests,
      groups,
    );
    if (snapshot.connectionState == ConnectionState.waiting &&
        pendingRequests.isEmpty) {
      // 広場の行も、アイコンと名前の同じ形なので、代わりの一対の行で出す。
      return _listSkeleton(
        (dms) => _buildDirectMessages(
          AsyncSnapshot.withData(ConnectionState.active, dms),
          dms,
          const [],
          const [],
          const {},
          const {},
          placeholder: true,
        ),
        forGroups: true,
      );
    }
    if (groups.isEmpty && pendingRequests.isEmpty) {
      final plazaTerm = ref.read(vocabularyProvider).plaza;
      return Center(
        child: Text(
          ref.read(appStringsProvider).talksEmptyGroupTemplate(plazaTerm),
          style: TextStyle(color: gekigaBackgroundInk(context)),
        ),
      );
    }
    final sortOrder = ref.watch(conversationSortOrderProvider);
    final orderedGroups = _applyGroupSortOrder(groups, sortOrder, prefsById);
    final sortedGroups = _sortedByPin(
      orderedGroups,
      prefsById,
      (g) => g.groupId,
    );

    if (ref.watch(gekigaBoxedListProvider)) {
      final seeds = <int>[
        for (final request in pendingRequests) request.requestId.hashCode,
        for (final group in sortedGroups) group.groupId.hashCode,
      ];
      final selectedFlags = <bool>[
        for (final _ in pendingRequests) false,
        for (final group in sortedGroups)
          _isSplit && _selectedGroup?.groupId == group.groupId,
      ];
      final children = <Widget>[
        for (final request in pendingRequests)
          _PendingGroupJoinRequestTile(
            request: request,
            isSplit: _isSplit,
            onSelectPending: _selectPendingScreen,
          ),
        for (final group in sortedGroups)
          GroupTile(
            currentUserId: widget.currentUser.userId,
            group: group,
            pinned: prefsById[group.groupId]?.pinned ?? false,
            muted: prefsById[group.groupId]?.notificationsMuted ?? false,
            unreadCount: prefsById[group.groupId]?.unreadCount ?? 0,
            selected: _isSplit && _selectedGroup?.groupId == group.groupId,
            onTap: () => _openGroup(group),
          ),
      ];
      return SingleChildScrollView(
        key: const PageStorageKey<String>('talksGroupListGekiga'),
        // 上下端で跳ね返らないようにする（2026-11-23追加）。
        physics: const ClampingScrollPhysics(),
        // ヘッダー（一対/広場切り替えタブの行）と同じ左右の余白
        // （`EdgeInsets.fromLTRB(16, 12, 16, 0)`）に揃える（2026-08-04
        // 修正。以前は左右の余白が無く、一覧の箱がサイドバーの左端に
        // ぴったり付いてしまい、ヘッダーのタブより左に飛び出して見える
        // 不具合があった）。
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: FlickerFaceHidden(
          child: GekigaJointedTileList(
            seeds: seeds,
            selectedFlags: selectedFlags,
            children: children,
          ),
        ),
      );
    }

    // 囲みの時は、大きなブロックを、語らいの有る所までで区切る（2026-11-26）。
    final ringFit = ref.watch(navBandMergedProvider);
    final groupPending = pendingRequests.length;
    final groupSelected = sortedGroups.indexWhere(
      (g) => _isSplit && _selectedGroup?.groupId == g.groupId,
    );
    final groupList = RingListBlock(
      fitContent: true,
      child: ListView(
        shrinkWrap: ringFit,
        key: const PageStorageKey<String>('talksGroupList'),
        // 上下端で跳ね返らないようにする（2026-11-23追加）。
        physics: const ClampingScrollPhysics(),
        // 選択中タイルの塗り潰し（selectedTileColor）がカラム間の
        // VerticalDividerに接して重なって見えないよう左右に余白を持たせる
        // （2026-08-12追加、settings_tab.dart/profile_tab.dartの一覧と
        // 同じ手法）。
        padding: ringListPadding(ringFit),
        children: [
          for (final request in pendingRequests)
            _PendingGroupJoinRequestTile(
              request: request,
              isSplit: _isSplit,
              onSelectPending: _selectPendingScreen,
            ),
          for (final (i, group) in sortedGroups.indexed)
            LiquidRowIndex(
              index: groupPending + i,
              child: GroupTile(
                currentUserId: widget.currentUser.userId,
                group: group,
                pinned: prefsById[group.groupId]?.pinned ?? false,
                muted: prefsById[group.groupId]?.notificationsMuted ?? false,
                unreadCount: prefsById[group.groupId]?.unreadCount ?? 0,
                selected: _isSplit && _selectedGroup?.groupId == group.groupId,
                onTap: () => _openGroup(group),
              ),
            ),
        ],
      ),
    );
    // 囲みでない時は、選択色を、並びの動き（液体・描き・滑り）で移す（2026-11-27）。
    return ringFit
        ? groupList
        : LiquidTileGroup(
            itemCount: groupPending + sortedGroups.length,
            selectedIndex: groupSelected < 0
                ? null
                : groupPending + groupSelected,
            ringRadius: kRingListOutlineRadius,
            child: groupList,
          );
  }

  /// 一対/広場切り替えタブの真下に置く検索欄（2026-08-30追加）。
  /// 語らい一覧の並べ替え順を選ぶボタン（検索欄の右隣、2026-09-02追加）。
  /// ピン留めは並べ替え順に関わらず常に最優先で表示され、この設定は
  /// ピン留め内・ピン留め外それぞれの並び順のみを決める。
  Widget _buildSortButton(Strings strings, {double? size}) {
    final current = ref.watch(conversationSortOrderProvider);
    // メニューチップから滑らせてきた指を離した時は、並べ替えメニューを開く
    // （2026-11-03、`PickZone`）。
    return PickZone(
      slideFrom: false,
      onCommit: () => _sortButtonKey.currentState?._openMenu(),
      child: _skeletonShaped(
        size,
        _HoldSelectSortButton(
          key: _sortButtonKey,
          current: current,
          isGekiga: ref.watch(appUiStyleProvider) == AppUiStyle.gekiga,
          isGlass: ref.watch(appUiStyleProvider) == AppUiStyle.glass,
          size: size,
          labelOf: (order) => _sortOrderLabel(strings, order),
          onSelected: (order) =>
              ref.read(conversationSortOrderProvider.notifier).setOrder(order),
        ),
      ),
    );
  }

  /// 縦の列（[size]がnull）は、余白の内側のボタンに目印を付ける（`_railButton`）。
  Widget _skeletonShaped(double? size, Widget child) =>
      size == null ? child : SkeletonShape(child: child);

  final GlobalKey<_HoldSelectSortButtonState> _sortButtonKey = GlobalKey();

  String _sortOrderLabel(Strings strings, ConversationSortOrder order) {
    switch (order) {
      case ConversationSortOrder.recent:
        return strings.conversationSortRecent;
      case ConversationSortOrder.kana:
        return strings.conversationSortKana;
      case ConversationSortOrder.unreadFirst:
        return strings.conversationSortUnreadFirst;
    }
  }

  /// 横画面で寄合一覧サイドバーがある語らいを選んでいる時だけ、検索欄を
  /// 寄合一覧の右端（区切り線）までの長さにして、
  /// 寄合一覧の上まで伸ばす（2026-11-09）。伸びた部分は寄合一覧に被らないよう、
  /// 寄合一覧の項目を検索欄の高さぶん下げる（[talksSearchInset]）。寄合
  /// サイドバーが無い語らい（`roomsEnabled`がfalse）・縦画面では、「伸ばして
  /// 寄合一覧に収める」という前提自体が成り立たない為、[_buildPopSearchField]
  /// はこの浮いた検索欄自体を出さない（2026-11-23変更、ユーザー指示。以前は
  /// 寄合一覧の無い語らいでもサイドバー幅の縮めた箱を浮かせていたが、
  /// メッセージ画面を全画面表示にすると収め先が無いままメッセージ画面の上に
  /// 被ってしまっていた）。伸びた検索欄は`OverlayPortal`で描き、元の位置には
  /// 同じ高さの透明な置き物を残して一覧の配置を保つ。
  bool get _searchWide {
    if (!_isSplit) return false;
    return _category == _TalksCategory.dm
        ? (_selectedDm?.roomsEnabled ?? false)
        : (_selectedGroup?.roomsEnabled ?? false);
  }

  Widget _buildPopSearchField(Strings strings) {
    // 横画面かつ寄合一覧サイドバーがある語らいの間は、常に同じ木
    // （置き物＋浮いた検索欄）にし、変えるのは浮いた検索欄の目標の幅だけに
    // する（2026-11-09）。以前は寄合一覧が出る時に木ごと入れ替えていた為、
    // 浮いた検索欄が出るまでの1フレームは検索欄がどこにも無く（一瞬消える）、
    // 入力中の文字・カーソルも途切れていた。寄合一覧が無い語らい（`wide`が
    // false）では、伸ばして収める先自体が無い為、浮いた検索欄は出さず
    // 通常の（縦画面と同じ）検索欄のままにする（2026-11-23変更、ユーザー指示）。
    final split = _isSplit;
    final wide = _searchWide;
    // 寄合一覧が有る語らい→無い語らいへ移った時は、検索欄を、左へスライドして縮める
    // （寄合一覧のスライドと同じ動き、2026-11-26）。縮み終わるまで、浮いた検索欄を残す。
    // 終わりは、寄合一覧の収納の終わりに合わせる（2026-12-09）。
    if (split && !wide && _searchOverlay.isShowing) _searchHolding = true;
    if (wide) _searchHolding = false;
    final overlayTree = split && (wide || _searchHolding);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (split && wide) {
        if (!_searchOverlay.isShowing) {
          _searchOverlay.show();
          // 置き物を透明にする為に、もう1度描き直す。
          setState(() {});
        }
        final box = _searchBoxKey.currentContext?.findRenderObject();
        if (box is RenderBox &&
            box.hasSize &&
            (box.size.height - _searchFieldHeight).abs() > 0.5) {
          // 検索欄の実際の高さ（UIスタイルで違う）を一度だけ測り直す。
          setState(() => _searchFieldHeight = box.size.height);
        }
      } else if (_searchOverlay.isShowing &&
          (!split || (_searchHolding && _exitingKey == null))) {
        // 収納が終わった（または寄合一覧が動かずに切り替わった）ので、浮いた検索欄を消す。
        _searchOverlay.hide();
        setState(() => _searchHolding = false);
      }
    });
    if (!overlayTree) return _buildSearchField(strings);
    return CompositedTransformTarget(
      key: _searchBoxKey,
      link: _searchLink,
      child: OverlayPortal(
        controller: _searchOverlay,
        overlayChildBuilder: (context) {
          final media = MediaQuery.of(context);
          final box = _searchBoxKey.currentContext?.findRenderObject();
          final left = box is RenderBox && box.attached
              ? box.localToGlobal(Offset.zero).dx
              : 16.0;
          final avail = (media.size.width - left - 16).clamp(200.0, 4000.0);
          // 右端は、寄合一覧とメッセージ画面の区切り線に揃える（2026-11-09）。
          // 語らい一覧の右端までの距離（左の余白16を除く）＋区切り線のつかみ代＋
          // 寄合一覧の幅＋つかみ代の半分（見える線は中央）。文字が長い時は右へ
          // 伸ばさず、ここで止めて文字をスクロールさせる。
          final drag = ref.read(iconSplitDragProvider);
          final roomListWidth =
              drag?.list ??
              iconSplitWidths(
                scale: ref.read(animatedTextScaleProvider),
                screenWidth: media.size.width,
                layout: ref.read(iconSplitLayoutProvider),
                showPeek: true,
              ).list;
          final wideWidth =
              (_lastComputerListWidth -
                      16 +
                      kIconSplitHandleWidth +
                      roomListWidth +
                      kIconSplitHandleWidth / 2 -
                      _kSearchRightGap)
                  .clamp(200.0, avail);
          return ValueListenableBuilder<double>(
            valueListenable: _chatExpandCollapse,
            builder: (context, chatExpand, _) {
              // メッセージ画面の全画面化（[_chatExpandCollapse]）が進むほど、
              // 語らい一覧が畳まれ寄合一覧が左へスライドしてくる（2026-11-23追加）。
              // 置き物（検索欄の左端）自体はRowの最初の子として常に画面左端で
              // 固定されたままな為、何もしないと検索欄の右端（元は語らい一覧＋
              // 寄合一覧の幅）がそのまま残り、スライドしてきたメッセージ画面に
              // 被って見えてしまう。全画面化が完了した時点で寄合一覧の左端も
              // 画面左端まで来る為、幅を[wideWidth]（進行度0）から
              // `roomListWidth - _kSearchRightGap`（進行度1、進行度0の時と同じ
              // 右の余白ぶんだけ寄合一覧の右端の手前で止める）まで線形に縮めれば、
              // 常に寄合一覧の右端の手前とぴったり揃う（2026-11-23、全画面化
              // した状態でわずかにメッセージ画面側へはみ出していた不具合の修正）。
              final collapsedWidth = roomListWidth - _kSearchRightGap;
              // 寄合一覧が無い語らいでは、通常の幅（語らい一覧の幅）まで縮む。
              final narrowWidth = _searchPlaceholderWidth;
              // 寄合一覧が有る時の幅。収納中も、縮み始めの幅として使う。
              final expandedWidth =
                  (wideWidth - (wideWidth - collapsedWidth) * chatExpand)
                      .clamp(collapsedWidth, avail)
                      .toDouble();
              return CompositedTransformFollower(
                link: _searchLink,
                showWhenUnlinked: false,
                child: Align(
                  alignment: Alignment.topLeft,
                  // 左端を固定して、右へスライドして伸びる・縮む。寄合一覧と同じ
                  // アニメーションで幅を決め、時間・曲線・始まりのコマを揃える（2026-12-09）。
                  child: RoomSlideSearchBox(
                    // 動く間だけ購読する。`_roomSlideCtl.value`は`build`の中で戻すので、
                    // 常に購読すると描画中の更新になる。
                    animation: _entryKey != null || _exitingKey != null
                        ? _roomSlideCtl
                        : null,
                    narrowWidth: narrowWidth,
                    wideWidth: expandedWidth,
                    wide: wide,
                    entering: _entryKey != null,
                    child: Material(
                      type: MaterialType.transparency,
                      child: _buildSearchField(strings),
                    ),
                  ),
                ),
              );
            },
          );
        },
        // 置き物: 高さ・幅を保つだけで、押せない。浮いた検索欄が出るまでの
        // 1フレームだけは見せて、検索欄がどこにも無い瞬間を作らない。
        child: LayoutBuilder(
          builder: (context, constraints) {
            if ((constraints.maxWidth - _searchPlaceholderWidth).abs() > 0.5) {
              _searchPlaceholderWidth = constraints.maxWidth;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() {});
              });
            }
            return Opacity(
              opacity: _searchOverlay.isShowing ? 0 : 1,
              child: IgnorePointer(child: _buildSearchField(strings)),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSearchField(
    Strings strings, {
    bool autofocus = false,
    VoidCallback? onSubmitted,
    VoidCallback? onTapOpen,
    FocusNode? focusNode,
  }) {
    final field = TalksSearchField(
      controller: _searchController,
      hintText: strings.talksSearchHint,
      autofocus: autofocus,
      focusNode: focusNode,
      onTapOpen: onTapOpen,
      onSubmitted: onSubmitted,
      onChanged: _onSearchTextChanged,
      onClear: () => setState(() {
        _searchController.clear();
        _messageSearchDebounce?.cancel();
        _messageSearchSession.clear();
        _messageMatches = const [];
      }),
    );
    return SkeletonShape(radius: 24, child: field);
  }

  /// 検索欄に入力がある間、一対/広場/メッセージ内容の3区分でまとめて表示する
  /// （2026-08-30追加、2026-09-12にメッセージ内容検索・3区分表示へ拡張）。
  /// フレンド申請・広場参加リクエストは「語らい」そのものではないため対象外。
  Widget _buildSearchResults(
    String query,
    List<DirectMessage> directMessages,
    List<Group> groups,
    Map<String, ConversationPrefs> prefsById,
    Set<String> blockedIds,
    Strings strings,
  ) {
    final vocab = ref.watch(vocabularyProvider);
    final sections = computeTalksSearchSections(
      query: query,
      directMessages: directMessages,
      groups: groups,
      blockedIds: blockedIds,
      currentUserId: widget.currentUser.userId,
      dmLabelResolver: (dm) =>
          watchDmListLabel(ref, dm, widget.currentUser.userId),
      messageMatches: _messageMatches,
    );

    return TalksSearchResultsView(
      publicSearchLabel: _publicSearchLabel(query),
      // 標準の1列の一覧は、縦画面でチップの下まで伸びる。
      publicSearchBottomInset:
          standardListExtendsToBottom(
            context,
            style: ref.watch(talksListLayoutStyleProvider),
          )
          ? kNavChipSize + kNavChipMargin * 2
          : 0,
      onSearchPublic: () => _showPublicPlazaBrowser(initialQuery: query),
      sections: sections,
      dmSectionLabel: vocab.dm,
      groupSectionLabel: vocab.plaza,
      messageSectionLabel: strings.talksSearchSectionMessages,
      noResultsLabel: strings.talksSearchNoResults,
      isGekiga: ref.watch(appUiStyleProvider) == AppUiStyle.gekiga,
      dmSelected: (dm) => _isSplit && _selectedDm?.dmId == dm.dmId,
      groupSelected: (g) => _isSplit && _selectedGroup?.groupId == g.groupId,
      dmTileBuilder: (context, dm) => DirectMessageTile(
        currentUser: widget.currentUser,
        dm: dm,
        pinned: prefsById[dm.dmId]?.pinned ?? false,
        muted: prefsById[dm.dmId]?.notificationsMuted ?? false,
        unreadCount: prefsById[dm.dmId]?.unreadCount ?? 0,
        selected: _isSplit && _selectedDm?.dmId == dm.dmId,
        onTap: () {
          // 検索結果は一対・広場を横断して表示する為、タップした種類
          // に`_category`を合わせてから開く（合わせないと`_buildDetailPane`
          // が表示中タブ側の選択状態しか見ず、分割表示のペインが
          // 切り替わらない、2026-08-30発覚・修正）。
          _selectCategory(_TalksCategory.dm);
          _openDirectMessage(dm);
        },
      ),
      groupTileBuilder: (context, group) => GroupTile(
        currentUserId: widget.currentUser.userId,
        group: group,
        pinned: prefsById[group.groupId]?.pinned ?? false,
        muted: prefsById[group.groupId]?.notificationsMuted ?? false,
        unreadCount: prefsById[group.groupId]?.unreadCount ?? 0,
        selected: _isSplit && _selectedGroup?.groupId == group.groupId,
        onTap: () {
          _selectCategory(_TalksCategory.group);
          _openGroup(group);
        },
      ),
      messageTileBuilder: (context, hit) => MessageSearchHitTile(
        currentUser: widget.currentUser,
        hit: hit,
        onTap: () => _openMessageSearchHit(hit),
      ),
    );
  }

  /// [ConversationSortOrder]に応じて一対の一覧を並べ替える（ピン留めの
  /// 優先適用は呼び出し側の[_sortedByPin]が別途行う、2026-09-02追加）。
  /// `recent`はリポジトリのstreamが既に`lastMessageAt`降順で返しているため
  /// 何もしない（`DirectMessageRepository.watchDirectMessages`参照）。
  List<DirectMessage> _applyDmSortOrder(
    List<DirectMessage> dms,
    ConversationSortOrder order,
    Map<String, ConversationPrefs> prefsById,
  ) {
    switch (order) {
      case ConversationSortOrder.recent:
        return dms;
      case ConversationSortOrder.kana:
        // 検索機能と同じ`dmSearchLabel`（呼び名優先、無ければ@RhingID）を
        // 比較キーに使う。ソート中に何度も同じ値を計算しないよう先に
        // dmId→ラベルのマップを作る。
        final labelByDmId = <String, String>{
          for (final dm in dms)
            dm.dmId: watchDmListLabel(ref, dm, widget.currentUser.userId),
        };
        return [...dms]..sort(
          (a, b) => compareKana(labelByDmId[a.dmId]!, labelByDmId[b.dmId]!),
        );
      case ConversationSortOrder.unreadFirst:
        return [...dms]..sort((a, b) {
          final unreadDiff =
              (_isDmUnread(b, prefsById) ? 1 : 0) -
              (_isDmUnread(a, prefsById) ? 1 : 0);
          if (unreadDiff != 0) return unreadDiff;
          return (b.lastMessageAt?.millisecondsSinceEpoch ?? 0).compareTo(
            a.lastMessageAt?.millisecondsSinceEpoch ?? 0,
          );
        });
    }
  }

  /// 一対・広場それぞれの未読件数の合計（切り替えトグルのバッジ用、2026-12-05）。
  int _dmUnreadTotal(
    List<DirectMessage> dms,
    Map<String, ConversationPrefs> prefsById,
  ) => dms.fold(0, (sum, dm) => sum + (prefsById[dm.dmId]?.unreadCount ?? 0));

  int _groupUnreadTotal(
    List<Group> groups,
    Map<String, ConversationPrefs> prefsById,
  ) => groups.fold(
    0,
    (sum, g) => sum + (prefsById[g.groupId]?.unreadCount ?? 0),
  );

  /// 相手が送った直近メッセージを、自分がまだ既読にしていないか
  /// （2026-09-02追加。未読管理の仕組み自体を持たない為、
  /// `DirectMessage.lastMessageSenderId`と`ConversationPrefs.lastReadAt`の
  /// 2フィールド比較だけで近似する。厳密な未読件数管理ではない）。
  bool _isDmUnread(DirectMessage dm, Map<String, ConversationPrefs> prefsById) {
    final lastMessageAt = dm.lastMessageAt;
    if (lastMessageAt == null) return false;
    if (dm.lastMessageSenderId == null ||
        dm.lastMessageSenderId == widget.currentUser.userId) {
      return false;
    }
    final lastReadAt = prefsById[dm.dmId]?.lastReadAt;
    if (lastReadAt == null) return true;
    return lastReadAt.compareTo(lastMessageAt) < 0;
  }

  /// [_applyDmSortOrder]の広場版。
  List<Group> _applyGroupSortOrder(
    List<Group> groups,
    ConversationSortOrder order,
    Map<String, ConversationPrefs> prefsById,
  ) {
    switch (order) {
      case ConversationSortOrder.recent:
        return groups;
      case ConversationSortOrder.kana:
        return [...groups]..sort((a, b) => compareKana(a.name, b.name));
      case ConversationSortOrder.unreadFirst:
        return [...groups]..sort((a, b) {
          final unreadDiff =
              (_isGroupUnread(b, prefsById) ? 1 : 0) -
              (_isGroupUnread(a, prefsById) ? 1 : 0);
          if (unreadDiff != 0) return unreadDiff;
          return (b.lastMessageAt?.millisecondsSinceEpoch ?? 0).compareTo(
            a.lastMessageAt?.millisecondsSinceEpoch ?? 0,
          );
        });
    }
  }

  /// [_isDmUnread]の広場版。
  bool _isGroupUnread(Group group, Map<String, ConversationPrefs> prefsById) {
    final lastMessageAt = group.lastMessageAt;
    if (lastMessageAt == null) return false;
    if (group.lastMessageSenderId == null ||
        group.lastMessageSenderId == widget.currentUser.userId) {
      return false;
    }
    final lastReadAt = prefsById[group.groupId]?.lastReadAt;
    if (lastReadAt == null) return true;
    return lastReadAt.compareTo(lastMessageAt) < 0;
  }

  static List<T> _sortedByPin<T>(
    List<T> items,
    Map<String, ConversationPrefs> prefsById,
    String Function(T) idOf,
  ) {
    final pinned = <T>[];
    final unpinned = <T>[];
    for (final item in items) {
      if (prefsById[idOf(item)]?.pinned ?? false) {
        pinned.add(item);
      } else {
        unpinned.add(item);
      }
    }
    return [...pinned, ...unpinned];
  }
}

/// 「一対」「広場」を横並びで切り替えるタブ。件数チップ付き。
/// 劇画スタイルでは選択中=白地黒字／未選択=黒地白字のモノクロボックス
/// （[GekigaJointedPair]）にする（2026-08-03追加、appUiStyleProviderを見る
/// ためConsumerWidget化）。
class CategoryTab extends ConsumerWidget {
  const CategoryTab({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.unread = 0,
    this.tutorialTargetId,
    this.slidable = true,
    this.liquidIndex,
    this.labelAlignment = Alignment.center,
  });

  /// 箱の中の文字の位置。縦に並べた時は、左端を揃える為に左にする（2026-12-07）。
  final Alignment labelAlignment;

  /// この分類の未読の合計（2026-12-05）。1以上の時だけ、件数の右に小さなバッジで出す。
  final int unread;

  /// 水が流れ込む並び（`LiquidTileGroup`）の中での番号（2026-11-26）。指定があれば、選択色を
  /// 水で移す。劇画は従来どおり即時に切り替える。
  final int? liquidIndex;

  /// メニューチップから滑らせてきた指が乗ったら、その場で選ぶか（2026-11-03、
  /// `PickZone`）。語らいの一対/広場のタブだけ有効にする。
  final bool slidable;

  /// 使い方ガイドの目印のid（2026-10-17追加）。指定があれば、このタブを目印として登録する。
  final String? tutorialTargetId;

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liquid = liquidIndex;
    final built = liquid != null
        ? LiquidTile(
            index: liquid,
            builder: (context, sel) =>
                _buildTab(context, ref, selectedOverride: sel),
          )
        : _buildTab(context, ref);
    // 未読バッジが付く・消える・桁が変わると、箱の幅が変わる。その変わり目を滑らせる
    // （2026-12-06）。左端を固定して、右へ伸び縮みさせる。影は箱の外へ描かれるので、切らない。
    // 劇画は、2つの箱を1つの枠で囲む作りで、枠が幅の変化に追従しないため対象外。
    final animated = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga
        ? built
        : AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.centerLeft,
            clipBehavior: Clip.none,
            child: built,
          );
    final shaped = SkeletonShape(radius: 12, child: animated);
    final tab = slidable
        ? PickZone(onEnter: selected ? null : onTap, child: shaped)
        : shaped;
    final id = tutorialTargetId;
    return id == null ? tab : TutorialTarget(id: id, child: tab);
  }

  Widget _buildTab(
    BuildContext context,
    WidgetRef ref, {
    bool? selectedOverride,
  }) {
    final selected = selectedOverride ?? this.selected;
    final isGekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    if (isGekiga) {
      // 外枠（モノクロボックス）は呼び出し側の`GekigaJointedPair`が
      // 2つのタブをまとめて描くため、ここでは内容（Material+InkWell+Text）
      // だけを返す（2026-08-04変更、以前は`GekigaPanelBox`で自前で囲んで
      // いた）。
      final fg = selected ? GekigaColors.panel : gekigaTextColor(context);
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            // 縦幅・フォントサイズをフラットスタイル側（vertical:6,
            // fontSize:16）に揃える（2026-08-04変更）。横方向だけは、
            // フラット側に無いジグザグ枠の線に文字が重ならないよう
            // 14を維持する。
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            // 幅が文字より広い時（縦に並べて同じ幅に揃えた時）は、文字を中央に置く。
            child: Align(
              alignment: labelAlignment,
              heightFactor: 1,
              widthFactor: 1,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _CategoryTabLabel(
                  text: '$label $count',
                  unread: unread,
                  fontSize: 16,
                  color: fg,
                  badgeColor: fg,
                  badgeTextColor: selected
                      ? gekigaTextColor(context)
                      : GekigaColors.panel,
                  maxLines: 1,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final colorScheme = Theme.of(context).colorScheme;
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final background = selected ? colorScheme.primary : colorScheme.surface;
    // ガラスも、選択中は「アクセント上の文字色」（`onPrimary`）にする（2026-12-12、ユーザー指示）。
    final foreground = selected
        ? colorScheme.onPrimary
        : colorScheme.onSurfaceVariant;

    final content = Padding(
      // 劇画側（上の分岐、vertical:6）と同じ「ラベルと件数を1つの
      // Textにまとめる」構成に揃え、独立した件数バッジ分の余白を
      // 無くすことでチップ1つあたりの幅を縮めている（2026-08-12
      // 変更。以前は件数を別`Container`の丸バッジにしていたが、
      // 幅が増えて狭い画面で「一対/広場」チップが1行に収まらず
      // 折り返される不具合があった）。横幅（14→8）・フォントサイズ
      // （16→13）もさらに詰め、英語表示（"Private"/"Plaza"は日本語の
      // 「一対」「広場」より幅を取る）でも横スクロール無しで260px幅の
      // サイドバーに収まるようにした（2026-08-27変更）。
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      // 幅が文字より広い時（囲みで2つのタブを同じ幅にした時）は、文字を中央に置く（2026-11-26）。
      child: Align(
        alignment: labelAlignment,
        heightFactor: 1,
        widthFactor: 1,
        child: _CategoryTabLabel(
          text: '$label $count',
          unread: unread,
          fontSize: 13,
          color: foreground,
          // 選択中は塗りがアクセントなので、バッジは文字色の面にして埋もれさせない。
          badgeColor: selected ? colorScheme.onPrimary : colorScheme.primary,
          badgeTextColor: selected
              ? colorScheme.primary
              : colorScheme.onPrimary,
        ),
      ),
    );

    if (ref.watch(appUiStyleProvider) == AppUiStyle.kinari) {
      // 紙肌: 選択中は、アクセントカラーのへこんだ面、他は紙のへこんだ面（2026-11-27）。
      return KinariInset(
        color: colorScheme.surface,
        well: selected ? colorScheme.primary : null,
        radius: 20,
        depth: selected ? 2.2 : 1,
        child: InkWell(
          customBorder: appInkShape(context, BorderRadius.circular(20)),
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: selected ? colorScheme.onPrimary : colorScheme.onSurface,
            ),
            child: content,
          ),
        ),
      );
    }

    if (ref.watch(appUiStyleProvider).isBoxed) {
      return blockMaterialBox(
        context,
        color: selected
            ? colorScheme.primary
            : (Theme.of(context).brightness == Brightness.light
                  ? Colors.white
                  : colorScheme.surface),
        child: InkWell(
          onTap: onTap,
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: selected ? colorScheme.onPrimary : colorScheme.onSurface,
            ),
            child: content,
          ),
        ),
      );
    }

    if (isGlass) {
      return GlassSurface(
        variant: GlassVariant.card,
        borderRadius: BorderRadius.circular(20),
        accentColorOverride: selected ? colorScheme.primary : null,
        child: Material(
          color: selected
              ? colorScheme.primary.withValues(alpha: 0.45)
              : Colors.transparent,
          child: InkWell(onTap: onTap, child: content),
        ),
      );
    }

    // 囲みの時は、箱も線も持たない。選択の印は、並びが塗りだけの丸で描く。
    if (RingListScope.styleOf(context) != null) {
      return Material(
        color: Colors.transparent,
        shape: appStadium(context),
        child: InkWell(
          onTap: onTap,
          customBorder: appStadium(context),
          child: content,
        ),
      );
    }

    // フラット: アクセントカラーの線で囲む。
    return Material(
      color: background,
      shape: appShape(
        context,
        20,
        side: BorderSide(color: colorScheme.primary),
      ),
      child: InkWell(
        customBorder: appInkShape(context, BorderRadius.circular(20)),
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: content,
      ),
    );
  }
}

/// [CategoryTab]の文字。件数の右に、未読があれば小さな丸いバッジを添える（2026-12-05）。
/// 選択中の塗りと同じ色にならないよう、バッジの色は呼び出し側が決める。
class _CategoryTabLabel extends StatelessWidget {
  const _CategoryTabLabel({
    required this.text,
    required this.unread,
    required this.fontSize,
    required this.color,
    required this.badgeColor,
    required this.badgeTextColor,
    this.maxLines,
  });

  final String text;
  final int unread;
  final double fontSize;
  final Color color;
  final Color badgeColor;
  final Color badgeTextColor;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      maxLines: maxLines,
      softWrap: maxLines == null ? null : false,
      style: TextStyle(
        // 選択中も、同じ太さ（2026-11-27）。選択は、箱の色で表す。
        fontWeight: FontWeight.normal,
        color: color,
        fontSize: fontSize,
      ),
    );
    if (unread <= 0) return label;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        label,
        const SizedBox(width: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: appBoxDecoration(
            context,
            color: badgeColor,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            unread > 99 ? '99+' : '$unread',
            style: TextStyle(
              color: badgeTextColor,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ),
        ),
      ],
    );
  }
}

/// 届いている／送った友達申請を表す行。一対リストの最上部に表示される。
/// 自分が送った友達申請・広場参加リクエストがまだ承認されていない間、
/// タップした時に開く軽量なプレビュー画面。実際のメッセージ画面
/// （`ChatScreen`）はfirestore.rules上、未承認の間は`rooms`/`messages`
/// サブコレクションを読めず開けない為、タイトル（相手の呼び名/広場名）
/// と「承認を待っています」系の文言だけを表示する専用画面で代替する
/// （2026-08-04追加）。`Scaffold`/`AppBar`はisGekiga分岐を持たず、
/// アンビエントの`Theme`（劇画スタイルなら`GekigaTheme`）にそのまま従う。
/// 承認待ちの一対・広場を開いた時に、メッセージ一覧の上に常時表示する
/// バナー（[ChatScreen.banner]に渡す。`chat_panes.dart`の
/// `_SeveranceBanner`等と同じ用途だが、操作ボタンを持たない読み取り専用、
/// 2026-08-05新規）。
class _PendingApprovalBanner extends StatelessWidget {
  const _PendingApprovalBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return plainBannerSurface(
      context,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(message),
      ),
    );
  }
}

/// 届いた友達申請の承認・拒否（メッセージ画面のバナー、2026-11-17）。以前は一覧の行の右端に
/// ボタンを詰めていて、名前の列が潰れて崩れていた。承認・拒否が終わったら[onDone]で画面を
/// 閉じる。失敗は握りつぶさず、バナーに出す。
class _FriendRequestDecisionBanner extends ConsumerStatefulWidget {
  const _FriendRequestDecisionBanner({
    required this.request,
    required this.onDone,
  });

  final FriendRequest request;
  final void Function(bool accepted) onDone;

  @override
  ConsumerState<_FriendRequestDecisionBanner> createState() =>
      _FriendRequestDecisionBannerState();
}

class _FriendRequestDecisionBannerState
    extends ConsumerState<_FriendRequestDecisionBanner> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _respond(bool accept) async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await ref
          .read(friendRepositoryProvider)
          .respond(request: widget.request, accept: accept);
      if (mounted) widget.onDone(accept);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final message = widget.request.message?.trim();
    return plainBannerSurface(
      context,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 文字色は、バナーの面に合わせて外側が与える。
            Text(strings.friendRequestIncomingSubtitle),
            if (message != null && message.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(message, style: const TextStyle(fontSize: 12)),
            ],
            if (_failed) ...[
              const SizedBox(height: 4),
              // 赤い文字は、アクセントカラーの面で読めないので使わない。
              Text(
                strings.friendRequestRespondFailed,
                style: const TextStyle(fontSize: 12),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                // 文字色はアクセントカラーにしない（CLAUDE.mdの方針、テーマの一括対応に任せる）。
                TextButton(
                  onPressed: _busy ? null : () => _respond(false),
                  child: Text(strings.friendRequestDecline),
                ),
                FilledButton(
                  onPressed: _busy ? null : () => _respond(true),
                  child: Text(strings.friendRequestAccept),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 自分が送った、承認待ちの広場参加リクエストを一覧の先頭に表示するタイル。
/// タップしても実際の広場は開けない（まだメンバーではない為）ので、
/// 承認待ちであることを伝える[_PendingApprovalScreen]を開く
/// （2026-08-04変更、以前はAlertDialogだった）。
class _PendingGroupJoinRequestTile extends ConsumerWidget {
  const _PendingGroupJoinRequestTile({
    required this.request,
    required this.isSplit,
    required this.onSelectPending,
    this.compact = false,
  });

  final GroupJoinRequest request;

  /// [_FriendRequestTile.isSplit]と同じ（2026-08-05追加）。
  final bool isSplit;
  final ValueChanged<Widget?> onSelectPending;

  /// アイコンレール（「アイコン＋寄合一覧」、幅が狭い）用。承認済みの広場と
  /// 同じコンパクトなアイコンタイル（[_ConversationIconTile]）で描く
  /// （2026-10-11追加、以前は通常の`ListTile`が狭い幅で名前が折り返して崩れた）。
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final uiStyle = ref.watch(appUiStyleProvider);
    final isGekiga = uiStyle == AppUiStyle.gekiga;
    return FutureBuilder<GroupInvitePreview?>(
      future: ref
          .read(groupRepositoryProvider)
          .getInvitePreview(request.groupId),
      builder: (context, snapshot) {
        final preview = snapshot.data;
        final declined = request.status == GroupJoinRequestStatus.declined;
        final statusIcon = declined
            ? Icons.cancel_outlined
            : Icons.hourglass_top_outlined;
        final leadingWidget = uiStyle == AppUiStyle.glass
            ? GlassAvatar(
                size: 40,
                image: preview?.iconUrl != null
                    ? cachedNetworkImage(preview!.iconUrl!)
                    : null,
                fallback: preview?.iconUrl == null
                    ? Icon(
                        statusIcon,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      )
                    : null,
              )
            : appCircleAvatar(
                context,
                backgroundImage: preview?.iconUrl != null
                    ? cachedNetworkImage(preview!.iconUrl!)
                    : null,
                backgroundColor: avatarBackdropColor(
                  context,
                  preview?.iconFocal,
                ),
                foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
                child: preview?.iconUrl == null ? Icon(statusIcon) : null,
              );
        final titleText = preview?.name ?? '...';
        void onTap() {
          // 画面を閉じる時（承認・削除）にはこのタイルが既に破棄されていることが
          // ある為、`Navigator`はここで先に取得しておく（破棄後の`context`では
          // `Navigator.of`が失敗して、削除が成功しても画面が閉じなかった）。
          final navigator = isSplit ? null : Navigator.of(context);
          final screen = ChatScreen(
            title: titleText,
            currentUserId: request.requesterId,
            isDm: false,
            messagesStream: Stream.value(const <Message>[]),
            onSend:
                (
                  _, {
                  silent = false,
                  replyTo,
                  mentions = MessageMentions.none,
                  sendAt,
                }) async {},
            disabled: true,
            // 承認待ち→却下に変わった時に、開いたままの画面も追従する
            // （バナーが申請の状態を購読し、却下なら結果と削除ボタンを出す）。
            banner: _GroupJoinStatusBanner(
              groupId: request.groupId,
              userId: request.requesterId,
              // 削除した・承認されて不要になった時は、この画面を閉じる。
              onClose: () {
                if (isSplit) {
                  onSelectPending(null);
                } else {
                  navigator?.maybePop();
                }
              },
            ),
          );
          if (isSplit) {
            onSelectPending(screen);
          } else {
            // _FriendRequestTileと同じ理由（吹き出しが無く
            // InteractiveSwipeBackScope経由の戻る中継が機能しない為、
            // slideBackRouteで画面全体をラップする、2026-08-12追加、
            // 2026-09-12にインタラクティブなスライドへ変更）。
            Navigator.of(
              context,
            ).push(slideBackRoute<void>(builder: (context) => screen));
          }
        }

        if (compact) {
          return _ConversationIconTile(
            conversationId: request.groupId,
            userId: request.requesterId,
            avatar: leadingWidget,
            label: titleText,
            unreadCount: 0,
            pinned: false,
            muted: false,
            selected: false,
            onTap: onTap,
            gesturesEnabled: false,
          );
        }

        if (isGekiga) {
          return GekigaTileContent(
            leading: leadingWidget,
            title: Text(titleText),
            subtitle: declined ? Text(strings.groupJoinDeclinedSubtitle) : null,
            onTap: onTap,
          );
        }

        return ListTile(
          leading: leadingWidget,
          title: Text(titleText),
          subtitle: declined ? Text(strings.groupJoinDeclinedSubtitle) : null,
          onTap: onTap,
        );
      },
    );
  }
}

/// 自分が送った広場の参加リクエストの状態を、開いた画面の上部に出すバナー
/// （2026-10-13）。承認待ちは従来の「長の承認をお待ちください」、**却下された**
/// 時は結果と「削除する」ボタン（押すと自分の却下済みリクエストを削除して
/// 一覧から消し、画面を閉じる）。申請の状態を購読するので、開いたままの画面も
/// 却下された瞬間に切り替わる。
class _GroupJoinStatusBanner extends ConsumerStatefulWidget {
  const _GroupJoinStatusBanner({
    required this.groupId,
    required this.userId,
    required this.onClose,
  });

  final String groupId;
  final String userId;
  final VoidCallback onClose;

  @override
  ConsumerState<_GroupJoinStatusBanner> createState() =>
      _GroupJoinStatusBannerState();
}

class _GroupJoinStatusBannerState
    extends ConsumerState<_GroupJoinStatusBanner> {
  bool _closed = false;

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final requests = ref.watch(myGroupJoinRequestsProvider(widget.userId));
    final outcome = joinRequestOutcome(requests.value, widget.groupId);

    // 承認されて申請が対象から外れた（既にメンバー）なら、承認待ちの画面は
    // もう不要。閉じておかないと、退会した時にこの古い画面へ戻ってしまう。
    if (outcome == JoinRequestOutcome.gone && !_closed) {
      _closed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onClose();
      });
    }
    // 承認された・削除された直後は、画面が閉じるまでの間「承認待ち」に戻って
    // 見えないよう、何も出さない。
    if (outcome == JoinRequestOutcome.gone) return const SizedBox.shrink();
    if (outcome != JoinRequestOutcome.declined) {
      return _PendingApprovalBanner(message: strings.groupJoinPending);
    }

    GroupJoinRequest? declined;
    for (final r in requests.value ?? const <GroupJoinRequest>[]) {
      if (r.groupId == widget.groupId) declined = r;
    }
    return plainBannerSurface(
      context,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Expanded(child: Text(strings.groupJoinDeclined)),
            TextButton(
              onPressed: declined == null
                  ? null
                  : () async {
                      // 二重に押されても、削除と画面を閉じる処理は1回だけ。
                      if (_closed) return;
                      try {
                        await ref
                            .read(groupRepositoryProvider)
                            .dismissJoinRequest(declined!);
                        if (_closed) return;
                        _closed = true;
                        widget.onClose();
                      } catch (e) {
                        if (!context.mounted) return;
                        showAutoDismissBanner(
                          context,
                          message: strings.genericErrorTemplate(e),
                        );
                      }
                    },
              child: Text(strings.groupJoinDismissButton),
            ),
          ],
        ),
      ),
    );
  }
}

/// 一対の相手の呼び名（無ければ@RhingID、`truncateName`適用前）。
/// [DirectMessageTile]の表示ラベルと`_TalksTabState._buildSearchResults`の
/// 検索対象ラベルの計算がズレないよう共通化する（2026-08-30追加）。
String dmSearchLabel(
  AppUser? otherUser,
  DirectMessage dm,
  String currentUserId, {
  Map<String, String>? aliases,
}) {
  // 自分が指定した呼び名（[aliases]）があれば優先する（2026-11-06）。
  return resolveDisplayName(
    alias: aliasOf(aliases, dm.otherUserId(currentUserId)),
    nickname: otherUser?.effectiveNicknameFor(dm.dmId)?.text,
    rhingSeed: dm.otherRhingSeed(currentUserId),
  );
}

/// 一対の相手の名前（2026-12-08、2026-12-10に全ての場面へ広げた）。語らい一覧・検索・転送先で使う。
/// 優先順は、自分が付けた呼び名、相手のカードの呼び名、端末に覚えた名前。**`@Rhing Seed`は、相手の
/// 文書が確定し、呼び名が本当に無い時だけ出す。**読み込み中・取得の失敗では、Seedへ落とさず、
/// 覚えた名前、無ければ空欄にする（相手の文書が無く、何も分からない時だけ、最後の手段としてSeed）。
/// 端末に覚えるのは呼び名だけで、Seedは覚えない。
/// 語らい一覧の、一対の相手のアイコン（2026-12-22）。[watchDmListLabel]の、アイコン版。
/// 相手の文書が届いていれば、その値を使い、端末に覚える。届く前は、覚えた値を返す。これで、起動直後も、
/// 行ができた最初のフレームから、アイコンを描ける（覚えた画像は[warmUpTalkIcons]が先に読み込む）。
/// 相手の文書が確定して、アイコンが無い時だけ、アイコン無しにする。
({String? url, ImageFocal? focal}) watchDmListIcon(
  WidgetRef ref,
  DirectMessage dm,
  String currentUserId,
) {
  if (isTalksPlaceholder(dm)) return (url: null, focal: null);
  final user = ref.watch(watchedUserProvider(dm.otherUserId(currentUserId)));
  final cache = ref.watch(talkIconCacheProvider);
  final other = user.value;
  if (other != null) {
    final url = other.effectiveIconFor(dm.dmId)?.url;
    if (url == null) {
      cache.forget(currentUserId, dm.dmId);
      return (url: null, focal: null);
    }
    final focal = other.effectiveIconFocalFor(dm.dmId);
    cache.remember(currentUserId, dm.dmId, url, focal);
    return (url: url, focal: focal);
  }
  final cached = cache.read(currentUserId, dm.dmId);
  return (url: cached?.url, focal: cached?.focal);
}

var _labelDiagCount = 0;

String watchDmListLabel(WidgetRef ref, DirectMessage dm, String currentUserId) {
  if (isTalksPlaceholder(dm)) {
    return dm.participantRhingSeeds[dm.otherUserId(currentUserId)] ?? '';
  }
  final otherUserId = dm.otherUserId(currentUserId);
  final user = ref.watch(watchedUserProvider(otherUserId));
  // 診断（2026-12-22）: 一覧の行が名前を決める呼び出しの、最初の数件を記録する。
  if (_labelDiagCount < 8) {
    _labelDiagCount++;
    UserWatchLog.instance.record(
      'row label',
      detail:
          'user=${user.isLoading
              ? 'loading'
              : user.hasError
              ? 'error'
              : 'value'}'
          '${user.hasError ? ' type=${user.error.runtimeType} msg=${user.error.toString().replaceAll(RegExp(r'\\s+'), ' ').substring(0, user.error.toString().length.clamp(0, 200))} stack=${(user.stackTrace ?? StackTrace.empty).toString().split('\\n').take(6).map((l) => l.replaceAll(RegExp(r'\\s+'), ' ').trim()).join(' < ')}' : ''}',
    );
  }
  final aliases = ref.watch(myContactAliasesProvider);
  final cache = ref.watch(talkNameCacheProvider);
  final seed = '@${dm.otherRhingSeed(currentUserId)}';
  // 以前の版が覚えてしまったSeedは、使わない。
  final cachedRaw = cache.read(currentUserId, dm.dmId);
  final cached = (cachedRaw == null || cachedRaw == seed) ? null : cachedRaw;
  final alias = aliasOf(aliases.value, otherUserId);
  if (alias != null) return alias;
  final nickname = user.value?.effectiveNicknameFor(dm.dmId)?.text.trim();
  if (nickname != null && nickname.isNotEmpty) {
    cache.remember(currentUserId, dm.dmId, nickname);
    return nickname;
  }
  // 呼び名が無い。相手の文書と呼び名の表が確定した時だけ、本当に無いとみなしてSeedを出す。
  final confirmedNone = user.hasValue && user.value != null && aliases.hasValue;
  if (confirmedNone) return seed;
  // 読み込み中・取得の失敗。覚えた名前、無ければ、読み込み中は空欄。失敗が続く時は、何も出せないので
  // 最後の手段としてSeed。
  final failed = user.hasError || user.hasValue;
  return cached ?? (failed ? seed : '');
}

/// 語らい一覧の最新メッセージプレビュー文字列。テキスト/通話サマリーは
/// 送信時に切り詰め済みの本文（[DirectMessage.lastMessagePreview]/
/// [Group.lastMessagePreview]）をそのまま使い、画像/動画/ファイル/
/// スタンプはロケール依存のためUI側でラベルを組み立てる（2026-09-02追加）。
/// メッセージが1件も無い会話は`contentType`がnullで、プレビュー自体を
/// 出さない。
/// 語らい一覧の、添付・ぺったんなどの表記。新着の帯でも使う。
String? conversationPreviewLabel(
  Strings strings,
  Vocabulary vocabulary,
  String? contentType,
  String? textPreview,
) {
  switch (contentType) {
    case null:
      return null;
    case 'text':
    case 'call':
      return textPreview;
    case 'image':
      return strings.talksListPreviewImage;
    case 'video':
      return strings.talksListPreviewVideo;
    case 'file':
      return strings.talksListPreviewFile;
    case 'multi':
      return strings.talksListPreviewMulti;
    case 'sticker':
      return '[${vocabulary.sticker}]';
    default:
      return textPreview;
  }
}

/// ぺったんが最後のメッセージの時の、画像のURL（語らい一覧で絵にする、2026-12-02）。
/// `lastMessagePreview`に入っている。無い（古いデータ）・URLでない時はnull＝文字の表記。
String? _conversationPreviewStickerUrl(String? contentType, String? preview) =>
    contentType == 'sticker' && preview != null && preview.startsWith('http')
    ? preview
    : null;

/// 使い方ガイドの練習用の一対（練習相手）の行だけ、ガイドの目印として登録する
/// （2026-10-17追加）。通常の一対は何も巻かない。
Widget tutorialTargetForDm(DirectMessage dm, Widget tile) =>
    dm.dmId.startsWith(practiceDmIdPrefix)
    ? TutorialTarget(id: TutorialTargetIds.practiceFriend, child: tile)
    : tile;

class DirectMessageTile extends ConsumerWidget {
  const DirectMessageTile({
    required this.currentUser,
    required this.dm,
    required this.pinned,
    required this.muted,
    required this.unreadCount,
    required this.onTap,
    this.selected = false,
    this.pendingRequest,
    super.key,
  });

  /// 承認前の友達申請（2026-11-17）。指定すると、普段の一対と同じ箱のまま、副題を申請の
  /// 状態の文言に、未読数を「!」にする。ピン留め・通知オフの操作は付けない（実在する
  /// 一対ではないため）。[dm]は[DirectMessage.pendingFrom]で作ったもの。
  final FriendRequest? pendingRequest;

  final AppUser currentUser;
  final DirectMessage dm;
  final bool pinned;
  final bool muted;
  final int unreadCount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // コンピューターでは、2秒以上ホバーすると相手のプロフィールカードを右上に
    // 出す（2026-10-13、`HoverProfileCard`）。
    final otherUser = isTalksPlaceholder(dm)
        ? null
        : ref
              .watch(watchedUserProvider(dm.otherUserId(currentUser.userId)))
              .value;
    return HoverProfileCard(
      user: otherUser,
      conversationId: dm.dmId,
      child: tutorialTargetForDm(dm, _buildTile(context, ref)),
    );
  }

  Widget _buildTile(BuildContext context, WidgetRef ref) {
    final label = watchDmListLabel(ref, dm, currentUser.userId);
    final icon = watchDmListIcon(ref, dm, currentUser.userId);
    final iconUrl = icon.url;
    final iconFocal = icon.focal;
    final uiStyle = ref.watch(appUiStyleProvider);
    final isGekiga = uiStyle == AppUiStyle.gekiga;
    final isGlass = uiStyle == AppUiStyle.glass;
    final colorScheme = Theme.of(context).colorScheme;
    // 劇画では選択中のタイルが白地黒字に反転する為、アイコン未設定時の
    // 代替アイコンも同じく反転させる（2026-10-21、そのままだと白地に白で
    // 見えなくなる）。他のスタイルは従来どおり。
    // 揺らぎは行に面が無いので、選んでもアイコンの色は元のまま（2026-12-25、ユーザー指示）。
    final onFill = selected && !ref.watch(selectionFlickerProvider);
    final gekigaAwareIconColor = isGekiga
        ? (onFill ? GekigaColors.panel : gekigaTextColor(context))
        // 選択中の行は、ガラスも含めて、「アクセント上の文字色」にする
        // （2026-12-12、ユーザー指示）。
        : (onFill ? colorScheme.onPrimary : colorScheme.onSurfaceVariant);
    final request = pendingRequest;
    final previewLabel = request != null
        ? (request.toUserId == currentUser.userId
              ? ref.watch(appStringsProvider).friendRequestIncomingSubtitle
              : ref.watch(appStringsProvider).friendRequestOutgoingSubtitle)
        : conversationPreviewLabel(
            ref.watch(appStringsProvider),
            ref.watch(vocabularyProvider),
            dm.lastMessageContentType,
            dm.lastMessagePreview,
          );
    final previewSticker = _conversationPreviewStickerUrl(
      dm.lastMessageContentType,
      dm.lastMessagePreview,
    );
    Widget gestures(Widget child) => request != null
        ? child
        : _ConversationGestures(
            conversationId: dm.dmId,
            userId: currentUser.userId,
            pinned: pinned,
            muted: muted,
            child: child,
          );

    final Widget avatarWidget = isGlass
        ? GlassAvatar(
            size: 40,
            image: iconUrl != null ? cachedNetworkImage(iconUrl) : null,
            focal: iconFocal,
            fallback: iconUrl != null
                ? null
                : Icon(Icons.person, color: gekigaAwareIconColor),
          )
        : FocalCircleAvatar(
            blockFrame: true,
            // 劇画は、アイコン+寄合一覧のアイコン列（[_DirectMessageIconTile]）と同じ、
            // 角が尖った四角の枠にする。選択中は白地なので、枠は黒。
            gekigaFrameColor: isGekiga
                ? (onFill ? GekigaColors.panel : GekigaColors.onPanel)
                : null,
            gekigaInverted: onFill,
            url: iconUrl,
            focal: iconFocal,
            foregroundColor: gekigaAwareIconColor,
            fallback: const Icon(Icons.person),
          );
    final leadingWidget = SkeletonShape(child: avatarWidget);
    // 時刻は副題の行の右端（＝行の下端）に置く。名前の行は右端までを使える
    // ため、時刻の幅で名前が途切れない（2026-11-06）。
    final subtitleWidget = ConversationSubtitle(
      preview: previewLabel,
      stickerUrl: previewSticker,
      lastMessageAt: dm.lastMessageAt?.toDate(),
    );
    // [onAccent]は、行がアクセントカラーで塗られているか。
    Widget trailingWidget(bool onAccent) => _ConversationTrailing(
      pinned: pinned,
      muted: muted,
      unreadCount: unreadCount,
      selected: selected,
      onAccent: onAccent,
      showAttention: request != null,
      conversationId: request == null ? dm.dmId : null,
    );

    // ガラス・劇画の行も、他のスタイルと同じく[DrawSelectionTile]を通す（2026-12-12、ユーザー指示）。
    // 通さないと、並び（[LiquidTileGroup]）の選択の動き（衝撃・液体・描き・滑り）が、この行に届かない。
    if (isGekiga) {
      return gestures(
        DrawSelectionTile(
          selected: selected,
          builder: (context, sel) => GekigaTileContent(
            selected: sel,
            leading: leadingWidget,
            title: _ConversationTitle(
              text: label,
              suffix: trailingWidget(sel),
              shrink: true,
            ),
            subtitle: subtitleWidget,
            onTap: onTap,
          ),
        ),
      );
    }

    if (isGlass) {
      // 選択中は、「アクセント上の文字色」にする（2026-12-12、ユーザー指示）。
      return gestures(
        DrawSelectionTile(
          selected: selected,
          builder: (context, sel) {
            final fg = sel
                ? colorScheme.onPrimary
                : colorScheme.onSurfaceVariant;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: GlassSurface(
                variant: GlassVariant.card,
                borderRadius: BorderRadius.circular(12),
                accentColorOverride: sel ? colorScheme.primary : null,
                child: Material(
                  color: sel
                      ? colorScheme.primary.withValues(alpha: 0.45)
                      : Colors.transparent,
                  child: ListTile(
                    iconColor: fg,
                    textColor: fg,
                    leading: leadingWidget,
                    title: _ConversationTitle(
                      text: label,
                      suffix: trailingWidget(sel),
                    ),
                    subtitle: subtitleWidget,
                    onTap: onTap,
                  ),
                ),
              ),
            );
          },
        ),
      );
    }

    return gestures(
      DrawSelectionTile(
        selected: selected,
        builder: (context, sel) => BlockTalkTileWrap(
          selected: sel,
          child: ListTile(
            shape: appShape(context, 12),
            // 「丸で囲む」の時は、塗らず、枠で囲む（[BlockTalkTileWrap]）。
            // チョークは、塗りを[BlockTalkTileWrap]の質感付きの塗りだけに任せる
            // （ListTileのベタ塗りが、粉の抜けの下に透けるため、2026-11-27）。
            selected:
                sel &&
                RingListScope.styleOf(context) == null &&
                !isChalkTheme(context) &&
                !isKinariTheme(context),
            selectedTileColor: colorScheme.primary,
            selectedColor: colorScheme.onPrimary,
            iconColor: chalkSelectedFg(context, sel),
            textColor: chalkSelectedFg(context, sel),
            leading: leadingWidget,
            title: _ConversationTitle(
              text: label,
              suffix: trailingWidget(
                sel && RingListScope.styleOf(context) == null,
              ),
            ),
            subtitle: subtitleWidget,
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}

class _JoinRequestBadge extends StatelessWidget {
  const _JoinRequestBadge({required this.count, required this.onAccent});

  final int count;

  /// [UnreadBadge.onAccent]と同じ。
  final bool onAccent;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final fill = onAccent ? colorScheme.onPrimary : colorScheme.primary;
    final ink = onAccent ? colorScheme.primary : colorScheme.onPrimary;
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.person_add_alt_1, size: 12, color: ink),
        const SizedBox(width: 2),
        Text(
          count > 99 ? '99+' : '$count',
          style: TextStyle(fontSize: 11, color: ink),
        ),
      ],
    );
    // 紙肌: アクセントの札も、へこませる。
    if (isKinariTheme(context)) {
      return KinariInset(
        color: fill,
        radius: 10,
        depth: 2.2,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: row,
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: appBoxDecoration(
        context,
        color: fill,
        borderRadius: BorderRadius.circular(10),
      ),
      child: row,
    );
  }
}

class GroupTile extends ConsumerWidget {
  const GroupTile({
    required this.currentUserId,
    required this.group,
    required this.pinned,
    required this.muted,
    required this.unreadCount,
    required this.onTap,
    this.selected = false,
    super.key,
  });

  final String currentUserId;
  final Group group;
  final bool pinned;
  final bool muted;
  final int unreadCount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // コンピューターでは、広場のプロフィールカードが設定されていればホバーで
    // 右上に出す（2026-10-13、`HoverProfileCard.group`）。
    return HoverProfileCard.group(
      card: group.profileCard,
      child: _buildTile(context, ref),
    );
  }

  Widget _buildTile(BuildContext context, WidgetRef ref) {
    final iconUrl = group.profileCard?.iconUrl;
    // 起動の直後に、一覧の通知を待つ間、画像を先に読み込めるよう、端末に覚える（2026-12-22）。
    if (iconUrl != null) {
      ref
          .read(talkIconCacheProvider)
          .remember(
            currentUserId,
            group.groupId,
            iconUrl,
            group.profileCard?.iconFocal,
          );
    }
    final uiStyle = ref.watch(appUiStyleProvider);
    final isGekiga = uiStyle == AppUiStyle.gekiga;
    final isGlass = uiStyle == AppUiStyle.glass;
    final colorScheme = Theme.of(context).colorScheme;
    final displayName = group.name;
    // 劇画では選択中のタイルが白地黒字に反転する為、アイコン未設定時の
    // 代替アイコンも同じく反転させる（2026-10-21、そのままだと白地に白で
    // 見えなくなる）。他のスタイルは従来どおり。
    // 揺らぎは行に面が無いので、選んでもアイコンの色は元のまま（2026-12-25、ユーザー指示）。
    final onFill = selected && !ref.watch(selectionFlickerProvider);
    final gekigaAwareIconColor = isGekiga
        ? (onFill ? GekigaColors.panel : gekigaTextColor(context))
        // 選択中の行は、ガラスも含めて、「アクセント上の文字色」にする
        // （2026-12-12、ユーザー指示）。
        : (onFill ? colorScheme.onPrimary : colorScheme.onSurfaceVariant);
    final previewLabel = conversationPreviewLabel(
      ref.watch(appStringsProvider),
      ref.watch(vocabularyProvider),
      group.lastMessageContentType,
      group.lastMessagePreview,
    );
    final previewSticker = _conversationPreviewStickerUrl(
      group.lastMessageContentType,
      group.lastMessagePreview,
    );

    final Widget avatarWidget = isGlass
        ? GlassAvatar(
            size: 40,
            image: iconUrl != null ? cachedNetworkImage(iconUrl) : null,
            focal: group.profileCard?.iconFocal,
            fallback: iconUrl != null
                ? null
                : Icon(Icons.groups, color: gekigaAwareIconColor),
          )
        : FocalCircleAvatar(
            blockFrame: true,
            // 劇画は、アイコン列（[_GroupIconTile]）と同じ、角が尖った四角の枠にする。
            gekigaFrameColor: isGekiga
                ? (onFill ? GekigaColors.panel : GekigaColors.onPanel)
                : null,
            gekigaInverted: onFill,
            url: iconUrl,
            focal: group.profileCard?.iconFocal,
            foregroundColor: gekigaAwareIconColor,
            fallback: const Icon(Icons.groups),
          );
    final leadingWidget = SkeletonShape(child: avatarWidget);
    final subtitleWidget = ConversationSubtitle(
      preview: previewLabel,
      stickerUrl: previewSticker,
      groupId: group.groupId,
      lastMessageAt: group.lastMessageAt?.toDate(),
    );
    // 承認出来る広場にだけ、承認待ちの参加リクエスト件数を出す（2026-10-11追加）。
    // 権限の無い人が購読するとpermission-deniedになるため権限を先に確認する。
    final canManageJoinRequests = hasGroupPermission(
      group: group,
      userId: currentUserId,
      permission: GroupPermission.manageJoinRequests,
    );
    final joinRequestCount = canManageJoinRequests
        ? (ref
                  .watch(pendingJoinRequestsProvider(group.groupId))
                  .value
                  ?.length ??
              0)
        : 0;
    // [onAccent]は、行がアクセントカラーで塗られているか。
    Widget trailingWidget(bool onAccent) {
      final base = _ConversationTrailing(
        pinned: pinned,
        muted: muted,
        unreadCount: unreadCount,
        selected: selected,
        onAccent: onAccent,
        conversationId: group.groupId,
      );
      if (joinRequestCount == 0) return base;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _JoinRequestBadge(count: joinRequestCount, onAccent: onAccent),
          const SizedBox(width: 8),
          base,
        ],
      );
    }

    if (isGekiga) {
      return _ConversationGestures(
        conversationId: group.groupId,
        userId: currentUserId,
        pinned: pinned,
        muted: muted,
        child: DrawSelectionTile(
          selected: selected,
          builder: (context, sel) => GekigaTileContent(
            selected: sel,
            leading: leadingWidget,
            title: _ConversationTitle(
              text: displayName,
              suffix: trailingWidget(sel),
              shrink: true,
            ),
            subtitle: subtitleWidget,
            onTap: onTap,
          ),
        ),
      );
    }

    if (isGlass) {
      // 選択中は、「アクセント上の文字色」にする（2026-12-12、ユーザー指示）。
      return _ConversationGestures(
        conversationId: group.groupId,
        userId: currentUserId,
        pinned: pinned,
        muted: muted,
        child: DrawSelectionTile(
          selected: selected,
          builder: (context, sel) {
            final fg = sel
                ? colorScheme.onPrimary
                : colorScheme.onSurfaceVariant;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: GlassSurface(
                variant: GlassVariant.card,
                borderRadius: BorderRadius.circular(12),
                accentColorOverride: sel ? colorScheme.primary : null,
                child: Material(
                  color: sel
                      ? colorScheme.primary.withValues(alpha: 0.45)
                      : Colors.transparent,
                  child: ListTile(
                    iconColor: fg,
                    textColor: fg,
                    leading: leadingWidget,
                    title: _ConversationTitle(
                      text: displayName,
                      suffix: trailingWidget(sel),
                    ),
                    subtitle: subtitleWidget,
                    onTap: onTap,
                  ),
                ),
              ),
            );
          },
        ),
      );
    }

    return _ConversationGestures(
      conversationId: group.groupId,
      userId: currentUserId,
      pinned: pinned,
      muted: muted,
      child: DrawSelectionTile(
        selected: selected,
        builder: (context, sel) => BlockTalkTileWrap(
          selected: sel,
          child: ListTile(
            shape: appShape(context, 12),
            // 「丸で囲む」の時は、塗らず、枠で囲む（[BlockTalkTileWrap]）。
            // チョークは、塗りを[BlockTalkTileWrap]の質感付きの塗りだけに任せる
            // （ListTileのベタ塗りが、粉の抜けの下に透けるため、2026-11-27）。
            selected:
                sel &&
                RingListScope.styleOf(context) == null &&
                !isChalkTheme(context) &&
                !isKinariTheme(context),
            selectedTileColor: colorScheme.primary,
            selectedColor: colorScheme.onPrimary,
            iconColor: chalkSelectedFg(context, sel),
            textColor: chalkSelectedFg(context, sel),
            leading: leadingWidget,
            title: _ConversationTitle(
              text: displayName,
              suffix: trailingWidget(
                sel && RingListScope.styleOf(context) == null,
              ),
            ),
            subtitle: subtitleWidget,
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}

/// [_buildIconRail]の一対タイル（2026-09-11追加）。データの取得は
/// [DirectMessageTile]と同じ（相手のアイコン・呼び名）だが、表示は
/// アイコン＋名前のコンパクトな[_ConversationIconTile]に差し替えている。
class _DirectMessageIconTile extends ConsumerWidget {
  const _DirectMessageIconTile({
    required this.currentUser,
    required this.dm,
    required this.unreadCount,
    required this.pinned,
    required this.muted,
    required this.selected,
    required this.onTap,
    this.pendingRequest,
  });

  /// 承認前の友達申請（2026-11-17、[DirectMessageTile.pendingRequest]と同じ）。
  final FriendRequest? pendingRequest;

  final AppUser currentUser;
  final DirectMessage dm;
  final int unreadCount;
  final bool pinned;
  final bool muted;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // コンピューターでは、2秒以上ホバーすると相手のプロフィールカードを右上に
    // 出す（2026-10-13、`HoverProfileCard`）。
    final otherUser = isTalksPlaceholder(dm)
        ? null
        : ref
              .watch(watchedUserProvider(dm.otherUserId(currentUser.userId)))
              .value;
    return HoverProfileCard(
      user: otherUser,
      conversationId: dm.dmId,
      child: tutorialTargetForDm(dm, _buildTile(context, ref)),
    );
  }

  Widget _buildTile(BuildContext context, WidgetRef ref) {
    final label = watchDmListLabel(ref, dm, currentUser.userId);
    final icon = watchDmListIcon(ref, dm, currentUser.userId);
    final iconUrl = icon.url;
    final iconFocal = icon.focal;
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final isGekigaStyle = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    final colorScheme = Theme.of(context).colorScheme;
    // 揺らぎは、選択中の面を持たないので、アイコンの枠と記号も、選択前の色にする。
    final onFill = selected && !ref.watch(selectionFlickerProvider);
    return _ConversationIconTile(
      conversationId: dm.dmId,
      userId: currentUser.userId,
      avatar: isGlass
          ? GlassAvatar(
              size: 40,
              image: iconUrl != null ? cachedNetworkImage(iconUrl) : null,
              focal: iconFocal,
              fallback: iconUrl != null
                  ? null
                  : Icon(
                      Icons.person,
                      color: onFill
                          ? colorScheme.onPrimary
                          : colorScheme.onSurfaceVariant,
                    ),
            )
          : FocalCircleAvatar(
              blockFrame: true,
              // 劇画は、版画と同じ太さの、角が尖った四角の枠（影は無し）。選択中は白地なので、枠は黒。
              gekigaFrameColor: isGekigaStyle
                  ? (onFill ? GekigaColors.panel : GekigaColors.onPanel)
                  : null,
              gekigaInverted: onFill,
              url: iconUrl,
              focal: iconFocal,
              // 選択中でガラス以外は、アクセントの塗りの上なので、塗りの反対色にする。
              foregroundColor: onFill
                  ? colorScheme.onPrimary
                  : colorScheme.onSurfaceVariant,
              fallback: const Icon(Icons.person),
            ),
      label: label,
      unreadCount: unreadCount,
      pinned: pinned,
      muted: muted,
      selected: selected,
      onTap: onTap,
      attention: pendingRequest != null,
      gesturesEnabled: pendingRequest == null,
    );
  }
}

/// [_buildIconRail]の広場タイル（2026-09-11追加）。[_DirectMessageIconTile]と
/// 同じ構成の広場版。
class _GroupIconTile extends ConsumerWidget {
  const _GroupIconTile({
    required this.currentUserId,
    required this.group,
    required this.unreadCount,
    required this.pinned,
    required this.muted,
    required this.selected,
    required this.onTap,
  });

  final String currentUserId;
  final Group group;
  final int unreadCount;
  final bool pinned;
  final bool muted;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // コンピューターでは、広場のプロフィールカードが設定されていればホバーで
    // 右上に出す（2026-10-13、`HoverProfileCard.group`）。
    return HoverProfileCard.group(
      card: group.profileCard,
      child: _buildTile(context, ref),
    );
  }

  Widget _buildTile(BuildContext context, WidgetRef ref) {
    final iconUrl = group.profileCard?.iconUrl;
    // 起動の直後に、一覧の通知を待つ間、画像を先に読み込めるよう、端末に覚える（2026-12-22）。
    if (iconUrl != null) {
      ref
          .read(talkIconCacheProvider)
          .remember(
            currentUserId,
            group.groupId,
            iconUrl,
            group.profileCard?.iconFocal,
          );
    }
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final isGekigaStyle = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    final colorScheme = Theme.of(context).colorScheme;
    // 揺らぎは、選択中の面を持たないので、アイコンの枠と記号も、選択前の色にする。
    final onFill = selected && !ref.watch(selectionFlickerProvider);
    return _ConversationIconTile(
      conversationId: group.groupId,
      userId: currentUserId,
      avatar: isGlass
          ? GlassAvatar(
              size: 40,
              image: iconUrl != null ? cachedNetworkImage(iconUrl) : null,
              focal: group.profileCard?.iconFocal,
              fallback: iconUrl != null
                  ? null
                  : Icon(
                      Icons.groups,
                      color: onFill
                          ? colorScheme.onPrimary
                          : colorScheme.onSurfaceVariant,
                    ),
            )
          : FocalCircleAvatar(
              blockFrame: true,
              // 劇画は、版画と同じ太さの、角が尖った四角の枠（影は無し）。選択中は白地なので、枠は黒。
              gekigaFrameColor: isGekigaStyle
                  ? (onFill ? GekigaColors.panel : GekigaColors.onPanel)
                  : null,
              gekigaInverted: onFill,
              url: iconUrl,
              focal: group.profileCard?.iconFocal,
              foregroundColor: onFill
                  ? colorScheme.onPrimary
                  : colorScheme.onSurfaceVariant,
              fallback: const Icon(Icons.groups),
            ),
      label: group.name,
      unreadCount: unreadCount,
      pinned: pinned,
      muted: muted,
      selected: selected,
      onTap: onTap,
    );
  }
}

/// [_buildIconRail]用の汎用コンパクトタイル（アイコン＋名前を小さく＋未読
/// バッジ、2026-09-11追加）。UIスタイル（劇画/ガラス/フラット）毎の
/// 専用デザインは持たず、`Theme.of(context).colorScheme`（3スタイルとも
/// テーマ側で調整済み）にそのまま追従する簡易実装。
class _ConversationIconTile extends ConsumerWidget {
  const _ConversationIconTile({
    required this.conversationId,
    required this.userId,
    required this.avatar,
    required this.label,
    required this.unreadCount,
    required this.pinned,
    required this.muted,
    required this.selected,
    required this.onTap,
    this.gesturesEnabled = true,
    this.attention = false,
  });

  /// 未読数の代わりに「!」を出す（承認待ちの友達申請、2026-11-17）。
  final bool attention;

  /// falseなら長押しのピン留め・ミュートメニューを付けない（承認待ちの広場は
  /// まだメンバーではなく`conversationPrefs`へ書けない為、2026-10-11追加）。
  final bool gesturesEnabled;
  final String conversationId;
  final String userId;
  final Widget avatar;
  final String label;
  final int unreadCount;
  final bool pinned;
  final bool muted;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final uiStyle = ref.watch(appUiStyleProvider);
    // 揺らぎは、面を持たず、後ろのラベルだけで選択を示す。文字・記号は、選択前の色。
    final flicker = ref.watch(selectionFlickerProvider);
    final selected = this.selected && !flicker;
    // 選択中の面に載る文字・アイコンの色（劇画は白黒反転、チョーク・紙肌は選択中がアクセントの面）。
    final labelColor = switch (uiStyle) {
      AppUiStyle.gekiga =>
        selected ? GekigaColors.panel : gekigaTextColor(context),
      // フラットも、選択中はアクセントカラーで塗り潰す（2026-11-27、ユーザー指示）。
      AppUiStyle.chalk ||
      AppUiStyle.kinari ||
      AppUiStyle.flat ||
      AppUiStyle.slant ||
      // 版画も、選択中はアクセントで塗る（`isBlockTheme`の枝）ので、塗りの反対色にする。
      AppUiStyle.block =>
        selected ? colorScheme.onPrimary : colorScheme.onSurface,
      _ => colorScheme.onSurface,
    };
    final slantTile = uiStyle == AppUiStyle.slant;
    final tile = InkWell(
      borderRadius: slantTile ? null : BorderRadius.circular(12),
      customBorder: slantTile ? const SlantBorder() : null,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: slantTile
            ? slantDecoration(color: selected ? colorScheme.primary : null)
            : appBoxDecoration(
                context,
                // 選択中は、アクセントカラーで塗り潰す（2026-11-27。以前は18%の薄い塗り）。この
                // `tile`は、フラットだけが、そのまま使う（他のデザインは、中身だけを取り出して使う）。
                color: selected ? colorScheme.primary : null,
                // 非選択は、アクセントカラーの線で囲む（2026-11-27、ユーザー指示）。選択中は塗りと同じ色の
                // 線で、大きさを揃える。
                border: Border.all(color: colorScheme.primary, width: 1.5),
                borderRadius: BorderRadius.circular(12),
              ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // アイコン列の幅が広い時（[kIconSplitSideLabelMinWidth]以上）は、名前をアイコンの
            // 下ではなく横に出し、とても狭い時（[kIconSplitIconOnlyMaxWidth]以下）は名前を
            // 出さずアイコンだけにする（2026-11-05）。列の幅は、タイルの余白（左右計20px）を
            // 足し戻して求める。
            final railWidth = constraints.maxWidth + 20;
            final sideLabel = railWidth >= kIconSplitSideLabelMinWidth;
            final iconOnly = railWidth <= kIconSplitIconOnlyMaxWidth;
            // 紙肌の件数はアクセントカラーなので、選択中の塗りの上では配色を入れ替える。
            final kinariOnAccent =
                selected && RingListScope.styleOf(context) == null;
            final avatarStack = Stack(
              clipBehavior: Clip.none,
              children: [
                // アバターは固定の大きさ（40px）で作られている為、「一覧の大きさ」の拡大率
                // （`scaledSplitPane`が`IconTheme`の大きさに載せている）に合わせて拡大する
                // （2026-11-05）。
                SkeletonShape(
                  child: Builder(
                    builder: (context) {
                      final avatarScale =
                          (IconTheme.of(context).size ?? 24.0) / 24.0;
                      return SizedBox(
                        width: 40.0 * avatarScale,
                        height: 40.0 * avatarScale,
                        child: FittedBox(
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: _railAvatarFrame(
                              context,
                              uiStyle,
                              selected: selected,
                              child: avatar,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                // ピン留め中は、アバターの左上にピンを出す（2026-11-05、「アイコン＋寄合一覧」
                // でもピン留めが分かるように。通常の一覧は右側のtrailingに出している）。
                if (pinned)
                  Positioned(
                    left: -4,
                    top: -4,
                    child: Builder(
                      builder: (context) {
                        final pinScale =
                            (IconTheme.of(context).size ?? 24.0) / 24.0;
                        return _railMark(
                          context,
                          uiStyle,
                          fill: uiStyle == AppUiStyle.gekiga
                              ? GekigaColors.panel
                              : colorScheme.surface,
                          padding: EdgeInsets.all(2 * pinScale),
                          child: Icon(
                            Icons.push_pin,
                            size: 12 * pinScale,
                            color: uiStyle == AppUiStyle.gekiga
                                ? gekigaTextColor(context)
                                : colorScheme.onSurface,
                          ),
                        );
                      },
                    ),
                  ),
                // 通話中の標（アバターの右下、2026-11-17）。
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: Consumer(
                    builder: (context, ref, _) {
                      final presence = ref.watch(
                        conversationCallProvider(conversationId),
                      );
                      if (presence == null) return const SizedBox.shrink();
                      // 白い丸に黒いアイコン（他の通話中の標と同じ、2026-11-18）。
                      final callMarkIcon = presence.isVideo
                          ? Icons.videocam
                          : Icons.call;
                      return switch (uiStyle) {
                        // 劇画は白黒、チョーク・紙肌は各デザインの丸。他は白い丸に黒いアイコン。
                        AppUiStyle.gekiga => _railMark(
                          context,
                          uiStyle,
                          fill: GekigaColors.onPanel,
                          padding: const EdgeInsets.all(3),
                          child: Icon(
                            callMarkIcon,
                            size: 12,
                            color: GekigaColors.panel,
                          ),
                        ),
                        AppUiStyle.chalk || AppUiStyle.kinari => _railMark(
                          context,
                          uiStyle,
                          fill: colorScheme.surface,
                          padding: const EdgeInsets.all(3),
                          child: Icon(
                            callMarkIcon,
                            size: 12,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        _ => Container(
                          padding: const EdgeInsets.all(3),
                          decoration: appBoxDecoration(
                            context,
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.black.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Icon(
                            callMarkIcon,
                            size: 12,
                            color: Colors.black,
                          ),
                        ),
                      };
                    },
                  ),
                ),
                if (unreadCount > 0 || attention)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: _railMark(
                        context,
                        uiStyle,
                        // CLAUDE.mdの配色方針に合わせ、`colorScheme.error`ではなく実際に
                        // コントラストが確保出来る固定の濃い赤を使う。劇画は白黒、紙肌は
                        // アクセントのへこんだ札。
                        fill: switch (uiStyle) {
                          AppUiStyle.gekiga => GekigaColors.panel,
                          AppUiStyle.kinari =>
                            kinariOnAccent
                                ? colorScheme.onPrimary
                                : colorScheme.primary,
                          _ => Colors.red.shade700,
                        },
                        kinariDepth: 2.2,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Text(
                            attention
                                ? '!'
                                : (unreadCount > 99 ? '99+' : '$unreadCount'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: switch (uiStyle) {
                                AppUiStyle.gekiga => gekigaTextColor(context),
                                AppUiStyle.kinari =>
                                  kinariOnAccent
                                      ? colorScheme.primary
                                      : colorScheme.onPrimary,
                                _ => Colors.white,
                              },
                              fontSize: 10,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
            final labelText = Text(
              label,
              maxLines: sideLabel ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              textAlign: sideLabel ? TextAlign.start : TextAlign.center,
              style: TextStyle(
                // 小さくて読みにくいため大きくした（2026-11-05）。アイコンの下は
                // 幅が狭いので控えめ、横に出す時は余裕があるので大きめ。
                fontSize: sideLabel ? 14 : 12,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                color: labelColor,
              ),
            );
            if (iconOnly) return Center(child: avatarStack);
            if (sideLabel) {
              return Row(
                children: [
                  avatarStack,
                  const SizedBox(width: 8),
                  Expanded(child: labelText),
                ],
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [avatarStack, const SizedBox(height: 4), labelText],
            );
          },
        ),
      ),
    );
    final faceContent = (tile.child! as Container).child!;
    final Widget facelessTile = InkWell(
      onTap: onTap,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: faceContent,
        ),
      ),
    );
    // 版画は、太枠と硬い影の箱（選択中はアクセントの縁取りではなく塗り）。
    final shown = uiStyle == AppUiStyle.kinari
        // 紙肌: 通常はへこんだ面、選択中はアクセントのへこんだ面（横長の行と同じ）。
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: KinariTileFrame(
              selected: selected,
              child: InkWell(
                customBorder: appInkShape(context, BorderRadius.circular(12)),
                borderRadius: BorderRadius.circular(12),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 4,
                  ),
                  child: faceContent,
                ),
              ),
            ),
          )
        : uiStyle == AppUiStyle.gekiga
        // 劇画: 白黒の箱。選択中は黒白反転。
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: GekigaJointedTileList(
              seeds: [conversationId.hashCode],
              selectedFlags: [selected],
              children: [
                // 箱は、列の幅いっぱいに広げる。広げないと、箱の大きさが中身（名前の長さ）で
                // タイルごとに変わり、文字が枠からはみ出す（2026-12-03、ユーザー指示。他の
                // デザインの箱は、列の幅いっぱい）。
                SizedBox(
                  width: double.infinity,
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      // 箱の太い枠と、アイコンの枠が被らないよう、他のデザインより内側へ寄せる
                      // （2026-12-03、ユーザー指示）。
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 10,
                      ),
                      child: faceContent,
                    ),
                  ),
                ),
              ],
            ),
          )
        : uiStyle == AppUiStyle.glass
        // ガラス: すりガラスの面。選択中はアクセントの半透明（横長の行と同じ）。
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: GlassSurface(
              variant: GlassVariant.card,
              borderRadius: BorderRadius.circular(12),
              accentColorOverride: selected ? colorScheme.primary : null,
              // `GlassSurface`の中は、ゆるい制約で組まれる為、幅いっぱいへ広げないと、選択中の
              // 塗りとタップ領域が、中身（アイコン・名前）の大きさにしか付かず、中身も左へ
              // 寄る（2026-11-27修正、アカウントの切り替えの区画と同じ）。
              child: SizedBox(
                width: double.infinity,
                child: Material(
                  color: selected
                      ? colorScheme.primary.withValues(alpha: 0.45)
                      : Colors.transparent,
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 4,
                      ),
                      child: faceContent,
                    ),
                  ),
                ),
              ),
            ),
          )
        : isBlockTheme(context)
        ? Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 8, 6),
            child: blockMaterialBox(
              context,
              color: selected
                  ? colorScheme.primary
                  : (Theme.of(context).brightness == Brightness.light
                        ? Colors.white
                        : colorScheme.surface),
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 4,
                  ),
                  child: faceContent,
                ),
              ),
            ),
          )
        : tile;
    final body = flicker
        ? DrawSelectionTile(
            selected: this.selected,
            builder: (_, _) => facelessTile,
          )
        : shown;
    if (!gesturesEnabled) return body;
    return _ConversationGestures(
      conversationId: conversationId,
      userId: userId,
      pinned: pinned,
      muted: muted,
      child: body,
    );
  }
}

/// ピン留め・通知オフのアイコン、最終メッセージ時刻、未読件数バッジをまとめた
/// タイルのtrailing（2026-09-02追加、以前は`_ConversationIndicators`という
/// 名前でピン留め/通知オフアイコンのみを担っていたが、責務が増えたため改称）。
class _ConversationTrailing extends ConsumerWidget {
  const _ConversationTrailing({
    required this.pinned,
    required this.muted,
    required this.unreadCount,
    this.selected = false,
    this.onAccent = false,
    this.showAttention = false,
    this.conversationId,
  });

  final bool pinned;
  final bool muted;
  final int unreadCount;

  /// 通話中の標を出す会話（一対のdmId・広場のgroupId、2026-11-17）。nullなら出さない。
  final String? conversationId;

  /// 未読数の代わりに「!」を出す（承認待ちの友達申請、2026-11-17）。
  final bool showAttention;

  /// 劇画で行が選択中（白地）かどうか。文字と同じ色（選択中=黒、他=白）にする。
  final bool selected;

  /// 行がアクセントカラーで塗られているか。件数の配色を入れ替える（[UnreadBadge.onAccent]）。
  final bool onAccent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uiStyle = ref.watch(appUiStyleProvider);
    final isGekiga = uiStyle == AppUiStyle.gekiga;
    final isGlass = uiStyle == AppUiStyle.glass;
    // 劇画は、行の文字と同じ色（選択中は白地に黒、他は黒地に白）。副題の文字と同じ薄さ。
    final gekigaFg = selected ? GekigaColors.panel : gekigaTextColor(context);
    // アクセントで塗られた行（囲みの塗りも含む。ガラスは半透明なので除く）の上では、標・ピン・
    // 通知オフを塗りの反対色（`onPrimary`）にする（2026-12-12、ユーザー指示）。
    final scheme = Theme.of(context).colorScheme;
    final filled = onAccent || RingOnPrimary.isActive(context);
    final plainColor = filled ? scheme.onPrimary : scheme.onSurface;
    final indicatorColor = isGekiga
        ? gekigaFg.withValues(alpha: 0.75)
        : filled
        ? scheme.onPrimary
        : resolveTertiaryTextColor(context, isGlass: isGlass);

    final callMarkId = conversationId;
    final callMark = callMarkId == null
        ? null
        : CallPresenceMark(
            conversationId: callMarkId,
            badge: true,
            size: 14,
            color: isGekiga ? gekigaFg : plainColor,
          );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (callMark != null) ...[callMark, const SizedBox(width: 6)],
        if (muted)
          Icon(
            Icons.notifications_off_outlined,
            size: 18,
            color: indicatorColor,
          ),
        if (pinned) ...[
          if (muted) const SizedBox(width: 4),
          Icon(
            Icons.push_pin,
            size: 18,
            color: isGekiga ? gekigaFg : plainColor,
          ),
        ],
        if (showAttention) ...[
          if (pinned || muted) const SizedBox(width: 6),
          UnreadBadge.attention(
            onAccent: onAccent || RingOnPrimary.isActive(context),
          ),
        ] else if (unreadCount > 0) ...[
          if (pinned || muted) const SizedBox(width: 6),
          UnreadBadge(
            count: unreadCount,
            onAccent: onAccent || RingOnPrimary.isActive(context),
          ),
        ],
      ],
    );
  }
}

/// 語らい一覧の行の名前。右端（名前と同じ上段の行）に、ピン留め・通知オフのアイコンと
/// 未読バッジを並べる（2026-11-06）。これらを`ListTile`の`trailing`に置くと行の右側の
/// 幅を取り、下段の時刻が左にずれる為、時刻の位置に影響しない名前の行の中に置く。
class _ConversationTitle extends StatelessWidget {
  const _ConversationTitle({
    required this.text,
    required this.suffix,
    this.shrink = false,
  });

  final String text;
  final Widget? suffix;

  /// 劇画の可変幅の箱用。名前の行を行いっぱいに広げず、中身の幅で止める。
  final bool shrink;

  @override
  Widget build(BuildContext context) {
    final name = Text(text, maxLines: 1, overflow: TextOverflow.ellipsis);
    final suffix = this.suffix;
    if (suffix == null) return name;
    return Row(
      mainAxisSize: shrink ? MainAxisSize.min : MainAxisSize.max,
      children: [
        if (shrink) Flexible(child: name) else Expanded(child: name),
        const SizedBox(width: 8),
        suffix,
      ],
    );
  }
}

/// 語らい一覧の行の副題。左に最後のメッセージの内容、右端に最後のメッセージの時刻
/// （2026-11-06、時刻を名前の行から外し、名前が時刻の幅で途切れないようにした）。
class ConversationSubtitle extends ConsumerWidget {
  const ConversationSubtitle({
    required this.preview,
    required this.lastMessageAt,
    this.stickerUrl,
    this.groupId,
  });

  /// ぺったんが最後のメッセージの時の、画像のURL。有れば、文字の代わりに絵で出す
  /// （2026-12-02）。
  final String? stickerUrl;

  /// 広場の語らいのid。本文の`:名前:`を、広場の絵文字の画像にする為に使う（一対はnull＝標準の
  /// 絵文字だけ）。
  final String? groupId;

  final String? preview;
  final DateTime? lastMessageAt;

  /// 最後のメッセージの表示。ぺったんは画像、本文の`:名前:`（標準・広場の絵文字）は絵にする。
  /// 絵文字が無い本文は、これまでどおりの文字。
  Widget _buildPreview(BuildContext context, WidgetRef ref) {
    final text = preview ?? '';
    final sticker = stickerUrl;
    if (sticker != null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: StickerImage(
          sticker,
          width: 22,
          height: 22,
          fit: BoxFit.contain,
          cacheWidth: (22 * MediaQuery.devicePixelRatioOf(context)).round(),
          errorBuilder: (_, _, _) =>
              Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      );
    }
    // 絵文字の`:名前:`が有る時だけ、広場の絵文字の一覧を購読する（一覧の全行で購読しない）。
    if (!kEmojiTokenPattern.hasMatch(text)) {
      return Text(text, maxLines: 1, overflow: TextOverflow.ellipsis);
    }
    final id = groupId;
    final paths = id == null
        ? kStandardEmojiPaths
        : ref.watch(groupEmojiPathsProvider(id));
    return Text.rich(
      TextSpan(
        children: textSpansWithCustomEmojis(
          text,
          DefaultTextStyle.of(context).style,
          paths,
        ),
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    final timeFormat = ref.watch(messageTimeFormatProvider);
    final at = lastMessageAt;
    final timeLabel = at == null
        ? null
        : formatConversationListTime(at, DateTime.now(), timeFormat);
    if (timeLabel == null && preview == null) return const SizedBox.shrink();
    // 劇画の箱は中身の幅に合わせて変わる（可変幅）。`Expanded`で行いっぱいに広げると
    // 箱が常に最大幅になるので、劇画だけ中身の幅で止める（時刻は本文のすぐ右）。
    final previewText = _buildPreview(context, ref);
    return Row(
      mainAxisSize: isGekiga ? MainAxisSize.min : MainAxisSize.max,
      children: [
        if (isGekiga)
          Flexible(child: previewText)
        else
          Expanded(child: previewText),
        if (timeLabel != null) ...[
          const SizedBox(width: 8),
          // 色は指定せず、直近のメッセージと同じ[DefaultTextStyle]を受け継ぐ。選択中や
          // スタイルごとの色も、本文と揃う（2026-12-25、ユーザー指示）。
          Text(timeLabel, style: const TextStyle(fontSize: 12)),
        ],
      ],
    );
  }
}

/// 右クリック（デスクトップ、離してからタップで選ぶ従来のメニュー）・
/// 長押し（モバイル、指を離さず滑らせて選ぶドラッグ選択メニュー）で、
/// ピン留め・通知オフのメニューを出す。ドラッグ選択の実装は
/// `chat_screen.dart`の`_MessageBubbleTapAreaState`と同じパターン
/// （2026-09-02、長押しメニューをドラッグ選択方式に統一）。
class _ConversationGestures extends ConsumerStatefulWidget {
  const _ConversationGestures({
    required this.conversationId,
    required this.userId,
    required this.pinned,
    required this.muted,
    required this.child,
  });

  final String conversationId;
  final String userId;
  final bool pinned;
  final bool muted;
  final Widget child;

  @override
  ConsumerState<_ConversationGestures> createState() =>
      _ConversationGesturesState();
}

class _ConversationGesturesState extends ConsumerState<_ConversationGestures> {
  final _highlightIndex = ValueNotifier<int>(-1);
  OverlayEntry? _overlayEntry;
  DragMenuGeometry? _dragMenuGeometry;
  List<({String action, String label})> _dragMenuItems = const [];

  /// 右ボタンを押している間（2026-12-14）。長押しと同じく、押したまま項目へなぞって
  /// 離すと選べる。ほとんど動かさずに離した時は開いたままで、項目をクリックして選ぶ。
  bool _secondaryHeld = false;
  Offset? _pressStart;

  /// 右クリックでメニューを出している間、プロフィールカードも出し続ける（2026-12-13）。
  VoidCallback? _closeCard;

  @override
  void dispose() {
    _removeOverlay();
    _highlightIndex.dispose();
    super.dispose();
  }

  /// メニューだけを取り除く。右ボタンで出し続けているプロフィールカードは残す（2026-12-14。
  /// 開く前に`_removeOverlay`を呼ぶと、先に出したカードを直ちに閉じてしまい、右クリックで
  /// カードが出なかった）。
  void _removeMenu() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    _dragMenuGeometry = null;
  }

  void _removeOverlay() {
    _removeMenu();
    _closeCard?.call();
    _closeCard = null;
  }

  List<({String action, String label})> _buildMenuItems(Strings strings) {
    return [
      (
        action: 'pin',
        label: widget.pinned
            ? strings.conversationUnpin
            : strings.conversationPin,
      ),
      (
        action: 'mute',
        label: widget.muted
            ? strings.conversationUnmute
            : strings.conversationMute,
      ),
    ];
  }

  Future<void> _handleAction(String? action) async {
    if (action == 'pin') {
      await ref
          .read(conversationPrefsRepositoryProvider)
          .setPinned(
            userId: widget.userId,
            conversationId: widget.conversationId,
            pinned: !widget.pinned,
          );
    } else if (action == 'mute') {
      await ref
          .read(conversationPrefsRepositoryProvider)
          .setNotificationsMuted(
            userId: widget.userId,
            conversationId: widget.conversationId,
            muted: !widget.muted,
          );
    }
  }

  /// 長押し・右クリックのメニューを開く。[position]は押した位置。
  void _openDragMenu(Offset position) {
    _removeMenu();
    // 長押しと右クリックは区別しない（2026-12-14）。メニューを出している間、プロフィール
    // カードも出し続ける。メニューを閉じる時に、一緒に閉じる。
    _closeCard?.call();
    _closeCard = HoverProfileCard.maybeOf(context)?.showUntilClosed();
    _pressStart = position;
    final items = _buildMenuItems(ref.read(appStringsProvider));
    final colorScheme = Theme.of(context).colorScheme;
    final overlayBox =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final screenSize = overlayBox.size;
    final textStyle = Theme.of(context).textTheme.bodyLarge!;
    final textScaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);

    const hPad = 16.0;
    var maxLabelWidth = 0.0;
    for (final item in items) {
      final painter = TextPainter(
        text: TextSpan(text: item.label, style: textStyle),
        textDirection: direction,
        textScaler: textScaler,
      )..layout();
      if (painter.width > maxLabelWidth) maxLabelWidth = painter.width;
    }
    final menuWidth = (maxLabelWidth + hPad * 2 + 28).clamp(168.0, 300.0);
    final menuHeight = kDragMenuItemHeight * items.length;

    const screenPad = 8.0;
    final left = position.dx.clamp(
      screenPad,
      screenSize.width - menuWidth - screenPad,
    );
    // プルダウン: 長押しした語らいの行の真下に開く（下に収まらなければ行の真上）。
    final rowBox = context.findRenderObject()! as RenderBox;
    final rowTop = rowBox.localToGlobal(Offset.zero, ancestor: overlayBox).dy;
    final rowBottom = rowTop + rowBox.size.height;
    final below = rowBottom + 4;
    final top =
        (below + menuHeight + screenPad <= screenSize.height
                ? below
                : rowTop - menuHeight - 4)
            .clamp(screenPad, screenSize.height - menuHeight - screenPad);
    final ui = ref.read(appUiStyleProvider);
    final isGekiga = ui == AppUiStyle.gekiga;
    final fg = isGekiga ? gekigaTextColor(context) : colorScheme.onSurface;
    final radius = BorderRadius.circular(12);
    final menuTheme = Theme.of(context);

    final geometry = DragMenuGeometry(
      left: left,
      top: top,
      width: menuWidth,
      itemCount: items.length,
    );
    _dragMenuItems = items;
    _dragMenuGeometry = geometry;
    _highlightIndex.value = -1;

    _overlayEntry = OverlayEntry(
      builder: (_) => Stack(
        children: [
          // 開いたままの間は、外側を押すと閉じる（右クリックでほとんど動かさずに離した時）。
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _removeOverlay,
              onSecondaryTap: _removeOverlay,
              child: const ColoredBox(color: Colors.transparent),
            ),
          ),
          Positioned(
            left: geometry.left,
            top: geometry.top,
            width: geometry.width,
            height: geometry.height,
            child: Builder(
              builder: (menuContext) {
                final list = ValueListenableBuilder<int>(
                  valueListenable: _highlightIndex,
                  builder: (_, highlighted, _) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < items.length; i++)
                        // 押したまま項目へなぞる間も、指の形にする（2026-12-14）。
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              _removeOverlay();
                              _handleAction(items[i].action);
                            },
                            child: Container(
                              height: kDragMenuItemHeight,
                              alignment: AlignmentDirectional.centerStart,
                              padding: const EdgeInsets.symmetric(
                                horizontal: hPad,
                              ),
                              color: i == highlighted
                                  ? fg.withValues(alpha: 0.12)
                                  : Colors.transparent,
                              child: Row(
                                children: [
                                  Icon(
                                    switch (items[i].action) {
                                      'pin' =>
                                        widget.pinned
                                            ? Icons.push_pin
                                            : Icons.push_pin_outlined,
                                      _ =>
                                        widget.muted
                                            ? Icons
                                                  .notifications_active_outlined
                                            : Icons.notifications_off_outlined,
                                    },
                                    size: 18,
                                    color: fg,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      items[i].label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textStyle.copyWith(color: fg),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
                switch (ui) {
                  case AppUiStyle.gekiga:
                    // 黒地・白の太枠の直角の箱（中身の判定領域を変えないよう、枠は内側に重ねる）。
                    return Container(
                      color: Colors.black,
                      foregroundDecoration: BoxDecoration(
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: list,
                    );
                  case AppUiStyle.glass:
                    return GlassSurface(
                      variant: GlassVariant.floating,
                      borderRadius: radius,
                      child: appClipRRect(
                        context,
                        borderRadius: radius,
                        child: list,
                      ),
                    );
                  case AppUiStyle.chalk:
                  case AppUiStyle.block:
                    return blockMaterialBox(
                      menuContext,
                      color: menuTheme.colorScheme.surface,
                      child: list,
                    );
                  case AppUiStyle.kinari:
                    return Material(
                      color: menuTheme.colorScheme.surface,
                      clipBehavior: Clip.antiAlias,
                      shape: KinariInsetBorder(borderRadius: radius),
                      child: list,
                    );
                  case AppUiStyle.slant:
                    return Material(
                      color: menuTheme.colorScheme.surface,
                      clipBehavior: Clip.antiAlias,
                      shape: const SlantBorder(),
                      child: list,
                    );
                  case AppUiStyle.flat:
                    return Material(
                      color: menuTheme.colorScheme.surface,
                      clipBehavior: Clip.antiAlias,
                      shape: appRoundShape(
                        context,
                        radius,
                        side: BorderSide(
                          color: menuTheme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: list,
                    );
                }
              },
            ),
          ),
        ],
      ),
    );
    Overlay.of(context).insert(_overlayEntry!);
  }

  void _onLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    final geometry = _dragMenuGeometry;
    if (geometry == null) return;
    _highlightIndex.value = geometry.hitTest(details.globalPosition);
  }

  void _onLongPressEnd(LongPressEndDetails details) {
    final geometry = _dragMenuGeometry;
    final items = _dragMenuItems;
    _removeOverlay();
    if (geometry == null) return;
    final index = geometry.hitTest(details.globalPosition);
    if (index < 0) return;
    _handleAction(items[index].action);
  }

  void _onPointerDown(PointerDownEvent event) {
    if (event.buttons != kSecondaryButton) return;
    _secondaryHeld = true;
    _openDragMenu(event.position);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_secondaryHeld) return;
    final geometry = _dragMenuGeometry;
    if (geometry == null) return;
    _highlightIndex.value = geometry.hitTest(event.position);
  }

  void _onPointerUp(PointerUpEvent event) {
    if (!_secondaryHeld) return;
    _secondaryHeld = false;
    final geometry = _dragMenuGeometry;
    final items = _dragMenuItems;
    if (geometry == null) return;
    final start = _pressStart;
    // ほとんど動かさずに離した時は、開いたままにして、項目のクリックを待つ。
    if (start != null && (event.position - start).distance < 12) {
      _highlightIndex.value = -1;
      return;
    }
    final index = geometry.hitTest(event.position);
    _highlightIndex.value = -1;
    // 項目の外で離した時も、開いたままにする。
    if (index < 0) return;
    _removeOverlay();
    _handleAction(items[index].action);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: (_) => _secondaryHeld = false,
      child: GestureDetector(
        onLongPressStart: (details) => _openDragMenu(details.globalPosition),
        onLongPressMoveUpdate: _onLongPressMoveUpdate,
        onLongPressEnd: _onLongPressEnd,
        onLongPressCancel: _removeOverlay,
        child: widget.child,
      ),
    );
  }
}

/// 「＋」ポップアップの左右どちらか半分を占める、大きめのタップ可能領域
/// （2026-07-29、縦積みのListTileから中央区切り線の2分割カードへ変更）。
/// 分割ビューで会話が未選択の時に右側に表示するプレースホルダー。
/// 以前はアイコンを中央表示していたが、ユーザー指示により何も表示しない
/// 方針に変更した（2026-08-12）。
class _EmptyDetailPlaceholder extends StatelessWidget {
  const _EmptyDetailPlaceholder();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// 寄合の一覧が届くまでの表示（2026-11-17）。普段は何も描かないが、[kRoomsStuckAfter]を超えても
/// 届かない時は「読み込めませんでした」と再読み込みのボタンを出す（Androidで、承認直後の
/// 一対が真っ黒のまま開けなかった件。原因が分からない空白のままにしない）。
const kRoomsStuckAfter = Duration(seconds: 8);

class _RoomsStuckPlaceholder extends ConsumerStatefulWidget {
  const _RoomsStuckPlaceholder({required this.onRetry});

  final VoidCallback onRetry;

  @override
  ConsumerState<_RoomsStuckPlaceholder> createState() =>
      _RoomsStuckPlaceholderState();
}

class _RoomsStuckPlaceholderState
    extends ConsumerState<_RoomsStuckPlaceholder> {
  Timer? _timer;
  bool _stuck = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(kRoomsStuckAfter, () {
      if (mounted) setState(() => _stuck = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_stuck) return const SizedBox.shrink();
    final strings = ref.watch(appStringsProvider);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(strings.roomsLoadFailed),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () {
              setState(() => _stuck = false);
              _timer?.cancel();
              _timer = Timer(kRoomsStuckAfter, () {
                if (mounted) setState(() => _stuck = true);
              });
              widget.onRetry();
            },
            child: Text(strings.roomsLoadRetry),
          ),
        ],
      ),
    );
  }
}

/// 縦表示のアイコン＋寄合一覧レイアウトで、寄合一覧上の左スワイプに
/// [preview]（選択中の寄合のメッセージ画面）を指の動きに追従させながら
/// 表示する（2026-09-14追加）。以前はフリックを検知した瞬間に
/// `openRoomFullscreen`をpushするだけで、ドラッグ中は画面上で何も
/// 動かず離した後に短い自動アニメーションが1回再生されるだけだった
/// （＝右スワイプで戻る`InteractiveSwipeBackTransition`のような、
/// 指に追従する連続的な演出になっていなかった）ため、ユーザー報告を受け
/// 対称な演出に作り直した。
///
/// [InteractiveSwipeBackController]をそのまま流用する（「戻る」専用の
/// 作りではなく、0→[InteractiveSwipeBackController.maxDrag]の抽象的な
/// 進捗を管理するだけの汎用実装の為）。「戻る」は既にpush済みの画面を
/// ドラッグで動かすだけで済むが、こちらは遷移前にはまだ画面が存在しない
/// ため、ドラッグ中だけ[preview]をこのウィジェット内のローカルな
/// `Stack`のオーバーレイとして重ねる方式にする（go_routerへは実際に
/// pushしない）。キャンセルされた場合はオーバーレイを取り除くだけで
/// ナビゲーションスタックに一切影響しない。コミットされた場合のみ、
/// オーバーレイが「開き切った」直後に[onOpen]を呼び、呼び出し側が
/// 実際のpushを行う（この時点で既に同じ絵が見えている為、pushの入場
/// アニメーションは呼び出し側で無効化しておく必要がある。
/// `talks_tab.dart`の`openRoomFullscreen`・`DmChatArgs.instant`参照）。
class _SwipeToOpenRoomPreview extends ConsumerStatefulWidget {
  const _SwipeToOpenRoomPreview({
    required this.roomList,
    required this.preview,
    required this.onOpen,
  });

  final Widget roomList;
  final Widget preview;
  final VoidCallback onOpen;

  @override
  ConsumerState<_SwipeToOpenRoomPreview> createState() =>
      _SwipeToOpenRoomPreviewState();
}

class _SwipeToOpenRoomPreviewState
    extends ConsumerState<_SwipeToOpenRoomPreview>
    with SingleTickerProviderStateMixin {
  late final InteractiveSwipeBackController _controller =
      InteractiveSwipeBackController(
        vsync: this,
        onCommit: _handleCommitted,
        onWillCommit: _handleWillCommit,
        // 同上。ルートをpopするジェスチャーではない（2026-10-07）。
        notifyNavigator: false,
      );

  double _cumulativeDx = 0;

  /// 設定「寄合一覧の横スワイプ」がタブの切り替えか（2026-11-08）。この間は左右どちらの
  /// スワイプも隣のタブへの切り替えにし、メッセージ画面はスワイプでは開かない。
  ///
  /// コンピューターでは、設定に関わらず常にタブの切り替えにする。スワイプで意図せずメッセージ画面が
  /// 全画面で開くのを避ける（2026-11-27、ユーザー指示）。
  bool get _switchTabMode =>
      classifyDevice(context) == DeviceClass.computer ||
      ref.read(roomListSwipeActionProvider) == RoomListSwipeAction.switchTab;

  /// このドラッグを、メニューチップの隣のタブへの切り替えとして使っている（2026-11-03）。
  /// 左へ引けば寄合を開き、先に右へ引いた時は離すまでタブの切り替えになる。
  bool _tabDragging = false;

  /// 指がタッチダウンした瞬間（実際に水平ドラッグと判定される前）に
  /// [widget.preview]を画面外へ先行マウントしておくためのフラグ
  /// （2026-09-15追加）。以前は`_controller.progress`が0の間は
  /// [widget.preview]自体をツリーに含めない実装だった為、左スワイプが
  /// 実際に始まった最初のフレームで初めて`DmChatPane`/`GroupChatPane`
  /// （内部の`ChatScreen`はFirestore購読開始・7000行超の初回buildを伴う）
  /// がマウントされ、そのコストがジェスチャー開始と同フレームで発生して
  /// 描画が指の動きに対して数フレーム遅れる問題があった。タッチダウン
  /// （水平ドラッグかどうかの判定より前）の時点で先行マウントしておくことで、
  /// 実際にドラッグが動き出す前にマウントコストを消化させる。
  ///
  /// setStateではなく`ValueNotifier`にし、フラグ変化時の再buildを
  /// `build`内の対応する`ValueListenableBuilder`だけに閉じる。
  final ValueNotifier<bool> _warm = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    // 実際にジェスチャーがコントローラへ同期された後
    // （`isGestureActive`がtrueになった後）のキャンセル・コミット
    // いずれも、最終的に`progress`が0へ着地した時点でのみ`_warm`を
    // 倒す（`_maybeCoolDown`のdocコメント参照）。
    _controller.progress.addListener(_maybeCoolDown);
    _warm.addListener(_syncOverlay);
  }

  /// [widget.preview]を載せる、画面全体のオーバーレイ（2026-11-01）。以前はこの
  /// ウィジェット内の`Stack`に重ねていた為、アイコン列の分だけ幅が狭く、下端も
  /// ナビチップの上までしか届かなかった（開き切って全画面のチャットに切り替わる
  /// 瞬間に幅・高さが変わりカクついた）。ルートのオーバーレイに画面全体で重ね、
  /// ナビチップやアイコン列の上を覆ってスライドさせる。操作は受けず（`IgnorePointer`）、
  /// ドラッグは下の寄合一覧が持ち続ける。
  OverlayEntry? _overlayEntry;
  final PageStorageBucket _pageStorageBucket = PageStorageBucket();

  void _syncOverlay() {
    if (kDebugMode) {
      debugPrint(
        '[DIAG-SWIPE] overlay sync warm=${_warm.value} '
        'hasEntry=${_overlayEntry != null} progress=${_controller.progress.value}',
      );
    }
    if (_warm.value && _overlayEntry == null) {
      final entry = OverlayEntry(
        builder: (context) => Positioned.fill(
          child: IgnorePointer(
            child: ValueListenableBuilder<double>(
              valueListenable: _controller.progress,
              // warmだが進捗0（タッチダウン直後、まだ水平ドラッグと判定される前）の間は、
              // maxDrag分右にオフセットして画面外に置き、初回マウントのコストを先に消化する。
              // 画面遷移の種類（スライド＋滲み・スライド・吸い込み）に従って現れる
              // （2026-11-04、以前は常に右からの平行移動だけだった）。
              builder: (context, value, child) => buildAwayTransition(
                away: _controller.maxDrag <= 0
                    ? 1.0
                    : 1 - value / _controller.maxDrag,
                maxDrag: _controller.maxDrag,
                child: RepaintBoundary(child: child!),
              ),
              // ルートのオーバーレイにはルート（`ModalRoute`）由来の`PageStorage`が
              // 無く、プレビューのチャットの`ScrollablePositionedList`が
              // 「PageStorage.of() ... no PageStorage」で落ちる為、自前で与える。
              child: PageStorage(
                bucket: _pageStorageBucket,
                child: widget.preview,
              ),
            ),
          ),
        ),
      );
      _overlayEntry = entry;
      Overlay.of(context, rootOverlay: true).insert(entry);
    } else if (!_warm.value && _overlayEntry != null) {
      _removeOverlay();
    }
  }

  void _removeOverlay() {
    final entry = _overlayEntry;
    _overlayEntry = null;
    entry?.remove();
    entry?.dispose();
  }

  @override
  void didUpdateWidget(covariant _SwipeToOpenRoomPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    final entry = _overlayEntry;
    if (entry == null) return;
    // 親のビルド中（StreamBuilder等の再構築中）に呼ばれる為、そのまま
    // markNeedsBuildするとオーバーレイが「ビルド中に再構築要求」の例外になる
    // （2026-11-04）。フレームの後で反映する。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && identical(_overlayEntry, entry)) entry.markNeedsBuild();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _maybeCoolDown() {
    // アニメーションで0へ復帰し切った瞬間だけ倒す。`isGestureActive`が
    // まだtrueの間（＝ドラッグ中に一時的にprogressが0を通過した場合）は
    // 倒さない。これを怠ると、指を離さないまま一度0まで戻して再度左に
    // スワイプし直した時に、途中でpreviewが一瞬アンマウント→
    // 再マウントされてしまう（今回直したいバグの再発）。
    if (_warm.value &&
        !_controller.isGestureActive &&
        _controller.progress.value <= 0) {
      _warm.value = false;
    }
  }

  /// 診断ログ（debugのみ、2026-11-12。寄合一覧の横スワイプが反応しない原因の切り分け用）。
  void _diag(String message) {
    if (kDebugMode) debugPrint('[DIAG-SWIPE] $message');
  }

  /// 横のフリック（速度[velocity]、左が負）を、ゆっくり引いた時と同じ操作として行う。
  void _applyFlick(double velocity) {
    if (!_switchTabMode && velocity < 0) {
      // 左のフリック: プレビューを一瞬だけ出して、開き切らせる。
      _warm.value = true;
      _controller
        ..syncFromExternalDrag(context, 1)
        ..endExternalDrag(context, -velocity);
      return;
    }
    // 右のフリック（先に右へ引いた時はタブの切り替え）、またはタブ切り替えの設定。
    _warm.value = false;
    final drag = ref.read(homeTabDragControllerProvider);
    drag.onDelta?.call(velocity < 0 ? -1 : 1);
    drag.onEnd?.call(velocity);
  }

  // ---- 生のポインタからのフリック検出（2026-11-12） ----
  // 速いスワイプは、ドラッグとして認識される前に取り消されたり（縦スクロールとの判定、
  // 移動が認識の最小距離に届かない）、速度が測れないまま終わったりする（Androidの実機。
  // ブラウザでは起きない）。`GestureDetector`の判定に頼らず、押した位置と離した位置・
  // かかった時間から、明らかな横のフリックを拾う。`Listener`は判定に参加しないので、
  // 他のジェスチャーの邪魔をしない。ドラッグ側で処理された時は何もしない。
  Offset? _downPosition;
  Duration? _downTime;
  int? _downPointer;

  /// このタッチを、ドラッグ側（`GestureDetector`）が処理したか。
  bool _handled = false;

  void _onPointerDown(PointerDownEvent event) {
    if (_downPointer != null) return; // 複数の指は対象外
    _downPointer = event.pointer;
    _downPosition = event.position;
    _downTime = event.timeStamp;
    _handled = false;
  }

  void _onPointerUp(PointerUpEvent event) {
    if (event.pointer != _downPointer) return;
    final start = _downPosition;
    final startTime = _downTime;
    _downPointer = null;
    _downPosition = null;
    _downTime = null;
    if (start == null || startTime == null) return;
    final delta = event.position - start;
    final seconds = (event.timeStamp - startTime).inMicroseconds / 1e6;
    // 明らかな横のフリックだけ: 一定の距離以上、縦より横が大きく、素早い。
    if (delta.dx.abs() < 48 ||
        delta.dx.abs() < delta.dy.abs() * 1.5 ||
        seconds <= 0 ||
        seconds > 0.5) {
      return;
    }
    final velocity = delta.dx / seconds;
    if (velocity.abs() < 400) return;
    // ドラッグ側の`onHorizontalDragEnd`は、この後（同じイベントの処理の中）に呼ばれる。
    // 処理済みかは、それが済んでから見る。
    Future.microtask(() {
      if (!mounted || _handled || _controller.isGestureActive) return;
      _diag('pointer flick dx=${delta.dx.round()} v=${velocity.round()}');
      _applyFlick(velocity);
    });
  }

  /// 確定が決まり、開き切るアニメーションを始める時。本物のメッセージ画面を、透明にして
  /// 先に積む（2026-11-12）。プレビューが開き切るまでの間に、本物の画面が作られて
  /// メッセージを読み込む。開き切った瞬間（[_handleCommitted]）に透明を解除して入れ替える
  /// ので、入れ替えの瞬間に空白の画面が見えて点滅することが無い。寄合のブロックをタップして
  /// 開く時はプレビューが無く、この二重の作成が起きない。
  void _handleWillCommit() {
    _diag('will commit -> hold + onOpen');
    chatOpenHold.value = true;
    widget.onOpen();
    // 万一、開き切る処理が来なかった時に、透明のまま固まらないようにする。
    _holdTimer?.cancel();
    _holdTimer = Timer(const Duration(seconds: 3), _releaseHold);
  }

  Timer? _holdTimer;

  void _releaseHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
    if (chatOpenHold.value) chatOpenHold.value = false;
  }

  void _handleCommitted() {
    _diag(
      'committed -> release hold warm=${_warm.value} '
      'progress=${_controller.progress.value}',
    );
    // 本物の画面は、もう積まれて読み込み済み。透明を解除し、同じフレームでプレビューを
    // 消す（`progress`を0へ戻す→`_maybeCoolDown`が消す）。
    _releaseHold();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _diag(
        'post-commit reset mounted=$mounted overlay=${_overlayEntry != null}',
      );
      if (mounted) _controller.progress.value = 0;
    });
  }

  @override
  void dispose() {
    _releaseHold();
    _controller.progress.removeListener(_maybeCoolDown);
    _warm.removeListener(_syncOverlay);
    _removeOverlay();
    _controller.dispose();
    _warm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _controller.maxDrag = MediaQuery.sizeOf(context).width;
    final detector = GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragDown: (_) {
        _diag('down switchTabMode=$_switchTabMode');
        // 横スワイプをタブの切り替えに割り当てている間は、メッセージ画面を開く準備
        // （プレビューの先行マウント）はしない（2026-11-08）。
        if (!_switchTabMode) _warm.value = true;
      },
      onHorizontalDragCancel: () {
        _diag('cancel tabDragging=$_tabDragging');
        if (_tabDragging) {
          _tabDragging = false;
          ref.read(homeTabDragControllerProvider).onEnd?.call(0);
        }
        // ドラッグ中にキャンセルされた（ブラウザ/OSがタッチを奪った等）場合は
        // コミットせず元へ戻す（2026-10-07、以前は`isGestureActive`が残った）。
        _controller.cancelExternalDrag();
        _cumulativeDx = 0;
        // `onHorizontalDragStart`が一度も呼ばれずに裁定負け＝単純タップ
        // （寄合一覧内の項目タップで別の寄合を選ぶ操作等）、又は
        // `RoomListPane`内の並べ替えドラッグ等が裁定に勝った場合。
        _warm.value = false;
      },
      onHorizontalDragStart: (_) {
        _diag('start progress=${_controller.progress.value}');
        _cumulativeDx = _controller.progress.value;
      },
      onHorizontalDragUpdate: (details) {
        _handled = true;
        // 開く向き（左）へ動く前に右へ引いたら、隣のタブへの切り替えにする。
        if (_switchTabMode ||
            _tabDragging ||
            (!_controller.isGestureActive &&
                _cumulativeDx <= 0 &&
                details.delta.dx > 0)) {
          _tabDragging = true;
          ref
              .read(homeTabDragControllerProvider)
              .onDelta
              ?.call(details.delta.dx);
          return;
        }
        // 左方向への移動量を進捗として扱う（`InteractiveSwipeBackController`
        // は「右方向＝正の進捗」前提の為、符号を反転して累積する）。
        _cumulativeDx -= details.delta.dx;
        if (_cumulativeDx > 0 || _controller.isGestureActive) {
          _controller.syncFromExternalDrag(
            context,
            _cumulativeDx.clamp(0.0, _controller.maxDrag),
          );
        }
      },
      onHorizontalDragEnd: (details) {
        _diag(
          'end tabDragging=$_tabDragging active=${_controller.isGestureActive} '
          'cumulativeDx=$_cumulativeDx velocity=${details.primaryVelocity}',
        );
        if (_tabDragging) {
          _tabDragging = false;
          _warm.value = false;
          ref
              .read(homeTabDragControllerProvider)
              .onEnd
              ?.call(details.primaryVelocity ?? 0);
          return;
        }
        if (!_controller.isGestureActive) {
          // `onHorizontalDragStart`は発火したが、`onHorizontalDragUpdate`が一度も来ずに
          // 指が離れたケース（`progress`が0のまま）。速いスワイプ（フリック）では、
          // ドラッグと判定された直後に指が離れ、移動量が積まれない。その時も、離す
          // 瞬間の速度が十分なら、ゆっくり引いた時と同じ操作として扱う（2026-11-12、
          // 以前は速度を見ずに終わり、ゆっくり引かないと反応しなかった）。
          final flick = details.primaryVelocity ?? 0;
          if (flick.abs() >= kSwipeGestureVelocityThreshold) {
            _handled = true;
            _applyFlick(flick);
            return;
          }
          // 終始右方向にしか動かさなかった等で`syncFromExternalDrag`が一度も呼ばれず
          // `progress`が0のまま推移したケース。`_maybeCoolDown`は
          // `progress`の変化をトリガーに動くため、ここで明示的に倒す
          // 必要がある。
          _warm.value = false;
          return;
        }
        // 速度の符号も同じ理由で反転する（左方向のフリック＝正の速度＝
        // コミット方向）。
        final velocity = details.primaryVelocity;
        _controller.endExternalDrag(
          context,
          velocity == null ? null : -velocity,
        );
      },
      child: widget.roomList,
    );
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      onPointerUp: _onPointerUp,
      onPointerCancel: (event) {
        if (event.pointer == _downPointer) {
          _downPointer = null;
          _downPosition = null;
          _downTime = null;
        }
      },
      child: detector,
    );
  }
}

/// [progress]（0=[width]分の全幅表示、1=幅0まで畳む）に応じて、固定幅
/// [width]を持つ[child]を左詰めで畳んでいく共通ウィジェット
/// （[_TalksTabState._buildIconSplitPane]のアイコン列・寄合一覧の両方の
/// 畳み込みアニメーションで使う、2026-09-12追加）。単純に`SizedBox`の幅
/// だけを狭めると内容（テキスト・アイコン）が潰れてレイアウトエラーになる
/// ため、`Align.widthFactor`で「[width]px分描画された[child]のうち、
/// 左からどれだけを表示領域として確保するか」を制御し、`ClipRect`で
/// はみ出た分を切り取る（`child`は常に[width]px固定でレイアウトされる
/// ため、進行度が変わっても内部のレイアウトは崩れない）。
class _CollapsibleWidthPanel extends StatelessWidget {
  const _CollapsibleWidthPanel({
    required this.progress,
    required this.width,
    required this.child,
    this.mirrored = false,
    this.overflow = 0,
  });

  final ValueListenable<double> progress;
  final double width;
  final Widget child;

  /// 左右反転（右端に置く）の時は、右へ畳む（2026-11-01）。
  final bool mirrored;

  /// 区切り線の側へ、[width]の外にはみ出して描く幅（2026-12-22）。アイコン列の右端を、縦の
  /// 区切り線の位置まで広げる為に使う。中身は`width + overflow`で並べるが、占める幅は
  /// 従来どおり`width * (1 - 進行度)`で、はみ出す分も畳むにつれて0へ縮む。
  final double overflow;

  @override
  Widget build(BuildContext context) {
    final total = width + overflow;
    return ValueListenableBuilder<double>(
      valueListenable: progress,
      child: child,
      builder: (context, value, child) {
        final open = (1 - value).clamp(0.0, 1.0);
        return ClipRect(
          clipper: overflow == 0
              ? null
              : _SideExtendClipper(extra: overflow * open, left: mirrored),
          child: Align(
            alignment: mirrored ? Alignment.centerRight : Alignment.centerLeft,
            widthFactor: total == 0 ? 0 : open * width / total,
            child: SizedBox(width: total, child: child),
          ),
        );
      },
    );
  }
}

/// 切り抜きの矩形を、片側へ[extra]だけ広げる（[_CollapsibleWidthPanel.overflow]用）。
class _SideExtendClipper extends CustomClipper<Rect> {
  const _SideExtendClipper({required this.extra, required this.left});

  final double extra;
  final bool left;

  @override
  Rect getClip(Size size) => left
      ? Rect.fromLTRB(-extra, 0, size.width, size.height)
      : Rect.fromLTRB(0, 0, size.width + extra, size.height);

  @override
  bool shouldReclip(_SideExtendClipper old) =>
      old.extra != extra || old.left != left;
}

/// [_CollapsibleWidthPanel]の右隣に置く区切り線。完全に畳み切った
/// （[progress]が1の）時だけ、余分な1px線が残らないよう自身も消える
/// （2026-09-12追加）。
class _CollapsibleDivider extends StatelessWidget {
  const _CollapsibleDivider({required this.progress, this.dragHandle});

  final ValueListenable<double> progress;

  /// 区切り線の代わりに出す、ドラッグ出来る区切り線（2026-11-05）。
  final Widget? dragHandle;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: progress,
      builder: (context, value, _) => value >= 1
          ? const SizedBox.shrink()
          : (dragHandle ?? const VerticalDivider(width: 1)),
    );
  }
}

/// [_DmDetailWithRoomsState]/[_GroupDetailWithRoomsState]で、寄合一覧の右隣に
/// 埋め込んだ[chatPane]（`DmChatPane`/`GroupChatPane`）の上に、「クリックで
/// 全画面化」のオーバーレイを重ねる（2026-09-12追加、以前は寄合一覧側の左
/// ドラッグで全画面化していたが、クリック操作に差し替えた）。
///
/// [collapseProgress]がnull（左右分割表示など畳み込み概念自体が無い場合）
/// なら[chatPane]をそのまま返す。非nullの場合、進行度が1未満（＝まだ
/// プレビュー中、寄合一覧やアイコン列も見えている状態）の間も、タップで
/// [onExpandTap]を呼ぶ透明な`GestureDetector`（`HitTestBehavior.translucent`）
/// を重ねるだけで、配下の[chatPane]自体は塞が無い（2026-09-12、当初は
/// `AbsorbPointer`で操作ごと無効化していたが、プレビュー中もメッセージ
/// 一覧のスクロールだけは行えるようにしてほしいとの要望を受けて変更した。
/// `translucent`なのでポインタイベントは[chatPane]側にも届き、縦ドラッグは
/// そちらのスクロール処理がそのまま受け取る。単純なタップは`onTap`にも
/// 渡る為、クリックでの全画面化は従来通り機能する）。進行度が1に達したら
/// （＝全画面化済み）オーバーレイ自体を外し、[chatPane]を素通しで通常通り
/// 操作出来るようにする。[chatPane]は`ValueListenableBuilder.child`として
/// 毎フレーム同一インスタンスを渡すため、オーバーレイの有無が切り替わっても
/// チャット本体（Firestore購読を抱えた`State`）は再構築されない。
@visibleForTesting
Widget buildExpandableChatPane({
  required ValueListenable<double>? collapseProgress,
  required VoidCallback? onExpandTap,
  required Widget chatPane,
  bool mirrored = false,
}) {
  chatPane = _FrozenWidthPane(mirrored: mirrored, child: chatPane);
  if (collapseProgress == null) return chatPane;
  return ValueListenableBuilder<double>(
    valueListenable: collapseProgress,
    child: chatPane,
    builder: (context, progress, child) {
      // 畳み切った時もラッパーを外さず、`onTap`をnullにするだけにする
      // （2026-10-13修正）。以前は`progress >= 1`で`child`をそのまま返し、
      // 1未満で`GestureDetector`に包んでいた為、全画面から右スワイプで戻し始め
      // た瞬間（progressが1を下回る）にチャット本体のElementが作り直され、ドラッグ
      // 中のメッセージ行（`_MessageInteractions`）ごと破棄されて、ドラッグが
      // 打ち切られ（中継も`cancelExternalDrag`で元へ戻る）3ブロックへ戻れなかった。
      // `onTap`がnullの`GestureDetector`は認識器を持たず素通しになる。
      return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: progress >= 1 ? null : onExpandTap,
        child: child,
      );
    },
  );
}

/// [roomOrder]（`Group.roomOrder`/`DirectMessage.roomOrder`、寄合idの並び）
/// に従って[rooms]を並べ替える（2026-09-08追加、寄合一覧サイドバーの
/// 並べ替え機能用）。[roomOrder]に含まれない寄合（新規作成直後・機能追加前
/// の既存データ）は、元の順序（`watchRooms`が返す作成日時順）のまま末尾に
/// 追加する。[roomOrder]内の既に削除済みの寄合idは単に無視される。
List<T> _orderedRooms<T>(
  List<T> rooms,
  List<String> roomOrder,
  String Function(T room) roomId,
) {
  final byId = {for (final r in rooms) roomId(r): r};
  final ordered = [
    for (final id in roomOrder)
      if (byId.containsKey(id)) byId[id]!,
  ];
  final orderedIds = ordered.map(roomId).toSet();
  ordered.addAll(rooms.where((r) => !orderedIds.contains(roomId(r))));
  return ordered;
}

/// 選択中の一対を、寄合一覧サイドバー＋選択中の寄合のChatScreenの2ペイン
/// 構成で表示する。以前は`_TalksTabState`が全会話共通の1つの
/// `_selectedDmRoomId`フィールドで寄合選択を管理していたが、
/// `_TalksTabState._buildDetailPane`が複数会話を同時に`IndexedStack`で
/// 保持するようになった（2026-08-20、語らい切り替えラグの解消）ため、
/// 会話毎に独立して寄合選択を保持出来るよう、この単位を専用の
/// `StatefulWidget`として切り出した。`_TalksTabState`から`dm.dmId`単位の
/// `ValueKey`で構築される為、そのidの会話が選択され続けている限り
/// このStateごとDmChatPane（＝Firestore購読）も保持され続ける。
class _DmDetailWithRooms extends ConsumerStatefulWidget {
  const _DmDetailWithRooms({
    required this.currentUser,
    required this.dm,
    this.roomListOnly = false,
    this.roomEntry,
    this.collapseProgress,
    this.mirrored = false,
    this.onExpandTap,
    super.key,
  });

  final AppUser currentUser;
  final DirectMessage dm;

  /// 寄合一覧が無い語らいから、有る語らいへ移った時だけ渡す。寄合一覧が左からスライドして現れる
  /// （1が出し切った状態、2026-11-26、コンピューターの左右分割）。
  final Animation<double>? roomEntry;

  /// trueの場合、チャット本体は埋め込先ず寄合一覧のみをペイン全幅で表示し、
  /// 寄合をタップするとフルスクリーンチャットへ遷移する（縦表示のアイコン＋
  /// 寄合一覧レイアウト用、2026-09-11追加。広い画面の左右分割表示では
  /// falseのまま、寄合一覧の右隣にチャット本体を埋め込む従来通りの構成）。
  final bool roomListOnly;

  /// [roomListOnly]がfalseの状態（＝寄合一覧の右隣にチャット本体を同時表示中）
  /// で非nullの場合、寄合一覧を左右にドラッグした進行度に合わせて寄合一覧を
  /// 畳み込み、チャット本体を全幅表示に近づける
  /// （`_TalksTabState._iconSplitCollapse`、タブレット・コンピューター縦表示の
  /// アイコン＋寄合一覧レイアウト用、2026-09-12追加）。広い左右分割表示
  /// （`_isSplit`）側からは渡さず、既定のnullのままにする（あちらは寄合一覧が
  /// 常設サイドバーの為、畳んで全画面化するという概念自体が無い）。
  final ValueListenable<double>? collapseProgress;

  /// 「アイコン＋寄合一覧」の左右反転中か（2026-11-01）。アイコン列と並べる時だけ渡す
  /// （コンピューターの固定の左右分割では常にfalse）。
  final bool mirrored;

  /// [collapseProgress]が非nullの間、まだ畳み切っていない（プレビュー中の）
  /// メッセージ画面をクリックした時に呼ぶ（2026-09-12追加）。寄合一覧を
  /// 左ドラッグで畳む操作は廃止し、クリックでの全画面化に一本化した
  /// （`_TalksTabState._animateIconSplitCollapse(1.0)`を渡す想定）。
  final VoidCallback? onExpandTap;

  @override
  ConsumerState<_DmDetailWithRooms> createState() => _DmDetailWithRoomsState();
}

class _DmDetailWithRoomsState extends ConsumerState<_DmDetailWithRooms> {
  /// 現在表示中の寄合。nullなら寄合一覧の先頭（最古）にフォールバックする
  /// （2026-08-09変更）。
  String? _selectedRoomId;

  /// 寄合一覧のタップでチャット本体を作り直す際に増やし、`ValueKey`へ含める
  /// （チャット本体内の寄合切り替えでは増やさず、作り直さない、2026-10-06追加）。
  int _paneGeneration = 0;

  /// 寄合一覧に並べた談論のうち、開いているもの（2026-12-02）。非nullの間は、メッセージ画面の
  /// 代わりに談論を出す。寄合を選ぶと外す。
  String? _selectedBoardId;

  /// 寄合一覧に並べたお触れのうち、開いているもの（広場側の`_selectedNoticeId`と同じ）。
  String? _selectedNoticeId;

  late final Stream<List<Notice>> _noticesStream = ref
      .read(noticeRepositoryProvider)
      .watchNotices(
        isDm: true,
        parentId: widget.dm.dmId,
        userId: widget.currentUser.userId,
      );

  late final Stream<List<Board>> _boardsStream = ref
      .read(boardRepositoryProvider)
      .watchBoards(
        isDm: true,
        parentId: widget.dm.dmId,
        userId: widget.currentUser.userId,
      );

  late Stream<List<DmRoom>> _roomsStream;

  @override
  void initState() {
    super.initState();
    _roomsStream = _openRoomsStream();
  }

  Stream<List<DmRoom>> _openRoomsStream() => ref
      .read(directMessageRepositoryProvider)
      .watchRooms(dmId: widget.dm.dmId, userId: widget.currentUser.userId);

  /// 寄合の一覧の購読を作り直す（読み込めず空のままの時の再読み込み）。
  void _retryRooms() => setState(() => _roomsStream = _openRoomsStream());

  // モバイルのみ全画面の/callへpushする。PCでは全画面ルートを使わず、
  // 通話セッションを直接開始するだけにする（2026-08-19変更）。以後は
  // `CallOverlay`が今の画面の上に通話画面を重ねて表示する（2026-10-23）。
  Future<void> _startCall(
    DirectMessage dm, {
    bool isVideo = false,
    String? roomId,
    bool urgent = false,
  }) async {
    // 通話は寄合ごとに別々で、同時に入れるのは1つだけ（2026-12-06）。同じ寄合の通話中なら
    // 進行中の通話画面を開き直し、別の通話中なら切り替える確認を出す（黙って切らない）。
    final ongoing = ref.read(activeCallSessionProvider);
    final hasOngoing = ongoing != null && !ongoing.hasEnded;
    if (hasOngoing &&
        ongoing is OneToOneCallSession &&
        ongoing.call.dmId == dm.dmId &&
        ongoing.call.roomId == roomId) {
      reopenActiveCall(ref.read, ongoing);
      return;
    }
    // 緊急の発信（長押し）は、初めて使う時に確認する（2026-11-25）。
    if (urgent &&
        !await confirmUrgentCall(context, ref.read(appStringsProvider)))
      return;
    if (!mounted) return;
    if (hasOngoing) {
      if (!await confirmSwitchCall(context, ref.read(appStringsProvider)))
        return;
      await ref.read(activeCallSessionProvider.notifier).endForSwitch(ongoing);
      if (!mounted) return;
    }
    final callRepository = ref.read(callRepositoryProvider);
    final currentUser = widget.currentUser;
    final other = AppUser(
      userId: dm.otherUserId(currentUser.userId),
      rhingSeed: dm.otherRhingSeed(currentUser.userId),
    );
    // 相手が既に一対の通話中なら、呼び出し音を鳴らさずその場で知らせる（2026-11-23）。
    final busyCalls = await callRepository.findActiveCallsFor(other.userId);
    if (anyOneToOneCallLive(busyCalls, DateTime.now())) {
      if (mounted) {
        showAutoDismissBanner(
          context,
          message: ref.read(appStringsProvider).callCalleeBusy,
        );
      }
      return;
    }
    if (!mounted) return;
    final call = await callRepository.createCall(
      caller: currentUser,
      callee: other,
      dmId: dm.dmId,
      isVideo: isVideo,
      roomId: roomId,
      urgent: urgent,
    );
    // セッションは先に作っておく（2026-11-23、画面遷移の前。モバイルで
    // `/call`をpushした直後の`CallScreen.initState`内で作ると、ウィジェット
    // 構築中の書き込みになりRiverpodの「ビルド中にプロバイダーを変更
    // しようとした」というエラーで落ちる。`startOneToOne`は同じ通話になら
    // 冪等なので、ここで作っておけば`initState`側は既存のセッションを
    // 読むだけになり安全）。
    ref
        .read(activeCallSessionProvider.notifier)
        .startOneToOne(
          call: call,
          isCaller: true,
          callRepository: callRepository,
        );
    if (isMobileCallPlatform) {
      ref
          .read(goRouterProvider)
          .push(
            '/call',
            extra: CallArgs(
              call: call,
              isCaller: true,
              currentUserId: currentUser.userId,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final splitScale = ref.watch(animatedTextScaleProvider);
    final splitLayout = ref.watch(iconSplitLayoutProvider);
    final splitScreenWidth = MediaQuery.sizeOf(context).width;
    final splitWidths = iconSplitWidths(
      scale: splitScale,
      screenWidth: splitScreenWidth,
      layout: splitLayout,
      showPeek: true,
    );
    final dm = widget.dm;
    // 語らい検索のメッセージ内容一致タップで別の寄合宛てのジャンプ要求が
    // 来た場合、選択中の寄合をそちらへ切り替える（2026-09-14追加）。
    // `pendingMessageJumpProvider`自体はここではクリアしない
    // （`chat_screen.dart`の`_pendingJumpSub`のdocコメント参照）。
    ref.listen(pendingMessageJumpProvider, (previous, next) {
      if (next == null) return;
      final (conversation, _, roomId) = next;
      if (conversation != ViewedDm(dm.dmId)) return;
      if (widget.roomListOnly) {
        ref
            .read(lastOpenedRoomProvider.notifier)
            .setLastRoom(ViewedDm(dm.dmId), roomId);
        return;
      }
      if (roomId ==
          lastOpenedRoomIn(
            ref.read(lastOpenedRoomProvider),
            ViewedDm(dm.dmId),
          )) {
        return;
      }
      setState(() {
        _selectedRoomId = roomId;
        _paneGeneration++;
      });
    });
    // 戻る・進むで履歴上の寄合へ戻る要求（2026-10-06追加）。縦表示は
    // `lastOpenedRoomProvider`のwatchだけで追従するため何もしない。分割表示は
    // チャット本体を作り直して指定の寄合を表示する。
    ref.listen(roomSelectionRequestProvider, (previous, next) {
      if (next == null || widget.roomListOnly) return;
      final (conversation, roomId, _) = next;
      if (conversation != ViewedDm(dm.dmId)) return;
      setState(() {
        _selectedRoomId = roomId;
        _paneGeneration++;
      });
    });
    // メッセージ画面で最後に開いた寄合をwatchし、寄合一覧のハイライトを
    // それに追従させる（2026-10-06修正）。以前は`StreamBuilder`内の
    // `ref.read`のみで、寄合一覧のストリームが次に流れるまで（1分程度）
    // 反映されなかった。縦表示（[widget.roomListOnly]）ではこれが表示する
    // 寄合そのもの、分割表示（メッセージ画面を同時表示）ではチャット本体を
    // 作り直さずハイライトだけを追従させる（チャット本体の寄合切り替えは
    // `DmChatPane._switchRoom`のローカル状態変更で完結している為）。
    final watchedLastRoomId = ref.watch(
      lastOpenedRoomProvider.select(
        (m) => lastOpenedRoomIn(m, ViewedDm(dm.dmId)),
      ),
    );
    final currentUser = widget.currentUser;
    final dmRepository = ref.read(directMessageRepositoryProvider);
    final otherUserId = dm.otherUserId(currentUser.userId);
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final conversationName = watchDmListLabel(ref, dm, currentUser.userId);
    final prefsById =
        ref.watch(conversationPrefsProvider(currentUser.userId)).value ??
        const <String, ConversationPrefs>{};
    return StreamBuilder<List<Notice>>(
      stream: _noticesStream,
      builder: (context, noticeSnapshot) => StreamBuilder<List<Board>>(
        stream: _boardsStream,
        builder: (context, boardSnapshot) {
          final notices = noticeSnapshot.data ?? const <Notice>[];
          final boards = boardSnapshot.data ?? const <Board>[];
          return StreamBuilder<List<DmRoom>>(
            stream: _roomsStream,
            builder: (context, snapshot) {
              final rooms = snapshot.data ?? const <DmRoom>[];
              final lastRoomId = widget.roomListOnly
                  ? watchedLastRoomId
                  : ref
                        .read(lastOpenedRoomProvider.notifier)
                        .lastRoomFor(ViewedDm(dm.dmId));
              final roomId =
                  (!widget.roomListOnly &&
                      _selectedRoomId != null &&
                      rooms.any((r) => r.roomId == _selectedRoomId))
                  ? _selectedRoomId!
                  // このインスタンスでまだ何も選んでいない場合、この一対で最後に
                  // 開いていた寄合（[lastOpenedRoomProvider]）があればそれへ
                  // フォールバックする（2026-09-26変更、以前は必ず一番上＝最古の
                  // 寄合にフォールバックしており、直前に開いていた寄合を覚えて
                  // いなかった）。それも無ければ寄合一覧の初回ストリーム未着時
                  // （一瞬）は空文字列のまま描画し、届き次第再描画されるのに
                  // 任せる（2026-09-14変更、以前はdm.defaultRoomIdにフォール
                  // バックしていた）。
                  : (lastRoomId != null &&
                        rooms.any((r) => r.roomId == lastRoomId))
                  ? lastRoomId
                  : (rooms.isNotEmpty ? rooms.first.roomId : '');
              // 寄合一覧でハイライトする寄合（2026-10-06追加）。チャット本体の
              // 寄合（[roomId]）とは別に、最後に開いた寄合へ追従させる。
              final highlightRoomId =
                  (watchedLastRoomId != null &&
                      rooms.any((r) => r.roomId == watchedLastRoomId))
                  ? watchedLastRoomId
                  : roomId;
              // 空文字列のままチャット本体（`DmChatPane`）を構築すると`initState`が
              // 同期的にFirestoreの`.doc('')`を呼んでしまい、"A document path must
              // be a non-empty string"のエラー画面が一瞬映る不具合があった。
              // ストリームの実データが届くまでは何も描画せず待つ（2026-09-15追加）。
              if (roomId.isEmpty) {
                return _RoomsStuckPlaceholder(onRetry: _retryRooms);
              }
              final roomName = rooms
                  .firstWhere(
                    (r) => r.roomId == roomId,
                    orElse: () => DmRoom(
                      roomId: roomId,
                      dmId: dm.dmId,
                      name: ref.read(appStringsProvider).roomDefaultName,
                      participants: dm.participants,
                    ),
                  )
                  .name;

              // 縦表示のアイコン＋寄合一覧レイアウト（[widget.roomListOnly]）では
              // チャット本体を埋め込む余白が無い為、寄合をタップしたら
              // ローカルの選択状態を切り替えるのではなくフルスクリーンチャットへ
              // 遷移する（既存の`/chat/dm`ルートをそのまま使う、2026-09-11追加）。
              // このレイアウトの寄合一覧では既に寄合を選んで来ている為、遷移先
              // チャット画面の寄合タブバーは重複表示になる→非表示にする
              // （`showRoomTabBar: false`、下の左スワイプでの遷移と共通化）。
              // 寄合を開いたら、その寄合の未読数をすぐ0に戻す（2026-11-03）。メッセージ画面側の
              // 既読処理（構築のたびの`_resetUnreadWhileViewing`）が、画面の作り直し・購読の
              // 到着順で間に合わず、2段目以降の寄合のバッジが一覧に残ることがあった為、
              // タップした時点でも直接書く。
              void markRoomRead(String openedRoomId) {
                ref
                    .read(conversationPrefsRepositoryProvider)
                    .setLastRead(
                      userId: currentUser.userId,
                      conversationId: dm.dmId,
                      roomId: openedRoomId,
                    )
                    .catchError((_) {});
              }

              void openRoomFullscreen(
                String targetRoomId,
                String targetRoomName, {
                bool instant = false,
              }) {
                markRoomRead(targetRoomId);
                // 広場と同じ理由（2026-12-03）。
                ref
                    .read(lastOpenedRoomProvider.notifier)
                    .setLastRoom(ViewedDm(dm.dmId), targetRoomId);
                // 全画面のメッセージ画面へ入る時は、区切り線の幅の調整を終える（2026-12-22）。
                ref.read(iconSplitAdjustingProvider.notifier).set(false);
                ref
                    .read(goRouterProvider)
                    .push(
                      '/chat/dm',
                      extra: DmChatArgs(
                        currentUser: currentUser,
                        dm: dm,
                        roomId: targetRoomId,
                        roomName: targetRoomName,
                        showRoomTabBar: false,
                        enterFromRight: true,
                        instant: instant,
                      ),
                    );
              }

              // 開いている談論（2026-12-02）。消えた・見られなくなった談論は、無いものとして扱う。
              final activeBoardId =
                  (_selectedBoardId != null &&
                      boards.any((b) => b.boardId == _selectedBoardId))
                  ? _selectedBoardId
                  : null;
              final canManageBoardsHere = true;
              // 通知のタップで開くお触れ（広場側と同じ）。
              final pendingNoticeId = ref.watch(pendingNoticeIdProvider);
              if (!widget.roomListOnly &&
                  pendingNoticeId != null &&
                  notices.any((n) => n.noticeId == pendingNoticeId)) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  ref.read(pendingNoticeIdProvider.notifier).set(null);
                  setState(() {
                    _selectedBoardId = null;
                    _selectedNoticeId = pendingNoticeId;
                  });
                });
              }
              // 寄合の機能をオフにした一対では、一覧が無く戻れないので、開かない。
              final activeNoticeId =
                  (dm.roomsEnabled &&
                      _selectedNoticeId != null &&
                      notices.any((n) => n.noticeId == _selectedNoticeId))
                  ? _selectedNoticeId
                  : null;
              void openNoticeFullscreen(String noticeId) {
                ref
                    .read(goRouterProvider)
                    .push(
                      '/chat/notice',
                      extra: NoticeArgs(
                        currentUser: currentUser,
                        dmId: dm.dmId,
                        noticeId: noticeId,
                      ),
                    );
              }

              void selectNotice(String noticeId) => setState(() {
                _selectedBoardId = null;
                _selectedNoticeId = noticeId;
              });

              void openBoardFullscreen(String boardId) {
                ref
                    .read(goRouterProvider)
                    .push(
                      '/chat/board',
                      extra: BoardArgs(
                        currentUser: currentUser,
                        isDm: true,
                        parentId: dm.dmId,
                        boardId: boardId,
                        canManage: canManageBoardsHere,
                        allMemberIds: dm.participants,
                      ),
                    );
              }

              final rawRoomListPane = RoomListPane(
                headerZoneHeight: _SearchInsetScope.headerZoneOf(context),
                listTopPadding: _SearchInsetScope.headerZoneOf(context) == null
                    ? 12
                    : _kRoomListTopPadding,
                conversationId: dm.dmId,
                conversationName: conversationName,
                rooms: [
                  for (final r in _orderedRooms(
                    rooms,
                    dm.roomOrder,
                    (r) => r.roomId,
                  ))
                    (
                      roomId: r.roomId,
                      name: r.name,
                      unreadCount: r.roomId == highlightRoomId
                          ? 0
                          : (prefsById[dm.dmId]?.unreadByRoom[r.roomId] ?? 0),
                    ),
                ],
                selectedRoomId: activeBoardId != null || activeNoticeId != null
                    ? null
                    : highlightRoomId,
                notices: [
                  for (final n in orderedByIds(
                    notices,
                    dm.noticeOrder,
                    (n) => n.noticeId,
                  ))
                    (
                      noticeId: n.noticeId,
                      name: n.name,
                      isPrivate: n.isPrivate,
                      unreadCount: n.noticeId == activeNoticeId
                          ? 0
                          : (prefsById[dm.dmId]
                                    ?.unreadByRoom['notice:${n.noticeId}'] ??
                                0),
                    ),
                ],
                selectedNoticeId: activeNoticeId,
                onSelectNotice: widget.roomListOnly
                    ? (n) {
                        selectNotice(n.noticeId);
                        openNoticeFullscreen(n.noticeId);
                      }
                    : (n) {
                        if (n.noticeId == activeNoticeId) {
                          widget.onExpandTap?.call();
                          return;
                        }
                        leaveBoardWithCollapse(ref, activeBoardId, () {
                          if (!mounted) return;
                          selectNotice(n.noticeId);
                        });
                      },
                onPromptCreateNotice: () async {
                  final id = await promptAndCreateNotice(
                    context,
                    ref,
                    dm: dm,
                    creatorId: currentUser.userId,
                  );
                  if (id == null || !mounted) return;
                  selectNotice(id);
                  if (widget.roomListOnly) openNoticeFullscreen(id);
                },
                boards: [
                  for (final b in orderedByIds(
                    boards,
                    dm.boardOrder,
                    (b) => b.boardId,
                  ))
                    (
                      boardId: b.boardId,
                      name: b.name,
                      isPrivate: b.isPrivate,
                      unreadCount: boardUnreadTotal(
                        prefsById[dm.dmId]?.unreadByRoom ?? const {},
                        b.boardId,
                      ),
                    ),
                ],
                selectedBoardId: activeBoardId,
                onSelectBoard: widget.roomListOnly
                    ? (b) {
                        setState(() {
                          _selectedNoticeId = null;
                          _selectedBoardId = b.boardId;
                        });
                        openBoardFullscreen(b.boardId);
                      }
                    : (b) {
                        if (b.boardId == activeBoardId) {
                          widget.onExpandTap?.call();
                          return;
                        }
                        leaveBoardWithCollapse(ref, activeBoardId, () {
                          if (!mounted) return;
                          setState(() {
                            _selectedNoticeId = null;
                            _selectedBoardId = b.boardId;
                          });
                        });
                      },
                onSelectRoom: widget.roomListOnly
                    ? (room) {
                        setState(() {
                          _selectedBoardId = null;
                          _selectedNoticeId = null;
                        });
                        openRoomFullscreen(room.roomId, room.name);
                      }
                    : (room) {
                        if (activeBoardId == null &&
                            activeNoticeId == null &&
                            room.roomId == highlightRoomId) {
                          // 選択中の寄合を再タップしたらメッセージ画面を全画面表示する
                          // （2026-10-07、ユーザー指示。タブレットのみ＝
                          // `onExpandTap`がnullでない時だけ、PC・スマホは従来どおり
                          // 何もしない）。
                          widget.onExpandTap?.call();
                          return;
                        }
                        // 開いているカードが有る談論からは、左のパネルを収納してから移る。
                        leaveBoardWithCollapse(ref, activeBoardId, () {
                          if (!mounted) return;
                          markRoomRead(room.roomId);
                          setState(() {
                            _selectedBoardId = null;
                            _selectedNoticeId = null;
                            _selectedRoomId = room.roomId;
                            _paneGeneration++;
                          });
                        });
                      },
                onCreateRoom: (name) =>
                    dmRepository.createRoom(dmId: dm.dmId, name: name),
                onCreateBoard: () => createBoardAndOpen(
                  context,
                  ref,
                  isDm: true,
                  parentId: dm.dmId,
                  currentUser: currentUser,
                  canManage: true,
                  allMemberIds: dm.participants,
                  onCreated: (id) {
                    setState(() {
                      _selectedNoticeId = null;
                      _selectedBoardId = id;
                    });
                    if (widget.roomListOnly) openBoardFullscreen(id);
                  },
                ),
                // 寄合と談論は、種別をまたいで1本に並べ替える（2026-12-02）。
                itemOrder: dm.itemOrder,
                onReorderItems: (itemIds) =>
                    dmRepository.setItemOrder(dmId: dm.dmId, itemIds: itemIds),
                onOpenConversationSettings: () => showDmSettingsDialog(
                  context,
                  currentUser: currentUser,
                  dm: dm,
                  otherUserId: otherUserId,
                  isGlass: isGlass,
                ),
              );
              final roomListPane = scaledSplitPane(
                splitScale,
                _SearchInsetPad(child: rawRoomListPane),
              );

              if (widget.roomListOnly) {
                // 単一モードの会話はここに辿り着く前（アイコンタップ時点）で
                // 直接フルスクリーン遷移させている為、通常は到達しない防御的な
                // フォールバック。
                if (!dm.roomsEnabled) return const _EmptyDetailPlaceholder();
                // 談論が選択中の間は、左スワイプで開く寄合のプレビューを出さない（ハイライトが談論に
                // あるのに、寄合が開いてしまう為、2026-12-03）。
                if (activeBoardId != null || activeNoticeId != null) {
                  return roomListPane;
                }
                // 寄合一覧上で左スワイプすると、現在ハイライトされている
                // （＝色が付いている）寄合を指の動きに追従しながら開く
                // （2026-09-11追加、2026-09-14にインタラクティブ化。
                // `_SwipeToOpenRoomPreview`参照）。
                return _SwipeToOpenRoomPreview(
                  roomList: roomListPane,
                  preview: DmChatPane(
                    key: ValueKey('preview-dm-${dm.dmId}-$roomId'),
                    currentUser: currentUser,
                    dm: dm,
                    roomId: roomId,
                    roomName: roomName,
                    showRoomTabBar: false,
                  ),
                  onOpen: () =>
                      openRoomFullscreen(roomId, roomName, instant: true),
                );
              }

              // タブレット・コンピューター縦表示のアイコン＋寄合一覧レイアウトでは、
              // 寄合一覧の右隣にチャット本体を同時表示しつつ、[widget.collapseProgress]
              // の進行度に合わせて寄合一覧を畳めるようにする（2026-09-12追加、
              // ドラッグ検知自体は`_TalksTabState._buildIconSplitPane`側で行う）。
              final collapseProgress = widget.collapseProgress;
              // 寄合一覧が現れる動きの幅。メッセージ画面を畳んで隠している分は除く。
              final entryShift =
                  splitWidths.list * (1 - (collapseProgress?.value ?? 0));
              final roomListBox = _LiveWidth(
                base: splitWidths.list,
                isRail: false,
                builder: (w, child) => collapseProgress == null
                    ? SizedBox(width: w, child: child)
                    : _CollapsibleWidthPanel(
                        progress: collapseProgress,
                        width: w,
                        mirrored: widget.mirrored,
                        child: child,
                      ),
                child: roomListPane,
              );

              // 寄合一覧とメッセージ画面の間の区切り線（ドラッグで寄合一覧の幅を変える）。
              final listDivider = SplitDivider(
                width: splitWidths.list,
                mirrored: widget.mirrored,
                onChanged: (w) => ref
                    .read(iconSplitDragProvider.notifier)
                    .set(
                      iconSplitWidths(
                        scale: splitScale,
                        screenWidth: splitScreenWidth,
                        layout: splitLayout.copyWith(
                          listFraction: w / splitScreenWidth,
                        ),
                        showPeek: true,
                      ),
                    ),
                onDragEnd: () {
                  final drag = ref.read(iconSplitDragProvider);
                  final layoutNotifier = ref.read(
                    iconSplitLayoutProvider.notifier,
                  );
                  if (drag != null)
                    layoutNotifier.setList(drag.list / splitScreenWidth);
                  ref.read(iconSplitDragProvider.notifier).clear();
                  layoutNotifier.persist();
                },
                onReset: () =>
                    ref.read(iconSplitLayoutProvider.notifier).resetList(),
              );

              return Row(
                textDirection: widget.mirrored
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                children: [
                  // 単一モードではサイドバーを出さない（2026-07-29追加、
                  // `DirectMessage.roomsEnabled`参照）。寄合を増やす操作は
                  // ハンバーガーメニューから行う（`_DmMenuButton`参照）。
                  if (dm.roomsEnabled) ...[
                    RoomPaneEntry(
                      animation: widget.roomEntry,
                      child: roomListBox,
                    ),
                    RoomEntryShift(
                      animation: widget.roomEntry,
                      shift: entryShift,
                      child: collapseProgress == null
                          ? listDivider
                          : _CollapsibleDivider(
                              progress: collapseProgress,
                              dragHandle: listDivider,
                            ),
                    ),
                  ],
                  Expanded(
                    child: RoomEntryChat(
                      animation: widget.roomEntry,
                      shift: entryShift,
                      child: buildExpandableChatPane(
                        mirrored: widget.mirrored,
                        collapseProgress: collapseProgress,
                        onExpandTap: widget.onExpandTap,
                        chatPane: activeNoticeId != null
                            ? NoticePaneHost(
                                key: ValueKey('detail-notice-$activeNoticeId'),
                                noticeId: activeNoticeId,
                                dmId: dm.dmId,
                                currentUser: currentUser,
                                onGone: () =>
                                    setState(() => _selectedNoticeId = null),
                              )
                            : activeBoardId != null
                            ? BoardPaneHost(
                                key: ValueKey('detail-board-$activeBoardId'),
                                boardId: activeBoardId,
                                isDm: true,
                                parentId: dm.dmId,
                                currentUser: currentUser,
                                canManage: canManageBoardsHere,
                                allMemberIds: dm.participants,
                                onGone: () =>
                                    setState(() => _selectedBoardId = null),
                              )
                            : DmChatPane(
                                key: ValueKey(
                                  'detail-dm-${dm.dmId}-$roomId-$_paneGeneration',
                                ),
                                currentUser: currentUser,
                                dm: dm,
                                roomId: roomId,
                                roomName: roomName,
                                onCallPressed: (roomId) =>
                                    _startCall(dm, roomId: roomId),
                                onVideoCallPressed: (roomId) => _startCall(
                                  dm,
                                  isVideo: true,
                                  roomId: roomId,
                                ),
                                onUrgentCallPressed: (roomId) => _startCall(
                                  dm,
                                  roomId: roomId,
                                  urgent: true,
                                ),
                                onUrgentVideoCallPressed: (roomId) =>
                                    _startCall(
                                      dm,
                                      isVideo: true,
                                      roomId: roomId,
                                      urgent: true,
                                    ),
                              ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// [_DmDetailWithRooms]と同じ構成・同じ理由の広場版（フォールバックも同様に
/// 一番上の寄合）。寄合の追加・削除はmanageRooms権限を持つメンバーのみ
/// （firestore.rulesで強制、ここではUI上の操作可否も合わせる）。
class _GroupDetailWithRooms extends ConsumerStatefulWidget {
  const _GroupDetailWithRooms({
    required this.currentUser,
    required this.group,
    this.roomListOnly = false,
    this.roomEntry,
    this.collapseProgress,
    this.mirrored = false,
    this.onExpandTap,
    super.key,
  });

  final AppUser currentUser;
  final Group group;

  /// 寄合一覧が無い語らいから、有る語らいへ移った時だけ渡す。寄合一覧が左からスライドして現れる
  /// （1が出し切った状態、2026-11-26、コンピューターの左右分割）。
  final Animation<double>? roomEntry;

  /// [_DmDetailWithRooms.roomListOnly]と同じ（2026-09-11追加）。
  final bool roomListOnly;

  /// [_DmDetailWithRooms.collapseProgress]と同じ（2026-09-12追加）。
  final ValueListenable<double>? collapseProgress;

  /// 「アイコン＋寄合一覧」の左右反転中か（2026-11-01）。アイコン列と並べる時だけ渡す
  /// （コンピューターの固定の左右分割では常にfalse）。
  final bool mirrored;

  /// [_DmDetailWithRooms.onExpandTap]と同じ（2026-09-12追加）。
  final VoidCallback? onExpandTap;

  @override
  ConsumerState<_GroupDetailWithRooms> createState() =>
      _GroupDetailWithRoomsState();
}

class _GroupDetailWithRoomsState extends ConsumerState<_GroupDetailWithRooms> {
  String? _selectedRoomId;

  /// 寄合一覧のタップでチャット本体を作り直す際に増やし、`ValueKey`へ含める
  /// （チャット本体内の寄合切り替えでは増やさず、作り直さない、2026-10-06追加）。
  int _paneGeneration = 0;

  /// 寄合一覧に並べた談論のうち、開いているもの（2026-12-02）。非nullの間は、メッセージ画面の
  /// 代わりに談論を出す。寄合を選ぶと外す。
  String? _selectedBoardId;

  /// 寄合一覧に並べたお触れのうち、開いているもの（2026-12-02）。非nullの間は、メッセージ画面の
  /// 代わりにお触れを出す。寄合・談論を選ぶと外す。
  String? _selectedNoticeId;

  late final Stream<List<Notice>> _noticesStream = ref
      .read(noticeRepositoryProvider)
      .watchNotices(
        isDm: false,
        parentId: widget.group.groupId,
        userId: widget.currentUser.userId,
      );

  late final Stream<List<Board>> _boardsStream = ref
      .read(boardRepositoryProvider)
      .watchBoards(
        isDm: false,
        parentId: widget.group.groupId,
        userId: widget.currentUser.userId,
      );

  late Stream<List<Room>> _roomsStream;

  @override
  void initState() {
    super.initState();
    _roomsStream = _openRoomsStream();
  }

  Stream<List<Room>> _openRoomsStream() => ref
      .read(groupRepositoryProvider)
      .watchRooms(
        groupId: widget.group.groupId,
        userId: widget.currentUser.userId,
      );

  /// 寄合の一覧の購読を作り直す（読み込めず空のままの時の再読み込み）。
  void _retryRooms() => setState(() => _roomsStream = _openRoomsStream());

  @override
  Widget build(BuildContext context) {
    final splitScale = ref.watch(animatedTextScaleProvider);
    final splitLayout = ref.watch(iconSplitLayoutProvider);
    final splitScreenWidth = MediaQuery.sizeOf(context).width;
    final splitWidths = iconSplitWidths(
      scale: splitScale,
      screenWidth: splitScreenWidth,
      layout: splitLayout,
      showPeek: true,
    );
    final group = widget.group;
    // [_DmDetailWithRoomsState.build]と同じ理由（2026-09-14追加）。
    ref.listen(pendingMessageJumpProvider, (previous, next) {
      if (next == null) return;
      final (conversation, _, roomId) = next;
      if (conversation != ViewedGroup(group.groupId)) return;
      if (widget.roomListOnly) {
        ref
            .read(lastOpenedRoomProvider.notifier)
            .setLastRoom(ViewedGroup(group.groupId), roomId);
        return;
      }
      if (roomId ==
          lastOpenedRoomIn(
            ref.read(lastOpenedRoomProvider),
            ViewedGroup(group.groupId),
          )) {
        return;
      }
      setState(() {
        _selectedRoomId = roomId;
        _paneGeneration++;
      });
    });
    // 戻る・進むで履歴上の寄合へ戻る要求（2026-10-06追加）。縦表示は
    // `lastOpenedRoomProvider`のwatchだけで追従するため何もしない。分割表示は
    // チャット本体を作り直して指定の寄合を表示する。
    ref.listen(roomSelectionRequestProvider, (previous, next) {
      if (next == null || widget.roomListOnly) return;
      final (conversation, roomId, _) = next;
      if (conversation != ViewedGroup(group.groupId)) return;
      setState(() {
        _selectedRoomId = roomId;
        _paneGeneration++;
      });
    });
    // メッセージ画面で最後に開いた寄合をwatchし、寄合一覧のハイライトを
    // それに追従させる（2026-10-06修正）。以前は`StreamBuilder`内の
    // `ref.read`のみで、寄合一覧のストリームが次に流れるまで（1分程度）
    // 反映されなかった。縦表示（[widget.roomListOnly]）ではこれが表示する
    // 寄合そのもの、分割表示（メッセージ画面を同時表示）ではチャット本体を
    // 作り直さずハイライトだけを追従させる（チャット本体の寄合切り替えは
    // `GroupChatPane._switchRoom`のローカル状態変更で完結している為）。
    final watchedLastRoomId = ref.watch(
      lastOpenedRoomProvider.select(
        (m) => lastOpenedRoomIn(m, ViewedGroup(group.groupId)),
      ),
    );
    final currentUser = widget.currentUser;
    final prefsById =
        ref.watch(conversationPrefsProvider(currentUser.userId)).value ??
        const <String, ConversationPrefs>{};
    final groupRepository = ref.read(groupRepositoryProvider);
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final canManageRooms = hasGroupPermission(
      group: group,
      userId: currentUser.userId,
      permission: GroupPermission.manageRooms,
    );
    final canManageBoards = hasGroupPermission(
      group: group,
      userId: currentUser.userId,
      permission: GroupPermission.manageBoards,
    );
    return StreamBuilder<List<Notice>>(
      stream: _noticesStream,
      builder: (context, noticeSnapshot) {
        final notices = noticeSnapshot.data ?? const <Notice>[];
        return StreamBuilder<List<Board>>(
          stream: _boardsStream,
          builder: (context, boardSnapshot) {
            final boards = boardSnapshot.data ?? const <Board>[];
            return StreamBuilder<List<Room>>(
              stream: _roomsStream,
              builder: (context, snapshot) {
                final rooms = snapshot.data ?? const <Room>[];
                final lastRoomId = widget.roomListOnly
                    ? watchedLastRoomId
                    : ref
                          .read(lastOpenedRoomProvider.notifier)
                          .lastRoomFor(ViewedGroup(group.groupId));
                final roomId =
                    (!widget.roomListOnly &&
                        _selectedRoomId != null &&
                        rooms.any((r) => r.roomId == _selectedRoomId))
                    ? _selectedRoomId!
                    // [_DmDetailWithRoomsState.build]と同じ理由（2026-09-26変更）。
                    : (lastRoomId != null &&
                          rooms.any((r) => r.roomId == lastRoomId))
                    ? lastRoomId
                    : (rooms.isNotEmpty ? rooms.first.roomId : '');
                // 寄合一覧でハイライトする寄合（2026-10-06追加）。チャット本体の
                // 寄合（[roomId]）とは別に、最後に開いた寄合へ追従させる。
                final highlightRoomId =
                    (watchedLastRoomId != null &&
                        rooms.any((r) => r.roomId == watchedLastRoomId))
                    ? watchedLastRoomId
                    : roomId;
                // [_DmDetailWithRoomsState.build]と同じ理由（2026-09-15追加）。
                if (roomId.isEmpty) {
                  return _RoomsStuckPlaceholder(onRetry: _retryRooms);
                }
                final roomName = rooms
                    .firstWhere(
                      (r) => r.roomId == roomId,
                      orElse: () => Room(
                        roomId: roomId,
                        groupId: group.groupId,
                        name: ref.read(appStringsProvider).roomDefaultName,
                        memberIds: group.memberIds,
                      ),
                    )
                    .name;

                // [_DmDetailWithRooms]と同じ理由（2026-09-11追加）。
                // 寄合を開いたら、その寄合の未読数をすぐ0に戻す（2026-11-03）。メッセージ画面側の
                // 既読処理（構築のたびの`_resetUnreadWhileViewing`）が、画面の作り直し・購読の
                // 到着順で間に合わず、2段目以降の寄合のバッジが一覧に残ることがあった為、
                // タップした時点でも直接書く。
                void markRoomRead(String openedRoomId) {
                  ref
                      .read(conversationPrefsRepositoryProvider)
                      .setLastRead(
                        userId: currentUser.userId,
                        conversationId: group.groupId,
                        roomId: openedRoomId,
                      )
                      .catchError((_) {});
                }

                void openRoomFullscreen(
                  String targetRoomId,
                  String targetRoomName, {
                  bool instant = false,
                }) {
                  markRoomRead(targetRoomId);
                  // 一覧の選択（最後に開いた寄合）を、開く瞬間に移す。画面の作成を待つと、一覧へ
                  // 戻った時に選択が動いて見える（2026-12-03）。
                  ref
                      .read(lastOpenedRoomProvider.notifier)
                      .setLastRoom(ViewedGroup(group.groupId), targetRoomId);
                  // 全画面のメッセージ画面へ入る時は、区切り線の幅の調整を終える（2026-12-22）。
                  ref.read(iconSplitAdjustingProvider.notifier).set(false);
                  ref
                      .read(goRouterProvider)
                      .push(
                        '/chat/group',
                        extra: GroupChatArgs(
                          currentUser: currentUser,
                          group: group,
                          roomId: targetRoomId,
                          roomName: targetRoomName,
                          showRoomTabBar: false,
                          enterFromRight: true,
                          instant: instant,
                        ),
                      );
                }

                // 開いている談論（2026-12-02）。消えた・見られなくなった談論は、無いものとして扱う。
                final activeBoardId =
                    (_selectedBoardId != null &&
                        boards.any((b) => b.boardId == _selectedBoardId))
                    ? _selectedBoardId
                    : null;
                final canManageBoardsHere = canManageBoards;
                // 通知のタップで開くお触れ（2026-12-02）。一覧が出ている画面（狭い画面の寄合一覧は除く）が、
                // 見つけたら選んで、印を消す。
                final pendingNoticeId = ref.watch(pendingNoticeIdProvider);
                if (!widget.roomListOnly &&
                    pendingNoticeId != null &&
                    notices.any((n) => n.noticeId == pendingNoticeId)) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    ref.read(pendingNoticeIdProvider.notifier).set(null);
                    setState(() {
                      _selectedBoardId = null;
                      _selectedNoticeId = pendingNoticeId;
                    });
                  });
                }
                // 通知のタップで開く談論（2026-12-04）。お触れと同じ。
                final pendingBoardId = ref.watch(pendingBoardIdProvider);
                if (!widget.roomListOnly &&
                    pendingBoardId != null &&
                    boards.any((b) => b.boardId == pendingBoardId)) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    ref.read(pendingBoardIdProvider.notifier).set(null);
                    setState(() {
                      _selectedNoticeId = null;
                      _selectedBoardId = pendingBoardId;
                    });
                  });
                }
                // 開いているお触れ（2026-12-02）。消えた・見られなくなったものは、無いものとして扱う。
                final activeNoticeId =
                    (_selectedNoticeId != null &&
                        notices.any((n) => n.noticeId == _selectedNoticeId))
                    ? _selectedNoticeId
                    : null;
                void openNoticeFullscreen(String noticeId) {
                  // 談論・寄合と同じく、専用のルートで開く（右スワイプで戻る、2026-12-03）。
                  ref
                      .read(goRouterProvider)
                      .push(
                        '/chat/notice',
                        extra: NoticeArgs(
                          currentUser: currentUser,
                          group: group,
                          noticeId: noticeId,
                        ),
                      );
                }

                void openBoardFullscreen(String boardId) {
                  ref
                      .read(goRouterProvider)
                      .push(
                        '/chat/board',
                        extra: BoardArgs(
                          currentUser: currentUser,
                          isDm: false,
                          parentId: group.groupId,
                          boardId: boardId,
                          canManage: canManageBoardsHere,
                          allMemberIds: group.memberIds,
                        ),
                      );
                }

                final rawRoomListPane = RoomListPane(
                  headerZoneHeight: _SearchInsetScope.headerZoneOf(context),
                  listTopPadding:
                      _SearchInsetScope.headerZoneOf(context) == null
                      ? 12
                      : _kRoomListTopPadding,
                  conversationId: group.groupId,
                  conversationName: group.name,
                  rooms: [
                    for (final r in _orderedRooms(
                      rooms,
                      group.roomOrder,
                      (r) => r.roomId,
                    ))
                      (
                        roomId: r.roomId,
                        name: r.name,
                        unreadCount: r.roomId == highlightRoomId
                            ? 0
                            : (prefsById[group.groupId]?.unreadByRoom[r
                                      .roomId] ??
                                  0),
                      ),
                  ],
                  selectedRoomId:
                      activeBoardId != null || activeNoticeId != null
                      ? null
                      : highlightRoomId,
                  privateRoomIds: {
                    for (final r in rooms)
                      if (r.isPrivate) r.roomId,
                  },
                  notices: [
                    for (final n in orderedByIds(
                      notices,
                      group.noticeOrder,
                      (n) => n.noticeId,
                    ))
                      (
                        noticeId: n.noticeId,
                        name: n.name,
                        isPrivate: n.isPrivate,
                        // 開いているお触れは既読。寄合と同じく、未読は`unreadByRoom`の
                        // `notice:`＋お触れのidに入る（2026-12-02）。
                        unreadCount: n.noticeId == activeNoticeId
                            ? 0
                            : (prefsById[group.groupId]
                                      ?.unreadByRoom['notice:${n.noticeId}'] ??
                                  0),
                      ),
                  ],
                  selectedNoticeId: activeNoticeId,
                  onSelectNotice: widget.roomListOnly
                      ? (n) {
                          // 開く瞬間に、一覧の選択を移しておく（戻った時に動いて見えない
                          // ように、2026-12-03）。
                          setState(() {
                            _selectedBoardId = null;
                            _selectedNoticeId = n.noticeId;
                          });
                          openNoticeFullscreen(n.noticeId);
                        }
                      : (n) {
                          if (n.noticeId == activeNoticeId) {
                            widget.onExpandTap?.call();
                            return;
                          }
                          leaveBoardWithCollapse(
                            ref,
                            activeBoardId,
                            () {
                              if (!mounted) return;
                              setState(() {
                                _selectedBoardId = null;
                                _selectedNoticeId = n.noticeId;
                              });
                            },
                            nextMemberIds: notices
                                .firstWhereOrNull(
                                  (x) => x.noticeId == n.noticeId,
                                )
                                ?.memberIds,
                          );
                        },
                  boards: [
                    for (final b in orderedByIds(
                      boards,
                      group.boardOrder,
                      (b) => b.boardId,
                    ))
                      (
                        boardId: b.boardId,
                        name: b.name,
                        isPrivate: b.isPrivate,
                        unreadCount: boardUnreadTotal(
                          prefsById[group.groupId]?.unreadByRoom ?? const {},
                          b.boardId,
                        ),
                      ),
                  ],
                  selectedBoardId: activeBoardId,
                  onSelectBoard: widget.roomListOnly
                      ? (b) {
                          setState(() {
                            _selectedNoticeId = null;
                            _selectedBoardId = b.boardId;
                          });
                          openBoardFullscreen(b.boardId);
                        }
                      : (b) {
                          if (b.boardId == activeBoardId) {
                            widget.onExpandTap?.call();
                            return;
                          }
                          leaveBoardWithCollapse(
                            ref,
                            activeBoardId,
                            () {
                              if (!mounted) return;
                              setState(() {
                                _selectedNoticeId = null;
                                _selectedBoardId = b.boardId;
                              });
                            },
                            nextMemberIds: boards
                                .firstWhereOrNull((x) => x.boardId == b.boardId)
                                ?.memberIds,
                          );
                        },
                  onSelectRoom: widget.roomListOnly
                      ? (room) {
                          setState(() {
                            _selectedBoardId = null;
                            _selectedNoticeId = null;
                          });
                          openRoomFullscreen(room.roomId, room.name);
                        }
                      : (room) {
                          if (activeBoardId == null &&
                              activeNoticeId == null &&
                              room.roomId == highlightRoomId) {
                            // 選択中の寄合を再タップしたらメッセージ画面を全画面表示する
                            // （2026-10-07、ユーザー指示。タブレットのみ＝
                            // `onExpandTap`がnullでない時だけ、PC・スマホは従来どおり
                            // 何もしない）。
                            widget.onExpandTap?.call();
                            return;
                          }
                          // 開いているカードが有る談論からは、左のパネルを収納してから移る。
                          leaveBoardWithCollapse(
                            ref,
                            activeBoardId,
                            () {
                              if (!mounted) return;
                              // 切り替え先の画面が、寄合の一覧が届く前から人数を出せるように覚える。
                              for (final r in rooms) {
                                ref
                                    .read(roomMemberMemoryProvider)
                                    .remember(
                                      group.groupId,
                                      r.roomId,
                                      r.memberIds,
                                    );
                              }
                              markRoomRead(room.roomId);
                              setState(() {
                                _selectedBoardId = null;
                                _selectedNoticeId = null;
                                _selectedRoomId = room.roomId;
                                _paneGeneration++;
                              });
                            },
                            nextMemberIds: rooms
                                .firstWhereOrNull(
                                  (x) => x.roomId == room.roomId,
                                )
                                ?.memberIds,
                          );
                        },
                  onCreateRoom: canManageRooms
                      ? (name) => groupRepository.createRoom(
                          groupId: group.groupId,
                          name: name,
                        )
                      : null,
                  onPromptCreateRoom: canManageRooms
                      ? () => promptAndCreateGroupRoom(
                          context,
                          ref,
                          group: group,
                          creatorId: currentUser.userId,
                        )
                      : null,
                  onPromptCreateNotice:
                      canManageNotices(group: group, userId: currentUser.userId)
                      ? () async {
                          final id = await promptAndCreateNotice(
                            context,
                            ref,
                            group: group,
                            creatorId: currentUser.userId,
                          );
                          if (id == null || !mounted) return;
                          if (widget.roomListOnly) {
                            setState(() {
                              _selectedBoardId = null;
                              _selectedNoticeId = id;
                            });
                            openNoticeFullscreen(id);
                          } else {
                            setState(() {
                              _selectedBoardId = null;
                              _selectedNoticeId = id;
                            });
                          }
                        }
                      : null,
                  onCreateBoard: canManageBoards
                      ? () => createBoardAndOpen(
                          context,
                          ref,
                          isDm: false,
                          parentId: group.groupId,
                          currentUser: currentUser,
                          canManage: true,
                          allMemberIds: group.memberIds,
                          onCreated: widget.roomListOnly
                              ? (id) {
                                  setState(() {
                                    _selectedNoticeId = null;
                                    _selectedBoardId = id;
                                  });
                                  openBoardFullscreen(id);
                                }
                              : (id) => setState(() => _selectedBoardId = id),
                        )
                      : null,
                  // 寄合・談論・お触れは、種別をまたいで1本に並べ替える（2026-12-02）。どれかの
                  // 管理権限があれば並べ替えられる。
                  itemOrder: group.itemOrder,
                  onReorderItems:
                      (canManageRooms ||
                          canManageBoards ||
                          canManageNotices(
                            group: group,
                            userId: currentUser.userId,
                          ))
                      ? (itemIds) async {
                          try {
                            await groupRepository.setItemOrder(
                              groupId: group.groupId,
                              itemIds: itemIds,
                            );
                          } catch (_) {
                            // ルールで拒否された時など。握りつぶさず、バナーで知らせる。
                            if (context.mounted) {
                              showAutoDismissBanner(
                                context,
                                message: ref
                                    .read(boardStringsProvider)
                                    .noticeFailed,
                              );
                            }
                          }
                        }
                      : null,
                  // 全体設定ポップアップ自体は全メンバーが開ける
                  // （中の各項目が個別に権限ゲートされる、2026-07-29変更。
                  // 以前はcanManageRolesの間だけロール管理を直接開いていた）。
                  onOpenConversationSettings: () => showGroupSettingsDialog(
                    context,
                    currentUser: currentUser,
                    group: group,
                    isGlass: isGlass,
                  ),
                );
                final roomListPane = scaledSplitPane(
                  splitScale,
                  _SearchInsetPad(child: rawRoomListPane),
                );

                if (widget.roomListOnly) {
                  // 単一モードの会話はここに辿り着く前（アイコンタップ時点）で
                  // 直接フルスクリーン遷移させている為、通常は到達しない防御的な
                  // フォールバック。
                  if (!group.roomsEnabled)
                    return const _EmptyDetailPlaceholder();
                  // 談論・お触れが選択中の間は、左スワイプで開く寄合のプレビューを出さない
                  // （[_DmDetailWithRooms]と同じ理由、2026-12-03）。
                  if (activeBoardId != null || activeNoticeId != null) {
                    return roomListPane;
                  }
                  // [_DmDetailWithRooms]と同じ理由（2026-09-11追加、2026-09-14に
                  // インタラクティブ化）。
                  return _SwipeToOpenRoomPreview(
                    roomList: roomListPane,
                    preview: GroupChatPane(
                      key: ValueKey('preview-group-${group.groupId}-$roomId'),
                      currentUser: currentUser,
                      group: group,
                      roomId: roomId,
                      roomName: roomName,
                      showRoomTabBar: false,
                    ),
                    onOpen: () =>
                        openRoomFullscreen(roomId, roomName, instant: true),
                  );
                }

                // [_DmDetailWithRoomsState]と同じ理由（2026-09-12追加）。
                final collapseProgress = widget.collapseProgress;
                // 寄合一覧が現れる動きの幅。メッセージ画面を畳んで隠している分は除く。
                final entryShift =
                    splitWidths.list * (1 - (collapseProgress?.value ?? 0));
                final roomListBox = _LiveWidth(
                  base: splitWidths.list,
                  isRail: false,
                  builder: (w, child) => collapseProgress == null
                      ? SizedBox(width: w, child: child)
                      : _CollapsibleWidthPanel(
                          progress: collapseProgress,
                          width: w,
                          mirrored: widget.mirrored,
                          child: child,
                        ),
                  child: roomListPane,
                );

                // 寄合一覧とメッセージ画面の間の区切り線（ドラッグで寄合一覧の幅を変える）。
                final listDivider = SplitDivider(
                  width: splitWidths.list,
                  mirrored: widget.mirrored,
                  onChanged: (w) => ref
                      .read(iconSplitDragProvider.notifier)
                      .set(
                        iconSplitWidths(
                          scale: splitScale,
                          screenWidth: splitScreenWidth,
                          layout: splitLayout.copyWith(
                            listFraction: w / splitScreenWidth,
                          ),
                          showPeek: true,
                        ),
                      ),
                  onDragEnd: () {
                    final drag = ref.read(iconSplitDragProvider);
                    final layoutNotifier = ref.read(
                      iconSplitLayoutProvider.notifier,
                    );
                    if (drag != null)
                      layoutNotifier.setList(drag.list / splitScreenWidth);
                    ref.read(iconSplitDragProvider.notifier).clear();
                    layoutNotifier.persist();
                  },
                  onReset: () =>
                      ref.read(iconSplitLayoutProvider.notifier).resetList(),
                );

                return Row(
                  textDirection: widget.mirrored
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  children: [
                    // 単一モードではサイドバーを出さない（2026-07-29追加、
                    // `Group.roomsEnabled`参照）。「広場自体の設定」・寄合を増やす
                    // 操作はハンバーガーメニューから行う（`_GroupMenuButton`参照）。
                    if (group.roomsEnabled) ...[
                      RoomPaneEntry(
                        animation: widget.roomEntry,
                        child: roomListBox,
                      ),
                      RoomEntryShift(
                        animation: widget.roomEntry,
                        shift: entryShift,
                        child: collapseProgress == null
                            ? listDivider
                            : _CollapsibleDivider(
                                progress: collapseProgress,
                                dragHandle: listDivider,
                              ),
                      ),
                    ],
                    Expanded(
                      child: RoomEntryChat(
                        animation: widget.roomEntry,
                        shift: entryShift,
                        child: buildExpandableChatPane(
                          mirrored: widget.mirrored,
                          collapseProgress: collapseProgress,
                          onExpandTap: widget.onExpandTap,
                          chatPane: activeNoticeId != null
                              ? NoticePaneHost(
                                  key: ValueKey(
                                    'detail-notice-$activeNoticeId',
                                  ),
                                  noticeId: activeNoticeId,
                                  group: group,
                                  currentUser: currentUser,
                                  onGone: () =>
                                      setState(() => _selectedNoticeId = null),
                                )
                              : activeBoardId != null
                              ? BoardPaneHost(
                                  key: ValueKey('detail-board-$activeBoardId'),
                                  boardId: activeBoardId,
                                  isDm: false,
                                  parentId: group.groupId,
                                  currentUser: currentUser,
                                  canManage: canManageBoardsHere,
                                  allMemberIds: group.memberIds,
                                  onGone: () =>
                                      setState(() => _selectedBoardId = null),
                                )
                              : GroupChatPane(
                                  key: ValueKey(
                                    'detail-group-${group.groupId}-$roomId-$_paneGeneration',
                                  ),
                                  currentUser: currentUser,
                                  group: group,
                                  roomId: roomId,
                                  roomName: roomName,
                                ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

/// 語らい一覧の並べ替えボタン。通常のクリック（押して離す）でメニューを開いて選ぶ
/// 他、ボタンを押したまま項目の上までドラッグして離すと、その項目を選べる
/// （2026-11-01）。ポインターのイベントは最初に押したボタンへ届き続ける為、
/// ボタン側の`Listener`で押下中の位置を追い、項目の矩形と照合する。
class _HoldSelectSortButton extends StatefulWidget {
  const _HoldSelectSortButton({
    super.key,
    required this.current,
    required this.isGekiga,
    this.isGlass = false,
    this.size,
    required this.labelOf,
    required this.onSelected,
  });

  final ConversationSortOrder current;

  /// ガラスUIでは、検索欄と同じすりガラスの丸ボタンにする。
  final bool isGlass;

  /// 劇画UIでは、ボタンをモノクロの箱のバッジにし、メニューも黒地・白文字にする。
  final bool isGekiga;

  /// 見出しの行では、トグルと同じ高さ（[talksControlHeight]）で、余白無しで描く。
  /// nullなら従来の40（アイコンレールの縦並び）。
  final double? size;
  final String Function(ConversationSortOrder order) labelOf;
  final ValueChanged<ConversationSortOrder> onSelected;

  @override
  State<_HoldSelectSortButton> createState() => _HoldSelectSortButtonState();
}

class _HoldSelectSortButtonState extends State<_HoldSelectSortButton> {
  final _itemKeys = {
    for (final order in ConversationSortOrder.values) order: GlobalKey(),
  };
  final _hovered = ValueNotifier<ConversationSortOrder?>(null);
  bool _menuOpen = false;

  @override
  void dispose() {
    _hovered.dispose();
    super.dispose();
  }

  ConversationSortOrder? _orderAt(Offset globalPosition) {
    for (final entry in _itemKeys.entries) {
      final box = entry.value.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached) continue;
      if ((box.localToGlobal(Offset.zero) & box.size).contains(
        globalPosition,
      )) {
        return entry.key;
      }
    }
    return null;
  }

  Future<void> _openMenu() async {
    final button = context.findRenderObject()! as RenderBox;
    final navigator = Navigator.of(context);
    final overlay = navigator.overlay!.context.findRenderObject()! as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset(0, button.size.height), ancestor: overlay),
        button.localToGlobal(
          button.size.bottomRight(Offset.zero),
          ancestor: overlay,
        ),
      ),
      Offset.zero & overlay.size,
    );
    _menuOpen = true;
    _hovered.value = null;
    Widget rowOf(BuildContext context, ConversationSortOrder order) =>
        ValueListenableBuilder<ConversationSortOrder?>(
          valueListenable: _hovered,
          builder: (context, hovered, _) => Container(
            key: _itemKeys[order],
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.centerLeft,
            constraints: const BoxConstraints(minHeight: 48),
            color: hovered == order
                ? (widget.isGekiga
                          ? GekigaColors.onPanel
                          : Theme.of(context).colorScheme.onSurface)
                      .withValues(alpha: 0.12)
                : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check,
                  size: 18,
                  color: order == widget.current
                      ? (widget.isGekiga ? gekigaTextColor(context) : null)
                      : Colors.transparent,
                ),
                const SizedBox(width: 8),
                Text(
                  widget.labelOf(order),
                  style: widget.isGekiga
                      ? TextStyle(color: gekigaTextColor(context))
                      : null,
                ),
              ],
            ),
          ),
        );
    final selected = await showMenu<ConversationSortOrder>(
      context: context,
      position: position,
      // 劇画UIは他の劇画のメニュー・吹き出しと同じ、白枠→黒枠→黒地の直角の箱で包む。
      color: widget.isGekiga ? Colors.transparent : null,
      elevation: widget.isGekiga ? 0 : null,
      shadowColor: widget.isGekiga ? Colors.transparent : null,
      items: widget.isGekiga
          ? [
              PopupMenuItem<ConversationSortOrder>(
                enabled: false,
                padding: EdgeInsets.zero,
                child: Builder(
                  builder: (menuContext) => GekigaStraightMonochromeBox(
                    isMe: false,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 160),
                      child: IntrinsicWidth(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final order in ConversationSortOrder.values)
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () =>
                                    Navigator.of(menuContext).pop(order),
                                child: rowOf(menuContext, order),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ]
          : [
              for (final order in ConversationSortOrder.values)
                PopupMenuItem(
                  value: order,
                  padding: EdgeInsets.zero,
                  child: rowOf(context, order),
                ),
            ],
    );
    _menuOpen = false;
    _hovered.value = null;
    if (selected != null) widget.onSelected(selected);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) {
        if (event.kind == PointerDeviceKind.mouse &&
            event.buttons != kPrimaryMouseButton) {
          return;
        }
        if (!_menuOpen) _openMenu();
      },
      onPointerMove: (event) {
        if (_menuOpen) _hovered.value = _orderAt(event.position);
      },
      onPointerUp: (event) {
        if (!_menuOpen) return;
        final order = _orderAt(event.position);
        // 項目の上で離した時だけ、その項目を選んでメニューを閉じる。ボタンの上で
        // 離した（通常のクリック）時はメニューを開いたままにする。
        if (order != null) Navigator.of(context).pop(order);
      },
      // クリックした時の半透明の円（スプラッシュ・ハイライト・ホバー）は出さない。
      child: widget.size != null
          ? _headerButton(context)
          : _railButton(context),
    );
  }

  /// 見出しの行（トグルと同じ高さ、余白無し）。
  Widget _headerButton(BuildContext context) {
    final size = widget.size!;
    if (widget.isGekiga) {
      return GekigaIconBadge(
        icon: Icons.sort,
        size: size,
        thicknessBase: kGekigaBoxThicknessBase,
        seed: gekigaToolbarIconSeed,
      );
    }
    if (isBlockTheme(context)) {
      return blockHeaderButton(context, icon: Icons.sort, size: size);
    }
    if (widget.isGlass) {
      return GlassIconButton(
        icon: Icons.sort,
        size: size,
        accentColorOverride: Theme.of(context).colorScheme.onSurfaceVariant,
        onPressed: _noop,
      );
    }
    return flatCircleIconButton(
      context,
      icon: Icons.sort,
      size: size,
      onPressed: _noop,
    );
  }

  /// アイコンレール（縦並び、40px、周りに余白4）。
  Widget _railButton(BuildContext context) {
    return widget.isGekiga
        ? const Padding(
            padding: EdgeInsets.all(4),
            child: SkeletonShape(
              child: GekigaIconBadge(icon: Icons.sort, size: 40),
            ),
          )
        : isBlockTheme(context)
        ? SkeletonShape(
            child: blockIconButton(context, icon: Icons.sort, size: 40),
          )
        : widget.isGlass
        ? Padding(
            padding: const EdgeInsets.all(4),
            child: SkeletonShape(
              child: GlassIconButton(
                icon: Icons.sort,
                size: 40,
                accentColorOverride: Theme.of(
                  context,
                ).colorScheme.onSurfaceVariant,
                onPressed: _noop,
              ),
            ),
          )
        : Padding(
            padding: const EdgeInsets.all(4),
            child: SkeletonShape(
              child: flatCircleIconButton(
                context,
                icon: Icons.sort,
                size: 40,
                onPressed: _noop,
              ),
            ),
          );
  }

  static void _noop() {}
}

/// チョークで選択中の行の、文字・アイコン色（塗りは`BlockTalkTileWrap`が描く為、`ListTile`の選択色は使わない）。
/// それ以外は`null`（ListTileの既定のまま）。
Color? chalkSelectedFg(BuildContext context, bool selected) {
  if (!selected || RingListScope.styleOf(context) != null) return null;
  if (isKinariTheme(context)) return kinariTileForeground(context, selected);
  if (!isChalkTheme(context)) return null;
  return Theme.of(context).colorScheme.onPrimary;
}

/// 語らい一覧の行を、版画だけ太枠と硬い影の箱で囲む（他のスタイルはそのまま）。
/// 選択中はアクセントで塗る（中の`ListTile`の選択色と同じ）。
class BlockTalkTileWrap extends StatelessWidget {
  const BlockTalkTileWrap({required this.selected, required this.child});

  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // 「丸で囲む」: 1つの大きなブロックの中で、選択中だけ、線の枠で囲む。
    final ringStyle = RingListScope.styleOf(context);
    if (ringStyle != null) {
      if (!selected) return child;
      return RingSelectedMarker(style: ringStyle, child: child);
    }
    // 紙肌: 選択中は浮いた面、他はへこんだ面。
    if (isKinariTheme(context)) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: KinariTileFrame(selected: selected, child: child),
      );
    }
    if (!isBlockTheme(context)) {
      // フラット: 1行ずつ、アクセントカラーの線で囲む。
      return Consumer(
        builder: (context, ref, _) {
          // 斜陽も、フラットと同じ1行ずつの箱にする。寄合一覧（`RoomListPane`）は斜陽もこの作りで、
          // 縦の余白（3px）と縁の箱を持つ。ここだけ素通しにすると、語らいの行が余白無く詰まる
          // （2026-12-13、ユーザー指示）。形は`appShape`が斜陽の平行四辺形にする。
          final style = ref.watch(appUiStyleProvider);
          if (style != AppUiStyle.flat && style != AppUiStyle.slant) {
            return child;
          }
          final scheme = Theme.of(context).colorScheme;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Material(
              color: selected ? scheme.primary : scheme.surface,
              shape: appShape(
                context,
                12,
                side: BorderSide(color: scheme.primary),
              ),
              clipBehavior: Clip.antiAlias,
              child: child,
            ),
          );
        },
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 3, 6, 7),
      child: blockFitWidth(
        blockMaterialBox(
          context,
          color: selected
              ? scheme.primary
              : (Theme.of(context).brightness == Brightness.light
                    ? Colors.white
                    : scheme.surface),
          child: child,
        ),
      ),
    );
  }
}

/// 横方向のスクロールで、端を越えた時の伸び・光りの表示（Androidの
/// オーバースクロール表示）を出さない。一対⇄広場の横スワイプ用
/// （2026-11-24追加）。`ClampingScrollPhysics`は動きを止めるだけで、
/// Androidではこの表示が別に出る。縦方向のスクロールには影響しない。
class _NoHorizontalOverscroll extends StatelessWidget {
  const _NoHorizontalOverscroll({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: const _NoHorizontalOverscrollBehavior(),
      child: child,
    );
  }
}

/// `MaterialScrollBehavior`を直接継承すると、アプリ全体の`NoVerticalOverscrollBehavior`が
/// この範囲だけ外れ、縦方向でAndroidの「伸びる」表示（項目の間隔が伸び縮みする）が戻る。
/// 語らい一覧の縦スクロールが上限・下限を越えて見えた原因（2026-12-05）。
class _NoHorizontalOverscrollBehavior extends NoVerticalOverscrollBehavior {
  const _NoHorizontalOverscrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    if (axisDirectionToAxis(details.direction) == Axis.horizontal) {
      return child;
    }
    return super.buildOverscrollIndicator(context, child, details);
  }
}

/// 寄合一覧が有る語らいから、無い語らいへ移った時、前の語らいの寄合一覧だけを残し、左へスライド
/// して消す（[animation]が0→1。nullなら何もしない）。チャット本体は、クリップで隠す
/// （状態は保つ為、木の形は変えない）。
class _RoomPaneExit extends StatelessWidget {
  const _RoomPaneExit({
    required this.animation,
    required this.slotWidth,
    required this.child,
    this.frozenInset,
    this.frozenHeaderZone,
  });

  final Animation<double>? animation;

  /// 収納中の寄合一覧の縦の位置を固定する値（収納中だけ。nullなら今の値のまま）。
  final double? frozenInset;
  final double? frozenHeaderZone;

  /// 寄合一覧と区切り線の幅。
  final double slotWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ghost = animation != null;
    // 木の形を変えない（状態を保つ）為、常に包み、収納中だけ値を固定する。
    final frozen = ghost ? frozenInset : null;
    final inner = _SearchInsetScope(
      inset: frozen ?? _SearchInsetScope.of(context),
      roomHeaderZone: frozen != null
          ? frozenHeaderZone
          : _SearchInsetScope.headerZoneOf(context),
      child: child,
    );
    return AnimatedBuilder(
      animation: animation ?? kAlwaysDismissedAnimation,
      builder: (context, child) {
        final t = roomExitProgress(
          (animation ?? kAlwaysDismissedAnimation).value,
        );
        return IgnorePointer(
          ignoring: ghost,
          child: Transform.translate(
            offset: Offset(-t * slotWidth, 0),
            child: ClipRect(
              clipper: _LeftSlotClipper(ghost ? slotWidth : null),
              child: child,
            ),
          ),
        );
      },
      child: inner,
    );
  }
}

class _LeftSlotClipper extends CustomClipper<Rect> {
  _LeftSlotClipper(this.width);

  final double? width;

  @override
  Rect getClip(Size size) => width == null
      ? Offset.zero & size
      : Rect.fromLTWH(0, 0, width!, size.height);

  @override
  bool shouldReclip(covariant _LeftSlotClipper old) => old.width != width;
}

/// アイコン列の会話アイコンの枠（2026-11-27）。チョークはチョークの輪、紙肌はへこんだ輪。他の
/// スタイルは、アバターそのまま（劇画・版画・ガラスは、アバター自身が枠を持つ。劇画は2026-12-03に、
/// 版画と同じ作りへ揃えた）。
Widget _railAvatarFrame(
  BuildContext context,
  AppUiStyle style, {
  required bool selected,
  required Widget child,
}) {
  final scheme = Theme.of(context).colorScheme;
  Widget inner() => Padding(
    padding: const EdgeInsets.all(4),
    child: FittedBox(child: SizedBox(width: 40, height: 40, child: child)),
  );
  switch (style) {
    case AppUiStyle.chalk:
      return DecoratedBox(
        decoration: ShapeDecoration(
          shape: ChalkShapeBorder(
            borderRadius: BorderRadius.circular(20),
            color: selected ? scheme.onPrimary : scheme.onSurface,
          ),
        ),
        child: inner(),
      );
    case AppUiStyle.kinari:
      return KinariInset(color: scheme.surface, radius: 20, child: inner());
    case AppUiStyle.gekiga:
    case AppUiStyle.flat:
    case AppUiStyle.slant:
    case AppUiStyle.glass:
    case AppUiStyle.block:
      return child;
  }
}

/// アイコン列の小さな札・丸（未読の札・ピン・通話の印、2026-11-27）。[fill]は面の色。劇画は
/// 白黒の枠、チョークはチョークの線、紙肌はへこんだ面（[kinariDepth]で深さ）、版画は太い線。
/// 未読の札などは、内容の飾りなので、揺らぎで行の面を消しても、残す（消すと、数字が背景に溶ける）。
Widget _railMark(
  BuildContext context,
  AppUiStyle style, {
  required Color fill,
  required EdgeInsets padding,
  required Widget child,
  double kinariDepth = 1,
}) => FaceHidden(
  hidden: false,
  child: _railMarkFace(
    context,
    style,
    fill: fill,
    padding: padding,
    kinariDepth: kinariDepth,
    child: child,
  ),
);

Widget _railMarkFace(
  BuildContext context,
  AppUiStyle style, {
  required Color fill,
  required EdgeInsets padding,
  required Widget child,
  double kinariDepth = 1,
}) {
  final scheme = Theme.of(context).colorScheme;
  final pill = BorderRadius.circular(999);
  switch (style) {
    case AppUiStyle.gekiga:
      return Container(
        padding: padding,
        decoration: appBoxDecoration(
          context,
          color: fill,
          borderRadius: pill,
          border: Border.all(
            color: fill == GekigaColors.panel
                ? GekigaColors.onPanel
                : GekigaColors.panel,
            width: 1.5,
          ),
        ),
        child: child,
      );
    case AppUiStyle.chalk:
      return Container(
        padding: padding,
        decoration: ShapeDecoration(
          color: fill,
          shape: ChalkShapeBorder(borderRadius: pill, color: scheme.onSurface),
        ),
        child: child,
      );
    case AppUiStyle.kinari:
      return KinariInset(
        color: fill,
        radius: 999,
        depth: kinariDepth,
        padding: padding,
        child: child,
      );
    case AppUiStyle.block:
      return Container(
        padding: padding,
        decoration: appBoxDecoration(
          context,
          color: fill,
          borderRadius: pill,
          border: Border.all(
            color: BlockTheme.lineColor(Theme.of(context).brightness),
            width: 1.5,
          ),
        ),
        child: child,
      );
    case AppUiStyle.slant:
      return Container(
        padding: padding,
        decoration: slantDecoration(color: fill),
        child: child,
      );
    case AppUiStyle.flat:
    case AppUiStyle.glass:
      return Container(
        padding: padding,
        decoration: appBoxDecoration(context, color: fill, borderRadius: pill),
        child: child,
      );
  }
}
