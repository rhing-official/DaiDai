import '../../theme/backdrop_base.dart';
import '../../theme/block/block_theme.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../widgets/private_mark_icon.dart';
import '../../l10n/board_strings.dart';
import '../../l10n/strings.dart';
import '../../l10n/vocabulary.dart';
import '../../models/app_ui_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/selection_motion_provider.dart';
import '../../theme/gekiga/gekiga_colors.dart';
import '../../widgets/gekiga/gekiga_icon_badge.dart';
import '../../widgets/gekiga/gekiga_panel_box.dart';
import '../../widgets/glass/glass_surface.dart';
import '../../widgets/kinari_surface.dart';
import '../../widgets/flicker_motion.dart' show FlickerFaceBlock;
import '../../widgets/liquid_tile_group.dart';
import '../../widgets/ring_list_scope.dart';
import '../../widgets/unread_badge.dart';
import 'call_presence_mark.dart';
import 'room_list_pane.dart'
    show
        BoardListEntry,
        NoticeListEntry,
        RoomListEntry,
        orderedByIds,
        promptForRoomName;
import '../../widgets/press_drag_menu.dart';
import '../../theme/slant/slant_theme.dart';
import '../../theme/gekiga/gekiga_theme.dart';

/// 狭い画面（縦表示）のチャット画面上部に表示する、寄合の一覧タブバー
/// （2026-08-03追加、2026-09-07に複数行折り返し対応）。広い画面のサイドバー
/// （`RoomListPane`）と同じ役割を果たす。単一モードの会話
/// （`roomsEnabled == false`）では呼び出し側がそもそもこのウィジェットを
/// 使わない。削除・改名はこのバーからは行わず、開いている寄合のハンバーガー
/// メニュー（「寄合を削除」等）から行う（`RoomListPane`と同じ方針）。
///
/// 呼び出し元（`chat_panes.dart`の`_DmChatPaneState`/`_GroupChatPaneState`）
/// は`ChatScreen`とは別に、寄合切替でも作り直されない位置にこのウィジェットを
/// 配置する（2026-09-14変更、詳細は`chat_panes.dart`参照）。以前は
/// `ChatScreen.roomTabBar`パラメータ経由で`ChatScreen`のScaffold.appBarの
/// 一部として組み込んでいたが、`ChatScreen`自体が寄合毎に固有の`key`
/// （roomId込み）を持ち部屋切替のたびに丸ごと作り直される為、指でなぞって
/// 寄合を選ぶドラッグ操作の途中でこのウィジェットの状態（ドラッグ検出）
/// 自体が消滅する問題があった。ステータスバー分の余白は呼び出し元では
/// なくこのウィジェット自身が確保する（`build()`末尾の`SafeArea`参照）。
///
/// 寄合が増えて1行に収まらなくなった場合、横スクロールではなく複数行へ
/// 折り返す（ブラウザのタブのように、ユーザー選択の「多段タブ」方式）。
/// 折り返し後の行数は最大[_maxVisibleRows]行までバーの高さを伸ばし、それを
/// 超える分は固定高さの中に収める（寄合数が際限なく増えてもヘッダーが
/// 無限に伸びないようにする為）。バー自体は直接のスクロール操作には
/// 反応せず（2026-09-11変更）、寄合の選択操作（[_RoomTabBarState
/// ._handleSlideHover]、指を置いた寄合をなぞって選ぶ、横方向に加え縦方向にも
/// 対応。座標が別の寄合に移った瞬間に切り替わる、2026-09-14変更）中に指が
/// 上端/下端の縁に達すると自動でスクロールする形で、隠れた行・「＋」ボタンへの
/// 到達手段を統合している。
///
/// 折り返し後の行数を知るには利用可能幅が要るが、この値は呼び出し元
/// （`chat_panes.dart`、`BuildContext`を持つ）から[maxWidth]・[textScaler]と
/// してコンストラクタ経由で受け取る。
class RoomTabBar extends ConsumerStatefulWidget {
  const RoomTabBar({
    required this.rooms,
    required this.selectedRoomId,
    required this.onSelectRoom,
    required this.maxWidth,
    required this.isGekiga,
    this.textScaler = TextScaler.noScaling,
    this.onCreateRoom,
    this.onPromptCreateRoom,
    this.onPromptCreateNotice,
    this.privateRoomIds = const {},
    this.notices = const [],
    this.selectedNoticeId,
    this.onSelectNotice,
    this.itemOrder = const [],
    this.onCreateBoard,
    this.boards = const [],
    this.selectedBoardId,
    this.onSelectBoard,
    this.conversationId,
    super.key,
  });

  /// 通話中の標を出す会話（一対のdmId・広場のgroupId、2026-11-18）。通話を始めた寄合のタブに出す。
  final String? conversationId;

  final List<RoomListEntry> rooms;
  final String selectedRoomId;
  final void Function(RoomListEntry room) onSelectRoom;

  /// nullなら追加セル自体を出さない（`RoomListPane.onCreateRoom`と同じく、
  /// 権限が無いメンバーには呼び出し側がnullを渡す）。
  final Future<void> Function(String name)? onCreateRoom;

  /// 渡すと、追加で寄合を作る時に、名前だけのダイアログの代わりにこちらを呼ぶ
  /// （内寄合にするか・見られる人を選ぶ、2026-12-02）。
  final Future<void> Function()? onPromptCreateRoom;

  /// お触れを作る（2026-12-02）。非nullなら、「＋」のプルダウンに「お触れ」が出る。
  final Future<void> Function()? onPromptCreateNotice;

  /// 内寄合の寄合id。名前の左端に、鍵を出す（2026-12-02）。
  final Set<String> privateRoomIds;

  /// 談論の後ろに並べるお触れ（2026-12-02追加、寄合の一種ではない独立した機能）。
  final List<NoticeListEntry> notices;
  final String? selectedNoticeId;
  final void Function(NoticeListEntry notice)? onSelectNotice;

  /// 寄合・談論・お触れを、種別をまたいで並べた順（項目id、2026-12-02）。寄合一覧と同じ並びにする。
  final List<String> itemOrder;

  /// 談論を作る（2026-12-02追加）。非nullなら、追加セルで寄合か談論かを選べる
  /// （`RoomListPane.onCreateBoard`と同じ）。
  final Future<void> Function()? onCreateBoard;

  /// 寄合の後ろ、「＋」の前に並べる談論（2026-12-02追加）。タップは[onSelectBoard]。
  /// 選択中の談論は[selectedBoardId]で示す（その間、寄合は選択中にならない）。
  final List<BoardListEntry> boards;
  final String? selectedBoardId;
  final void Function(BoardListEntry board)? onSelectBoard;

  /// バーが使える横幅（呼び出し元の`MediaQuery.sizeOf(context).width`相当）。
  /// 行の折り返し判定にのみ使う。
  final double maxWidth;

  /// アクセシビリティ設定等によるテキスト拡大率（呼び出し元の
  /// `MediaQuery.textScalerOf(context)`）。折り返し判定の幅測定に使う。
  final TextScaler textScaler;

  /// 呼び出し元の`ref.watch(appUiStyleProvider) == AppUiStyle.gekiga`
  /// （2026-09-08追加）。[maxWidth]・[textScaler]と同様にコンストラクタ
  /// 経由で受け取る。劇画は
  /// タブ間隔が[GekigaJointedTileList.gap]（8px）とフラット/ガラスの
  /// [_dividerWidth]（1px）で異なり、`_chunkIntoRows`の折り返し判定を
  /// スタイル毎の実際の間隔に合わせる必要がある為。
  final bool isGekiga;

  static const double _height = 44;
  static const int _maxVisibleRows = 2;
  static const double _cellHPad = 14;
  static const double _cellMinWidth = 64;

  /// 名前の左のアイコンと隙間の幅。
  static const double _iconSlot = 22;
  static const double _dividerWidth = 8;

  /// フラット/ガラス/版画のチップ列の左右の余白（折り返し判定の幅から引く）。
  static const double _chipSidePad = 8;

  /// 折り返し判定専用の測定スタイル（実際の描画には使わない）。選択中セルの
  /// 太字より確実に広めに出るサイズ・太さにすることで、測定結果が実際の
  /// 描画幅を下回らないようにする（万一のずれで行が実際にはみ出すことを防ぐ、
  /// 安全マージン）。
  static const _measureStyle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.bold,
  );

  static double _itemWidth(RoomListEntry? room, TextScaler textScaler) {
    if (room == null) return _cellMinWidth;
    final painter = TextPainter(
      text: TextSpan(text: room.name, style: _measureStyle),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout();
    // 左のアイコン（寄合は吹き出し、談論は看板、2026-12-02）の分を足す。
    return math.max(_cellMinWidth, painter.width + _cellHPad * 2 + _iconSlot);
  }

  /// [rooms]（＋[hasAddCell]なら末尾に「＋」追加セル、`null`で表す）を、
  /// [maxWidth]に収まるよう貪欲法で複数行に分ける。1件だけで[maxWidth]を
  /// 超える長い名前も、分割・削除せずその行に単独で置く（実際の描画側の
  /// セルにも`maxWidth`制約と`Text`の省略表示を持たせて安全策にする）。
  ///
  /// [itemGap]はタブ間に実際に空く間隔（劇画は[GekigaJointedTileList.gap]
  /// ＝8px、フラット/ガラスは[_dividerWidth]＝1px）。以前はここが常に
  /// `_dividerWidth`決め打ちで、劇画の実際の間隔（8px）より狭く見積もって
  /// いた為、タブ数が多いと1行に収まりきらない数を「収まる」と誤判定して
  /// いた（2026-09-08修正）。
  static List<List<RoomListEntry?>> _chunkIntoRows({
    required List<RoomListEntry> rooms,
    required bool hasAddCell,
    required double maxWidth,
    required TextScaler textScaler,
    required double itemGap,
  }) {
    final items = <RoomListEntry?>[...rooms, if (hasAddCell) null];
    final rows = <List<RoomListEntry?>>[[]];
    var currentWidth = 0.0;
    for (final item in items) {
      final bareWidth = _itemWidth(item, textScaler);
      final isFirstInRow = rows.last.isEmpty;
      final addedWidth = isFirstInRow ? bareWidth : bareWidth + itemGap;
      if (!isFirstInRow && currentWidth + addedWidth > maxWidth) {
        rows.add([item]);
        currentWidth = bareWidth;
      } else {
        rows.last.add(item);
        currentWidth += addedWidth;
      }
    }
    return rows;
  }

  double get _itemGap => isGekiga ? GekigaJointedTileList.gap : _dividerWidth;

  @override
  ConsumerState<RoomTabBar> createState() => _RoomTabBarState();
}

class _RoomTabBarState extends ConsumerState<RoomTabBar> {
  final _verticalScrollController = ScrollController();

  /// 表示領域（`totalHeight`分の`SizedBox`）自体の実座標を引くための
  /// `GlobalKey`（2026-09-11追加）。縁でのオートスクロール（[_updateEdgeAutoScroll]
  /// 参照）が、指が上端/下端のどちら寄りかを判定する為に使う。
  final _viewportKey = GlobalKey();

  /// セル毎のRenderBoxを引くための`GlobalKey`（roomId単位でキャッシュ）。
  /// 指でなぞっている間、どのセルの上に指があるかを実座標で判定する為に
  /// 使う（`home_screen.dart`の`_NavChip`ドラッグ選択と同じ手法）。
  final Map<String, GlobalKey> _cellKeys = {};

  GlobalKey _keyFor(String roomId) =>
      _cellKeys.putIfAbsent(roomId, GlobalKey.new);

  /// ドラッグ中に指が乗っている寄合（未確定）。`pushReplacement`は指を
  /// 離した時に1回だけ行い、ドラッグ中はこの値でハイライトだけ追従させる
  /// （2026-08-10変更、詳細は[_handleSlideHover]参照）。
  String? _dragHoverRoomId;

  /// 縁でのオートスクロール中、次のtickでもハイライト判定をやり直すために
  /// 直近の指のグローバル座標を保持する（2026-09-11追加）。指が止まっていても
  /// スクロールで寄合の位置自体が動くため、指の移動イベント無しでも
  /// ハイライトを追従させる必要がある（[_autoScrollTimer]参照）。
  Offset? _lastDragGlobalPosition;

  /// 縁でのオートスクロールが動作中の方向（-1=上端方向／1=下端方向、
  /// nullなら停止中）。方向が変わった時だけタイマーを張り替える
  /// （2026-09-11追加）。
  double? _autoScrollDirection;
  Timer? _autoScrollTimer;

  static const _autoScrollEdgeThreshold = 32.0;
  static const _autoScrollStepPerTick = 6.0;
  static const _autoScrollTickInterval = Duration(milliseconds: 16);

  static const _boardPrefix = 'board:';
  static const _noticePrefix = 'notice:';

  /// 寄合と談論を、同じ型の項目にして並べる（談論の項目idは'board:' + 談論のid、2026-12-02）。
  List<RoomListEntry> get _items => orderedByIds<RoomListEntry>(
    [
      ...widget.rooms,
      for (final b in widget.boards)
        (
          roomId: '$_boardPrefix${b.boardId}',
          name: b.name,
          unreadCount: b.unreadCount,
        ),
      for (final n in widget.notices)
        (
          roomId: '$_noticePrefix${n.noticeId}',
          name: n.name,
          unreadCount: n.unreadCount,
        ),
    ],
    widget.itemOrder,
    (e) => e.roomId,
  );

  bool _isBoardItem(RoomListEntry room) => room.roomId.startsWith(_boardPrefix);

  bool _isNoticeItem(RoomListEntry room) =>
      room.roomId.startsWith(_noticePrefix);

  bool _isPrivateNoticeItem(RoomListEntry room) => widget.notices.any(
    (n) => n.isPrivate && '$_noticePrefix${n.noticeId}' == room.roomId,
  );

  bool _isPrivateBoardItem(RoomListEntry room) => widget.boards.any(
    (b) => b.isPrivate && '$_boardPrefix${b.boardId}' == room.roomId,
  );

  String get _selectedItemId => widget.selectedNoticeId != null
      ? '$_noticePrefix${widget.selectedNoticeId}'
      : widget.selectedBoardId != null
      ? '$_boardPrefix${widget.selectedBoardId}'
      : widget.selectedRoomId;

  String get _effectiveSelectedRoomId => _dragHoverRoomId ?? _selectedItemId;

  /// 項目が選ばれた時。談論は[RoomTabBar.onSelectBoard]、寄合は[RoomTabBar.onSelectRoom]へ。
  void _selectItem(RoomListEntry room) {
    if (_isNoticeItem(room)) {
      final id = room.roomId.substring(_noticePrefix.length);
      final notice = widget.notices.where((n) => n.noticeId == id).firstOrNull;
      if (notice != null) widget.onSelectNotice?.call(notice);
    } else if (_isBoardItem(room)) {
      final id = room.roomId.substring(_boardPrefix.length);
      final board = widget.boards.where((b) => b.boardId == id).firstOrNull;
      if (board != null) widget.onSelectBoard?.call(board);
    } else {
      widget.onSelectRoom(room);
    }
  }

  /// 名前の左に付けるアイコン。寄合は吹き出し、談論は看板。内寄合・内談論は、角に「内」の
  /// 小さな丸を重ねる（幅を取らない）。
  Widget _leadingIcon(RoomListEntry room, Color color) {
    final isBoard = _isBoardItem(room);
    final isNotice = _isNoticeItem(room);
    return PrivateMarkIcon(
      icon: isNotice
          ? Icons.campaign_outlined
          : isBoard
          ? Icons.view_kanban_outlined
          : Icons.chat_bubble_outline,
      size: 16,
      color: color,
      isPrivate: isNotice
          ? _isPrivateNoticeItem(room)
          : isBoard
          ? _isPrivateBoardItem(room)
          : widget.privateRoomIds.contains(room.roomId),
    );
  }

  /// アイコン付きの名前（セルの中身）。
  Widget _labelWithIcon(RoomListEntry room, Color color, TextStyle textStyle) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _leadingIcon(room, color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            room.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textStyle,
          ),
        ),
      ],
    );
  }

  Rect? _rectFor(String roomId) {
    final box = _cellKeys[roomId]?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Rect? get _viewportRect {
    final box = _viewportKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// 未読がある寄合のセルの右上に件数バッジを重ねる。`_itemWidth`の折り返し
  /// 見積りを変えないよう幅は消費せず、`Stack`で重ねるだけにする
  /// （2026-10-04追加）。選択中の寄合は常に既読のため出さない。
  Widget _withUnreadBadge(RoomListEntry room, bool selected, Widget label) {
    final conversationId = _isBoardItem(room) || _isNoticeItem(room)
        ? null
        : widget.conversationId;
    final showUnread = !selected && room.unreadCount > 0;
    if (!showUnread && conversationId == null) return label;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        label,
        // 通話を始めた寄合の左上に、通話中の標（通話中でなければ何も出ない、2026-11-18）。
        if (conversationId != null)
          Positioned(
            top: -10,
            left: -14,
            child: CallPresenceMark(
              conversationId: conversationId,
              roomId: room.roomId,
              color: Colors.black,
              badge: true,
              size: 12,
            ),
          ),
        if (showUnread)
          Positioned(
            top: -10,
            right: -14,
            child: UnreadBadge(count: room.unreadCount),
          ),
      ],
    );
  }

  /// 劇画スタイル用のタブセル。塗り・枠は`GekigaJointedTileList`（呼び出し元）
  /// が`MonochromeBoxPainter`でまとめて描くため、ここでは中身
  /// （選択中=黒文字/未選択=白文字のテキスト）のみを組み立てる
  /// （2026-08-06追加）。
  Widget _gekigaCell(RoomListEntry room, bool selected) {
    final fg = selected ? GekigaColors.panel : gekigaTextColor(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _selectItem(room),
        child: Container(
          // `maxWidth`は行全体の幅ではなく、`_chunkIntoRows`がこのセル分
          // として見積もった幅そのものにする（2026-09-08修正）。以前は
          // バー全体の`widget.maxWidth`を上限にしていた為、見積り用の
          // 固定スタイル（`_measureStyle`）と実際のアンビエントな文字
          // スタイルがずれた場合に実際の描画幅が見積りを超えても何も
          // 防げず、行の合計幅が`maxWidth`を超えて隣接する「＋」ボタンに
          // めり込む不具合があった。
          constraints: BoxConstraints(
            minWidth: RoomTabBar._cellMinWidth,
            maxWidth: RoomTabBar._itemWidth(room, widget.textScaler),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          alignment: Alignment.center,
          child: _withUnreadBadge(
            room,
            selected,
            _labelWithIcon(
              room,
              fg,
              TextStyle(
                color: fg,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// ドラッグ中、逐次呼ぶ（横方向・縦方向どちらのStart・Updateからも、
  /// 2026-09-11に縦方向を追加）。指が乗っている寄合が変わった瞬間に
  /// `widget.onSelectRoom`（実際の切り替え）を呼ぶ（2026-09-14変更、以前は
  /// 指を離した時点で一度だけ行っていた。詳細は[_updateHoverHighlight]
  /// 参照）。各セルの実座標（`GlobalKey`経由）による2D判定の為、複数行に
  /// 折り返っても行をまたいだ判定が出来る（縦方向にドラッグして行を移動する
  /// 場合も同じ判定で追従する）。
  void _handleSlideHover(Offset globalPosition) {
    _lastDragGlobalPosition = globalPosition;
    _updateHoverHighlight(globalPosition);
    _updateEdgeAutoScroll(globalPosition);
  }

  /// 指が乗っている寄合に応じてハイライト・実際の選択を更新する。
  ///
  /// 以前はここでハイライトの追従のみ行い、実際の切り替え
  /// （`widget.onSelectRoom`）は指を離した瞬間に1回だけ行っていた
  /// （[_commitDragSelection]、2026-08-10導入）。これは当時、寄合の
  /// 切り替えが`pushReplacement`で`RoomTabBar`自身を含む画面全体を
  /// 作り直す実装だった為、ドラッグ中に切り替えると、ここまでドラッグを
  /// 検出していたジェスチャー自体が消滅し、以降指を動かしても次の寄合へ
  /// 切り替わらなくなる不具合があった為の回避策だった。
  ///
  /// 2026-09-14、`RoomTabBar`自体を`ChatScreen`の外（`chat_panes.dart`の
  /// `_DmChatPaneState`/`_GroupChatPaneState`側、寄合切替でkeyが変わらず
  /// 生き続ける位置）へ配置するよう構造を変更したことで、寄合を切り替えても
  /// `RoomTabBar`・このドラッグ検出自体は破棄されなくなった。これにより
  /// 上記の回避策が不要になった為、ユーザー要望（指を離すのを待たず、
  /// 座標が別の寄合に移った瞬間に切り替える）通り、ハイライト変更と同時に
  /// 実際の切り替えも即座に行うよう変更した。1回のドラッグで複数の寄合を
  /// 連続してなぞった場合、その都度この場で切り替えが起きる。
  void _updateHoverHighlight(Offset globalPosition) {
    for (final room in _items) {
      final rect = _rectFor(room.roomId);
      if (rect == null || !rect.contains(globalPosition)) continue;
      if (room.roomId != _effectiveSelectedRoomId) {
        setState(() => _dragHoverRoomId = room.roomId);
        if (room.roomId != _selectedItemId) {
          _selectItem(room);
        }
      }
      return;
    }
  }

  /// 指が表示領域の上端/下端の縁（[_autoScrollEdgeThreshold]px以内）に
  /// 達していて、かつその方向にまだスクロール出来る内容があれば、
  /// [_verticalScrollController]を少しずつ動かし続ける（2026-09-11追加）。
  /// バー自体は[NeverScrollableScrollPhysics]で直接のスクロール操作には
  /// 反応しないが、2行を超える寄合・「＋」ボタンには、この「縁に指を置いた
  /// ままにすると自動でスクロールする」操作だけで到達出来るようにする
  /// （2行目の寄合の上から指を下へ動かし続けると隠れた3行目以降へ追従する）。
  void _updateEdgeAutoScroll(Offset globalPosition) {
    final viewport = _viewportRect;
    if (viewport == null ||
        !_verticalScrollController.hasClients ||
        !_verticalScrollController.position.hasContentDimensions) {
      _stopAutoScroll();
      return;
    }
    final localY = globalPosition.dy - viewport.top;
    final position = _verticalScrollController.position;
    double? direction;
    if (localY > viewport.height - _autoScrollEdgeThreshold &&
        position.pixels < position.maxScrollExtent) {
      direction = 1;
    } else if (localY < _autoScrollEdgeThreshold &&
        position.pixels > position.minScrollExtent) {
      direction = -1;
    }
    if (direction == null) {
      _stopAutoScroll();
      return;
    }
    if (_autoScrollDirection == direction) return;
    _stopAutoScroll();
    _autoScrollDirection = direction;
    _autoScrollTimer = Timer.periodic(_autoScrollTickInterval, (_) {
      if (!_verticalScrollController.hasClients) {
        _stopAutoScroll();
        return;
      }
      final position = _verticalScrollController.position;
      final next = (position.pixels + direction! * _autoScrollStepPerTick)
          .clamp(position.minScrollExtent, position.maxScrollExtent);
      if (next == position.pixels) {
        _stopAutoScroll();
        return;
      }
      _verticalScrollController.jumpTo(next);
      final pos = _lastDragGlobalPosition;
      if (pos != null) _updateHoverHighlight(pos);
    });
  }

  void _stopAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
    _autoScrollDirection = null;
  }

  /// 指を離した（又はドラッグがキャンセルされた）時に呼ぶ。実際の切り替え
  /// は[_updateHoverHighlight]でドラッグ中に既に行われているため
  /// （2026-09-14変更）、ここではドラッグ関連の一時状態の後始末のみ行う。
  void _commitDragSelection() {
    _stopAutoScroll();
    _lastDragGlobalPosition = null;
    if (_dragHoverRoomId != null) {
      setState(() => _dragHoverRoomId = null);
    }
  }

  /// 追加セルを押した時（寄合だけ、または談論だけを作れる場合。両方作れる時は、
  /// プルダウン[_addMenu]が選ばせる）。
  Future<void> _createRoom(
    BuildContext context,
    Strings strings,
    Vocabulary vocab,
    bool isGekiga,
    bool isGlass,
  ) async {
    if (widget.onCreateRoom == null && widget.onCreateBoard != null) {
      await widget.onCreateBoard!.call();
      return;
    }
    if (widget.onPromptCreateRoom != null) {
      await widget.onPromptCreateRoom!.call();
      return;
    }
    final name = await promptForRoomName(
      context,
      strings,
      vocab,
      isGekiga,
      isGlass,
      ref.read(boardStringsProvider).nameRequired,
    );
    if (name == null || name.isEmpty) return;
    await widget.onCreateRoom?.call(name);
  }

  bool get _addIsMenu =>
      widget.onCreateRoom != null &&
      (widget.onCreateBoard != null || widget.onPromptCreateNotice != null);

  /// 寄合と談論の両方を作れる時は、追加セルを押したまま（または押して離した後）、プルダウンで
  /// 選ぶ（2026-12-02）。片方だけなら、そのまま[child]。
  Widget _addMenu(
    Widget child,
    Strings strings,
    Vocabulary vocab,
    bool isGekiga,
    bool isGlass,
  ) {
    if (!_addIsMenu) return child;
    return PressDragMenuButton<String>(
      onSelected: (v) => v == 'board'
          ? widget.onCreateBoard!.call()
          : v == 'notice'
          ? widget.onPromptCreateNotice!.call()
          : _createRoom(context, strings, vocab, isGekiga, isGlass),
      items: [
        PressDragMenuItem(
          value: 'room',
          icon: Icons.chat_bubble_outline,
          label: vocab.textChannel,
        ),
        if (widget.onPromptCreateNotice != null)
          PressDragMenuItem(
            value: 'notice',
            icon: Icons.campaign_outlined,
            label: ref.read(boardStringsProvider).noticeName,
          ),
        if (widget.onCreateBoard != null)
          PressDragMenuItem(
            value: 'board',
            icon: Icons.view_kanban_outlined,
            label: vocab.projectBoard,
          ),
      ],
      child: child,
    );
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _verticalScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final vocab = ref.watch(vocabularyProvider);
    final uiStyle = ref.watch(appUiStyleProvider);
    final isGekiga = uiStyle == AppUiStyle.gekiga;
    // 劇画の個別の箱。囲みの時は、他のデザインと同じ大きな箱にまとめる（2026-11-27）。
    final gekigaBoxed = ref.watch(gekigaBoxedListProvider);
    final isGlass = uiStyle == AppUiStyle.glass;
    // 以前はAppBar.bottomとして使われる前提でAppBar自身のIconThemeから色を
    // 引き継いでいたが、`ChatScreen`の外（`chat_panes.dart`）へ配置される
    // ようになった（2026-09-14変更）ため、AppBarの文脈に頼らずこの場で
    // 直接同じ値（劇画は白固定、それ以外はcolorScheme.onSurface）を計算する。
    final foregroundColor = isGekiga
        ? Colors.white
        : Theme.of(context).colorScheme.onSurface;
    final borderColor = foregroundColor.withValues(alpha: 0.35);

    final rows = RoomTabBar._chunkIntoRows(
      rooms: _items,
      hasAddCell: widget.onCreateRoom != null || widget.onCreateBoard != null,
      maxWidth: gekigaBoxed
          ? widget.maxWidth
          : widget.maxWidth - RoomTabBar._chipSidePad * 2,
      textScaler: widget.textScaler,
      itemGap: widget._itemGap,
    );
    final visibleRows = rows.length.clamp(1, RoomTabBar._maxVisibleRows);
    // 行間の区切り（`isGekiga`はSizedBox(height:8)、それ以外はDivider(height:1)、
    // 下記参照）の分を含めないと、劇画UIで2行目が実際のコンテンツ高さより
    // 低くなり途切れて見える不具合があった（2026-09-11修正）。
    final totalHeight =
        visibleRows * RoomTabBar._height + (visibleRows - 1) * widget._itemGap;

    // フラット/ガラス/版画共通のチップ状のセル（2026-11-15、区切り線で仕切る平らな
    // 見た目から、他の画面のナビチップ・項目と同じ角丸の箱へ変更）。`room`がnullなら
    // 末尾の「＋」追加セル。
    //
    // 選択の動き（2026-11-27）: 選ばれた見た目（[selected]）は、[LiquidTile]が動きに合わせて
    // 渡す（液体・描き・滑りは、選ばれた版と選ばれていない版を重ねて描くため、この関数は
    // 同じ寄合で2回呼ばれることがある。鍵（GlobalKey）は、ここでは付けない）。囲みの時は、
    // 並びが大きなブロックと枠を描くので、セルは塗らない。
    Widget cellBody(BuildContext ctx, RoomListEntry? room, bool selected) {
      final isAdd = room == null;
      final scheme = Theme.of(ctx).colorScheme;
      final ringed = RingListScope.styleOf(ctx) != null;
      final isBlock = !ringed && isBlockTheme(ctx);
      final isKinari = !ringed && uiStyle == AppUiStyle.kinari;
      final cellMaxWidth = isAdd
          ? RoomTabBar._cellMinWidth
          : RoomTabBar._itemWidth(room, widget.textScaler);
      // 版画・フラットの選択中は、アクセントの塗りに onPrimary。ガラスは背景の塗りだけで
      // 選択を表し、文字色は変えない（寄合一覧[RoomListPane]と同じ）。
      // 囲みの時は、選択中のセルの背面を、並びが塗り潰す（[RingOnPrimary]の中）。その時も、塗りの
      // 反対色にする（ガラスは変えない。`RingOnPrimary`が付くのは、ガラス以外）。
      final ringOn = RingOnPrimary.activeColor(ctx);
      final onAccent = selected && !ringed;
      final fg = ringOn ?? (onAccent ? scheme.onPrimary : foregroundColor);
      final label = isAdd
          ? Icon(Icons.add, size: 20, color: fg)
          : _withUnreadBadge(
              room,
              selected,
              _labelWithIcon(
                room,
                fg,
                TextStyle(
                  color: fg,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            );
      final inner = InkWell(
        customBorder: appInkShape(context, BorderRadius.circular(12)),
        borderRadius: BorderRadius.circular(12),
        // 両方作れる時は、押下をプルダウン（Listener）が受ける。
        onTap: isAdd
            ? (_addIsMenu
                  ? () {}
                  : () => _createRoom(context, strings, vocab, false, isGlass))
            : () => _selectItem(room),
        child: Container(
          height: 36,
          constraints: BoxConstraints(
            minWidth: RoomTabBar._cellMinWidth,
            maxWidth: cellMaxWidth,
          ),
          padding: const EdgeInsets.symmetric(horizontal: RoomTabBar._cellHPad),
          alignment: Alignment.center,
          child: label,
        ),
      );
      final Widget chipInner = isAdd
          ? _addMenu(inner, strings, vocab, false, isGlass)
          : inner;
      final Widget chip;
      if (ringed) {
        chip = Material(type: MaterialType.transparency, child: chipInner);
      } else if (isKinari) {
        // 紙肌: 選択中はアクセントカラーのへこんだ面、他は紙のへこんだ面。
        chip = KinariTileFrame(
          selected: selected,
          child: Material(type: MaterialType.transparency, child: chipInner),
        );
      } else if (isBlock) {
        chip = blockMaterialBox(
          ctx,
          color: selected
              ? scheme.primary
              : (Theme.of(ctx).brightness == Brightness.light
                    ? Colors.white
                    : scheme.surface),
          child: Material(type: MaterialType.transparency, child: chipInner),
        );
      } else if (isGlass) {
        chip = GlassSurface(
          variant: GlassVariant.card,
          borderRadius: BorderRadius.circular(12),
          accentColorOverride: selected ? scheme.primary : null,
          child: Material(
            color: selected
                ? scheme.primary.withValues(alpha: 0.45)
                : Colors.transparent,
            child: chipInner,
          ),
        );
      } else {
        chip = Material(
          color: selected
              ? scheme.primary
              : scheme.onSurface.withValues(alpha: 0.08),
          shape: appRoundShape(context, BorderRadius.circular(12)),
          clipBehavior: Clip.antiAlias,
          child: chipInner,
        );
      }
      // 版画の硬い影が右・下へはみ出す分、余白を多めに取る。
      return Padding(
        padding: isBlock
            ? const EdgeInsets.fromLTRB(0, 3, 3, 5)
            : const EdgeInsets.symmetric(vertical: 4),
        child: chip,
      );
    }

    // 寄合の通し番号（折り返した行をまたぐ並び順）。選択の動きが、この番号で動く。
    final indexOfRoom = <String, int>{
      for (final (i, r) in _items.indexed) r.roomId: i,
    };
    final selectedIndex = indexOfRoom[_effectiveSelectedRoomId];

    Widget flatCell(RoomListEntry? room) {
      if (room == null) {
        // 「＋」は、選択の動きを受けない独立した箱。揺らぎの間は、行と同じく、面を描かない（2026-12-13）。
        return FlickerFaceBlock(
          child: Builder(builder: (ctx) => cellBody(ctx, null, false)),
        );
      }
      return KeyedSubtree(
        key: _keyFor(room.roomId),
        child: LiquidTile(
          index: indexOfRoom[room.roomId] ?? 0,
          builder: (ctx, sel) => cellBody(ctx, room, sel),
        ),
      );
    }

    // 囲みの時は、全ての寄合を1つの大きなブロックにまとめる（劇画も、囲みの時は同じ）。
    // ブロックの左右の余白は、行ではなく外側で取る。
    final ringBlock = ref.watch(navBandMergedProvider) && !gekigaBoxed;

    Widget buildRow(List<RoomListEntry?> row) {
      // 「＋」は`_chunkIntoRows`の構成上、必ず全体の最後の要素＝最後の行の
      // 末尾にしか現れない。フラット/ガラス・劇画のいずれも、寄合chip群を
      // `Flexible`で包み「＋」をその外（`VerticalDivider`を挟んだ固定スロット）
      // に置くことで、行のRowが画面幅いっぱいに広がる分だけ「＋」が常にバー
      // 右端（画面端）に固定される（2026-09-15修正。2026-09-11に一度
      // `Flexible`を追加したが、フラット/ガラス側は内側の`Row`が
      // `mainAxisSize: MainAxisSize.min`のままでchip群の実幅にしか
      // 広がらず、`Flexible`が縮んで良い（`FlexFit.loose`）ため実際には
      // 固定されていなかった。劇画側と同じく`Center`で包み、境界のある
      // 幅制約下では自分に割り当てられた領域いっぱいに広がるという
      // `Center`の性質を利用することで、chip数・寄合名の長さに関わらず
      // 「＋」の座標を劇画と揃えた）。
      final realRooms = row.whereType<RoomListEntry>().toList();
      final hasAdd = row.isNotEmpty && row.last == null;
      if (gekigaBoxed) {
        // 「＋」は劇画でも他の一覧と共通の`GekigaIconBadge`を使う、
        // ジョイント枠の外の独立したセルのまま維持する（追加セルの並びが
        // 変わっても既存の見た目を保つため）。
        return SizedBox(
          height: RoomTabBar._height,
          child: Row(
            children: [
              Flexible(
                child: Center(
                  child: GekigaJointedTileList(
                    axis: Axis.horizontal,
                    seeds: [for (final room in realRooms) room.roomId.hashCode],
                    selectedFlags: [
                      for (final room in realRooms)
                        room.roomId == _effectiveSelectedRoomId,
                    ],
                    children: [
                      for (final room in realRooms)
                        // 外側の`ValueKey`は、接合リストが子のキーを引き継いで包む為
                        // （`GlobalKey`をそのまま渡すと、同じ鍵が2つの部品に付いてしまう）。
                        KeyedSubtree(
                          key: ValueKey(room.roomId),
                          child: KeyedSubtree(
                            key: _keyFor(room.roomId),
                            child: LiquidTile(
                              index: indexOfRoom[room.roomId] ?? 0,
                              builder: (ctx, sel) => _gekigaCell(room, sel),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (hasAdd) ...[
                VerticalDivider(width: 1, color: borderColor),
                _addMenu(
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _addIsMenu
                          ? () {}
                          : () => _createRoom(
                              context,
                              strings,
                              vocab,
                              true,
                              false,
                            ),
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: RoomTabBar._cellMinWidth,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        // 揺らぎの間は、劇画の黒い面を描かず、記号だけにする（2026-12-13）。
                        child: ref.watch(selectionFlickerProvider)
                            ? Icon(
                                Icons.add,
                                size: 17,
                                color: gekigaTextColor(context),
                              )
                            : const GekigaIconBadge(icon: Icons.add, size: 28),
                      ),
                    ),
                  ),
                  strings,
                  vocab,
                  true,
                  false,
                ),
              ],
            ],
          ),
        );
      }
      return SizedBox(
        height: RoomTabBar._height,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: ringBlock ? 0 : RoomTabBar._chipSidePad,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: Center(
                  // 万一chip群の合計幅が見積りを超えても、はみ出しが「＋」ボタン
                  // 側に影響しないようクリップする（2026-09-08追加の安全策、
                  // 劇画側のクリップと同じ狙い。2026-09-11、「＋」を含む行全体
                  // ではなくchip群側だけをクリップする構成に変更）。
                  child: ClipRect(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < realRooms.length; i++) ...[
                          if (i > 0)
                            const SizedBox(width: RoomTabBar._dividerWidth),
                          flatCell(realRooms[i]),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              if (hasAdd) ...[
                const SizedBox(width: RoomTabBar._dividerWidth),
                flatCell(null),
              ],
            ],
          ),
        ),
      );
    }

    Widget content = SizedBox(
      key: _viewportKey,
      height: totalHeight,
      child: SingleChildScrollView(
        controller: _verticalScrollController,
        // 直接のスクロール操作には反応しない（2026-09-11変更）。2行を超える
        // 寄合・「＋」ボタンには、[_updateEdgeAutoScroll]による「縁に指を
        // 置いたままにすると自動でスクロールする」操作だけで到達させる方針
        // にした為、独立したスクロールジェスチャーは不要になった
        // （`_verticalScrollController`自体は残し、そちらからの
        // `jumpTo`/`animateTo`でのみ動かす）。
        physics: const NeverScrollableScrollPhysics(),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: ringBlock ? RoomTabBar._chipSidePad : 0,
          ),
          child: LiquidTileGroup(
            itemCount: _items.length,
            selectedIndex: selectedIndex,
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  // 行間の区切り幅は`_itemGap`（本来は横方向のセル間隔用）と同じ値
                  // （劇画8px／それ以外1px）を流用する。`totalHeight`の計算にも
                  // この値を使っており、ずれると劇画UIで2行目が途切れる不具合に
                  // なる（2026-09-11修正）。
                  if (i > 0) SizedBox(height: widget._itemGap),
                  buildRow(rows[i]),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    // 横方向のドラッグ（既存）・縦方向のドラッグ（2026-09-11追加）の両方で
    // 寄合の選択が追従する。縦方向は複数行に折り返った時に行をまたいで
    // 選択する為の操作で、指が表示領域の縁に達すると[_updateEdgeAutoScroll]
    // が自動でスクロールし、2行を超える寄合・「＋」ボタンにも到達出来る。
    content = GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (details) =>
          _handleSlideHover(details.globalPosition),
      onHorizontalDragUpdate: (details) =>
          _handleSlideHover(details.globalPosition),
      onHorizontalDragEnd: (_) => _commitDragSelection(),
      onHorizontalDragCancel: _commitDragSelection,
      onVerticalDragStart: (details) =>
          _handleSlideHover(details.globalPosition),
      onVerticalDragUpdate: (details) =>
          _handleSlideHover(details.globalPosition),
      onVerticalDragEnd: (_) => _commitDragSelection(),
      onVerticalDragCancel: _commitDragSelection,
      child: content,
    );

    // ステータスバー分の余白は、以前は呼び出し元（`ChatScreen`のScaffold.
    // appBar、Scaffoldが`preferredSize.height`にtopPadding分の余白を自動で
    // 上乗せする仕組み）が担っていたが、`RoomTabBar`が`ChatScreen`の外
    // （呼び出し元の`chat_panes.dart`）へ退避したのに伴い（2026-09-14変更、
    // 詳細は`chat_panes.dart`参照）、ここで自前に確保する。塗り（背景色・
    // ぼかし）が不透明・不透明に近い方針（直後のコメント参照）の為、
    // `SafeArea`は塗りの外ではなく内側に置き、余白部分にも同じ背景が
    // 続くようにする（`SafeArea`を外側に置くと、余白部分だけ背景の塗りが
    // 無く後ろが透けて見えてしまう）。
    final bar = isGlass
        ? GlassSurface(
            variant: GlassVariant.chrome,
            borderRadius: BorderRadius.zero,
            enableEdgeStroke: false,
            child: SafeArea(
              bottom: false,
              child: SizedBox(height: totalHeight, child: content),
            ),
          )
        : Container(
            // 2026-08-30、チャット画面のScaffold.extendBodyBehindAppBarが全
            // スタイル共通でtrueになったのに合わせ、明示的に不透明背景を指定
            // する（以前はextendBodyBehindAppBar=falseだったため指定が無くても
            // 不透明に見えていた。ここは寄合切り替えタブの為、今回の「上部の
            // アイコン行の背景を消す」変更の対象外として現状の見た目を保つ）。
            decoration: BoxDecoration(
              color: Theme.of(context).opaqueScaffoldBackground,
              // 版画は、上端の横線を引かない（2026-11-27、ユーザー指示）。チョークは
              // 従来どおり。
              border: Theme.of(context).extension<BlockThemeMarker>() != null
                  ? null
                  : Border(top: BorderSide(color: borderColor)),
            ),
            child: SafeArea(
              bottom: false,
              child: SizedBox(height: totalHeight, child: content),
            ),
          );

    // `RoomTabBar`は`ChatScreen`のScaffold（＝Material）の外に配置される
    // ようになった（2026-09-14変更、`chat_panes.dart`参照）ため、祖先に
    // Materialが無いと`Text`の`DefaultTextStyle`がFlutter既定の
    // フォールバック（fontSize:48等）にフォールバックしてしまい、モバイルの
    // フラット/ガラスUIで文字が異常に巨大化する不具合があった
    // （2026-09-14発覚・修正）。劇画UIは各セルを個別に`Material`で包んで
    // いたため影響が無かった。見た目に影響しない`MaterialType.transparency`
    // でバー全体を包み、`DefaultTextStyle`を通常の`bodyMedium`に戻す。
    return Material(type: MaterialType.transparency, child: bar);
  }
}
