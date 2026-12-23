import '../../theme/slant/slant_theme.dart';
import 'dart:async';
import '../../widgets/kinari_surface.dart';
import 'call_presence_mark.dart';
import '../../widgets/liquid_tile_group.dart';
import '../../providers/selection_motion_provider.dart';
import '../../widgets/ring_list_scope.dart';
import '../../widgets/pick_zone.dart';
import '../../widgets/press_drag_menu.dart';
import '../../theme/backdrop_base.dart';
import '../../theme/block/block_theme.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../widgets/private_mark_icon.dart';
import '../../l10n/board_strings.dart';
import '../../l10n/strings.dart';
import '../../l10n/vocabulary.dart';
import '../../models/app_ui_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../theme/gekiga/gekiga_colors.dart';
import '../../widgets/gekiga/gekiga_panel_box.dart';
import '../../widgets/gekiga/gekiga_text_field.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../widgets/glass/glass_surface.dart';
import '../../widgets/unread_badge.dart';
import 'talks_header_metrics.dart';
import '../../widgets/dialog_keyboard_shortcuts.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/clearable_text_field.dart';
import '../../widgets/vertical_edge_fade.dart';
import '../../theme/gekiga/gekiga_theme.dart';

/// 寄合（テキストチャンネル）1件分の一覧表示用の軽量データ。
/// 広場の`Room`・一対の`DmRoom`どちらもこの形にマッピングして渡す。
typedef RoomListEntry = ({String roomId, String name, int unreadCount});

/// 談論（プロジェクトボード）1件分の一覧表示用の軽量データ（2026-12-02）。寄合の下に並べる。
typedef BoardListEntry = ({
  String boardId,
  String name,
  bool isPrivate,
  int unreadCount,
});

/// 寄合の下に並べるお触れ（2026-12-02追加）。
typedef NoticeListEntry = ({
  String noticeId,
  String name,
  bool isPrivate,
  int unreadCount,
});

/// [items]を[order]（idの並び）に従って並べる。[order]に無い項目は、元の順で末尾に付ける。
/// [order]にあって[items]に無いidは無視する（談論の並び順、2026-12-02）。
List<T> orderedByIds<T>(
  List<T> items,
  List<String> order,
  String Function(T item) idOf,
) {
  final byId = {for (final i in items) idOf(i): i};
  final ordered = [
    for (final id in order)
      if (byId.containsKey(id)) byId[id]!,
  ];
  final seen = ordered.map(idOf).toSet();
  ordered.addAll(items.where((i) => !seen.contains(idOf(i))));
  return ordered;
}

/// 一覧の中で、談論の項目を寄合と見分けるための、項目idの接頭辞。
const _kBoardItemPrefix = 'board:';
const _kNoticeItemPrefix = 'notice:';

/// 友達一覧・広場一覧のサイドバーの右隣に表示する、選択中の会話の寄合
/// （テキストチャンネル）一覧サイドバー。広場・一対どちらでも使えるよう
/// データ・操作を全てコールバック注入で受け取る汎用設計にしている
/// （`ChatScreen`が会話種別に依存しない設計を踏襲）。
///
/// 追加は確認無しで（名前を入力するダイアログのみで）即座に作成出来る。
/// [onCreateRoom]がnullの場合、追加ボタン自体を出さない（広場で長・
/// モデレーターでないメンバーには出さない、等の権限制御は呼び出し側が
/// コールバックのnull/非nullで表現する）。
///
/// 削除はこのサイドバーからは行わない（旧: ごみ箱アイコン）。開いている
/// 寄合のハンバーガーメニュー「寄合を削除」から行う（2026-07-30変更、
/// `chat_panes.dart`の`_DmMenuButton`/`_GroupMenuButton`参照）。
///
/// [rooms]はStreamではなく解決済みの値で受け取る（以前はここで独自に
/// `Stream`を購読していたが、呼び出し側（`TalksTab`）が上位の会話一覧
/// 更新のたびにこのウィジェットを再構築し、その都度`roomsStream`に新しい
/// `Stream`インスタンスが渡ることで`StreamBuilder`が毎回購読し直され、
/// 寄合が一覧に定着して表示されない不具合があった。呼び出し側で1箇所だけ
/// 購読して得た最新値をそのまま渡す形にすることで解消した）。
class RoomListPane extends ConsumerStatefulWidget {
  const RoomListPane({
    required this.conversationName,
    required this.rooms,
    required this.selectedRoomId,
    required this.onSelectRoom,
    this.onCreateRoom,
    this.onPromptCreateRoom,
    this.onPromptCreateNotice,
    this.privateRoomIds = const {},
    this.notices = const [],
    this.selectedNoticeId,
    this.onSelectNotice,
    this.onCreateBoard,
    this.boards = const [],
    this.selectedBoardId,
    this.onSelectBoard,
    this.onOpenConversationSettings,
    this.itemOrder = const [],
    this.onReorderItems,
    this.headerZoneHeight,
    this.listTopPadding = 12,
    this.conversationId,
    super.key,
  });

  /// このペインが今表示している会話（広場名、又は一対の相手の呼び名/
  /// Rhing Seed）。ヘッダーに表示する（以前は用語「寄合」の固定文言だったが、
  /// どの会話の寄合一覧を見ているか分かりにくいとの指摘を受けて変更）。
  final String conversationName;

  /// 通話中の標を出す会話（一対のdmId・広場のgroupId、2026-11-17）。nullなら出さない。
  final String? conversationId;

  final List<RoomListEntry> rooms;
  final String? selectedRoomId;

  /// タップされた寄合そのもの（名前込み）を渡す。呼び出し側が名前を
  /// 再取得しなくても良いようにする為。
  final void Function(RoomListEntry room) onSelectRoom;
  final Future<void> Function(String name)? onCreateRoom;

  /// 渡すと、「＋」から寄合を作る時に、名前だけのダイアログの代わりにこちらを呼ぶ
  /// （内寄合にするか・見られる人を選ぶダイアログ、2026-12-02）。[onCreateRoom]は、
  /// 作成できる権限があるかの判定に使うため、引き続き渡す。
  final Future<void> Function()? onPromptCreateRoom;

  /// お触れを作る（2026-12-02）。非nullなら、「＋」のプルダウンに「お触れ」が出る。
  final Future<void> Function()? onPromptCreateNotice;

  /// 内寄合の寄合id。名前の左に、左端の鍵を出す（2026-12-02）。
  final Set<String> privateRoomIds;

  /// 寄合・談論の後ろに並べるお触れ（2026-12-02追加、寄合の一種ではない独立した機能）。
  /// 選択中は[selectedNoticeId]で示し、その間は寄合・談論を選択中にしない。
  final List<NoticeListEntry> notices;
  final String? selectedNoticeId;
  final void Function(NoticeListEntry notice)? onSelectNotice;

  /// 談論を作る（2026-12-02追加）。非nullなら、「＋」で寄合か談論かを選べる。名前などの入力は
  /// 呼び出し側（談論の作成フォーム）が行う。広場で`manageBoards`権限を持たないメンバーには
  /// 渡さない。[onCreateRoom]がnullでもこちらが非nullなら「＋」を出し、押すと談論を作る。
  final Future<void> Function()? onCreateBoard;

  /// 寄合の下に並べる談論（2026-12-02追加）。タップは[onSelectBoard]。選択中の談論は
  /// [selectedBoardId]で示し、その間は寄合を選択中にしない（呼び出し側が[selectedRoomId]を
  /// nullにする）。並べ替えの対象ではない。
  final List<BoardListEntry> boards;
  final String? selectedBoardId;
  final void Function(BoardListEntry board)? onSelectBoard;

  /// 「広場自体の設定」/「一対の設定」を開く（サイドバーの歯車アイコン、
  /// 2026-07-28追加、2026-09-13に一対にも配線）。広場は長・モデレーターにのみ
  /// 渡す。nullなら歯車アイコン自体を出さない。
  final VoidCallback? onOpenConversationSettings;

  /// 一覧の並び順（項目idの並び、2026-12-02）。寄合・談論・お触れは、種別をまたいで1本の
  /// 一覧に並べる。項目idは、寄合はそのid、談論は`board:`＋id、お触れは`notice:`＋id。
  /// 無い項目は、寄合・談論・お触れの順で末尾に付く。
  final List<String> itemOrder;

  /// 並べ替え（ブロック左端のハンドルをドラッグ、2026-09-08追加、2026-12-02に種別をまたぐ
  /// 1本の一覧へ変更）。並べ替え後の項目idの並びを渡す。nullなら並べ替え機能自体を出さない
  /// （広場で、寄合・談論・お触れのどの管理権限も持たないメンバーには渡さない）。
  final Future<void> Function(List<String> itemIds)? onReorderItems;

  /// ヘッダー（会話名・設定・＋の行）の領域の高さを固定する（2026-11-09）。
  /// 語らい一覧の項目と寄合一覧の項目の上端を揃える為、横画面で検索欄を長く
  /// している間だけ渡す。非nullなら中身を縦中央に置く。nullなら従来どおり。
  final double? headerZoneHeight;

  /// 区切り線と最初の項目の間の余白。見出し領域を高くして区切り線を下げた分、
  /// ここを詰めて、項目の上端の位置を変えない（2026-11-09）。
  final double listTopPadding;

  @override
  ConsumerState<RoomListPane> createState() => _RoomListPaneState();
}

class _RoomListPaneState extends ConsumerState<RoomListPane> {
  /// ドラッグ中・保存の往復中も体感が即応するよう、[widget.rooms]から
  /// 同期したローカルの並びを保持する（`GroupRolePriorityDialog`と異なり
  /// 保存ボタンは無く、並べ替えのたびに逐次[RoomListPane.onReorderItems]で
  /// 保存する為）。id集合が変わらない限りは外部からの再構築で並びを
  /// 巻き戻さない（自分の並べ替えがFirestoreを経由して戻ってきただけの
  /// 場合と、他のメンバーが同時に並べ替えた場合を区別出来ない為、後者は
  /// 次にid集合が変わるタイミング＝寄合の追加・削除時まで反映が遅れる
  /// 既知の制約として許容する）。
  late List<RoomListEntry> _rooms = List.of(widget.rooms);
  late List<BoardListEntry> _boards = List.of(widget.boards);
  late List<NoticeListEntry> _notices = List.of(widget.notices);

  /// 並び順のローカルの写し（項目id）。自分の並べ替えが保存を経由して戻ってきても巻き戻さない為、
  /// 項目の増減があるまでは、外からの値で上書きしない。
  late List<String> _order = List.of(widget.itemOrder);

  /// 並べ替えの直後、選択の動きを止めている間はtrue。
  bool _suppressSelectionMotion = false;
  Timer? _motionTimer;

  @override
  void dispose() {
    _motionTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant RoomListPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    final currentIds = _rooms.map((r) => r.roomId).toSet();
    final incomingIds = widget.rooms.map((r) => r.roomId).toSet();
    var itemsChanged = false;
    if (!setEquals(currentIds, incomingIds)) {
      itemsChanged = true;
      _rooms = List.of(widget.rooms);
    } else {
      // 並びはそのまま、名前・未読数など中身は最新に差し替える（以前は並びと一緒に
      // 古い値も残り、寄合名の変更が再読込まで反映されなかった、2026-11-11）。
      final latest = {for (final r in widget.rooms) r.roomId: r};
      _rooms = [for (final r in _rooms) latest[r.roomId]!];
    }
    // 談論も同じ。並びは、ドラッグ中の見た目を保ち、増減・名前の変更は反映する（2026-12-02）。
    final boardIds = _boards.map((b) => b.boardId).toSet();
    final incomingBoardIds = widget.boards.map((b) => b.boardId).toSet();
    if (!setEquals(boardIds, incomingBoardIds)) {
      itemsChanged = true;
      _boards = List.of(widget.boards);
    } else {
      final latest = {for (final b in widget.boards) b.boardId: b};
      _boards = [for (final b in _boards) latest[b.boardId]!];
    }
    // お触れも同じ（2026-12-02）。
    final noticeIds = _notices.map((n) => n.noticeId).toSet();
    final incomingNoticeIds = widget.notices.map((n) => n.noticeId).toSet();
    if (!setEquals(noticeIds, incomingNoticeIds)) {
      itemsChanged = true;
      _notices = List.of(widget.notices);
    } else {
      final latest = {for (final n in widget.notices) n.noticeId: n};
      _notices = [for (final n in _notices) latest[n.noticeId]!];
    }
    if (itemsChanged) _order = List.of(widget.itemOrder);
  }

  Future<void> _createRoom(
    BuildContext context,
    Strings strings,
    Vocabulary vocab,
    bool isGekiga,
    bool isGlass,
  ) async {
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

  /// 寄合・談論・お触れは1本の並べ替え一覧に入っていて、種別をまたいで動かせる（2026-12-02）。
  void _handleReorder(int index, int newIndex, List<String> currentIds) {
    if (index < 0 || index >= currentIds.length) return;
    final ids = List.of(currentIds);
    final moved = ids.removeAt(index);
    ids.insert(newIndex.clamp(0, ids.length), moved);
    // 並べ替えで選択中の項目の位置が変わっても、選択の動きは働かせない（2026-12-02）。
    // 位置の測り直しが済むまでの、短い間だけ止める。
    _suppressSelectionMotion = true;
    _motionTimer?.cancel();
    _motionTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _suppressSelectionMotion = false);
    });
    setState(() => _order = ids);
    widget.onReorderItems?.call(ids);
  }

  /// ドラッグ中の「浮いている」演出（2026-09-26追加）。`ReorderableListView`
  /// は`proxyDecorator`未指定だとFlutter既定の`Material.elevation`アニメ
  /// （＝影の描画）を使うが、CLAUDE.mdの「影を一切使わない」方針に反するため
  /// 独自実装で置き換える。Flat/Glassは`GlassSurface`の縁ストローク
  /// （`_GlassEdgePainter`）と同じ意匠のアクセントカラーの縁取りを、劇画は
  /// ジグザグの手描き枠との衝突を避けて僅かな傾きを使い分ける。共通で
  /// 僅かなスケールアップ・不透明度低下も加え、影なしで「持ち上げられて
  /// いる」感を出す。
  Widget _dragLiftDecorator(
    Widget child,
    int index,
    Animation<double> animation,
    ColorScheme colorScheme,
    bool isGekiga, {
    bool showOutline = true,
  }) {
    // `proxyDecorator`が返すウィジェットはOverlayに差し込まれて描画される
    // ため、フラットUIの`ListTile`（Scaffold周囲のMaterialに暗黙で頼っている）
    // がMaterial祖先を見失い「No Material widget found」でクラッシュする
    // （2026-09-26発覚、フラットUIのみ再現。ガラスUIは`buildRoomTile`が自前で
    // `Material`を内包済み、劇画UIは`ListTile`自体を使わないため無関係だった）。
    // 見た目には影響しない`MaterialType.transparency`でMaterial祖先を用意する。
    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final t = animation.value;
          Widget result = Transform.scale(scale: 1.0 + 0.04 * t, child: child);

          // 版画UIは、項目の箱が行の幅より狭く、行全体を囲む縁取りが箱の右に飛び出して
          // 邪魔になるため縁取りを付けない（[showOutline]、2026-11-09、ユーザー指示）。
          if (!isGekiga && showOutline) {
            result = DecoratedBox(
              decoration: appBoxDecoration(
                context,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colorScheme.primary.withValues(alpha: 0.7 * t),
                  width: 1.4,
                ),
              ),
              child: result,
            );
          }
          // 持ち上げた時の傾きは、劇画・フラット・ガラスで共通（2026-11-05、フラット・
          // ガラスにも追加）。縁取りごと傾ける。
          result = Transform.rotate(angle: 0.02 * t, child: result);

          // 劇画の黒い箱（非選択）は塗りが濃く、わずかな不透明度低下では後ろが透けて
          // 見えなかった為、劇画は大きく下げる（2026-11-05）。
          return Opacity(
            opacity: 1.0 - (isGekiga ? 0.05 : 0.06) * t,
            child: result,
          );
        },
        child: child,
      ),
    );
  }

  /// 囲みの時の、並べ替えで持ち上げた項目の見た目（2026-11-26）。囲みの項目は、箱も塗りも持たない
  /// ので、持ち上げると文字だけが浮いてしまう。そこで、ペインの面の色で塗り、少しだけ拡大する。
  /// 枠は付けない（非選択の項目に、アクセントカラーの枠が出てしまうため）。傾けない（チョークの手描きの線と衝突する）。項目は、囲みの範囲の外
  /// （Overlay）で描かれるため、範囲を付け直す。
  Widget _ringDragDecorator(
    Widget child,
    Animation<double> animation,
    ColorScheme colorScheme,
    AppUiStyle style,
  ) {
    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final t = Curves.easeOut.transform(animation.value);
          return Transform.scale(
            scale: 1.0 + 0.03 * t,
            child: DecoratedBox(
              decoration: appBoxDecoration(
                context,
                // 劇画は、一覧の箱と同じ黒。
                color: style == AppUiStyle.gekiga
                    ? GekigaColors.panel
                    : colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              // 枠は付けない。選択中の項目には、項目自身の枠が付く。
              child: RingListBlock(withBackground: false, child: child),
            ),
          );
        },
      ),
    );
  }

  /// 寄合の名前。収まらない時は、標準の折り返しで最大3行まで出し、超えたら省略記号にする。
  Widget _roomNameText(String name) =>
      Text(name, maxLines: 3, overflow: TextOverflow.ellipsis);

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final vocab = ref.watch(vocabularyProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final uiStyle = ref.watch(appUiStyleProvider);
    final isGekiga = uiStyle == AppUiStyle.gekiga;
    // 劇画の個別の箱。囲みの時は、他のデザインと同じ大きな箱にまとめる（2026-11-27）。
    final gekigaBoxed = ref.watch(gekigaBoxedListProvider);
    final isGlass = uiStyle == AppUiStyle.glass;

    // 寄合のブロックの右端: 通話を始めた寄合なら通話中の標、未読があれば件数（2026-11-18）。
    // [onAccent]は、行がアクセントカラーで塗られているか。件数の配色を入れ替える。
    Widget? trailingOf(RoomListEntry room, Color fg, {required bool onAccent}) {
      // お触れには、通話の標は出さず、未読の件数だけ出す（2026-12-02）。
      // 談論にも、通話の標は出さず、未読の件数だけ出す（2026-12-10）。
      final isNotice =
          room.roomId.startsWith(_kNoticeItemPrefix) ||
          room.roomId.startsWith(_kBoardItemPrefix);
      final conversationId = isNotice ? null : widget.conversationId;
      final unread = room.unreadCount > 0;
      if (conversationId == null && !unread) return null;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (conversationId != null)
            CallPresenceMark(
              conversationId: conversationId,
              roomId: room.roomId,
              fallbackRoomIds: [for (final r in _rooms) r.roomId],
              color: fg,
              badge: true,
              size: 14,
            ),
          if (unread) ...[
            const SizedBox(width: 6),
            UnreadBadge(count: room.unreadCount, onAccent: onAccent),
          ],
        ],
      );
    }

    // 談論を、寄合と同じ型の項目にして、寄合の後ろに並べる（2026-12-02）。項目idは
    // 'board:' + 談論のid。
    final boardItems = <RoomListEntry>[
      for (final b in _boards)
        (
          roomId: '$_kBoardItemPrefix${b.boardId}',
          name: b.name,
          unreadCount: b.unreadCount,
        ),
    ];
    final privateBoardItemIds = <String>{
      for (final b in _boards)
        if (b.isPrivate) '$_kBoardItemPrefix${b.boardId}',
    };
    // お触れは、談論の後ろに並べる（並べ替えの対象外、2026-12-02）。
    final noticeItems = <RoomListEntry>[
      for (final n in _notices)
        (
          roomId: '$_kNoticeItemPrefix${n.noticeId}',
          name: n.name,
          unreadCount: n.unreadCount,
        ),
    ];
    final privateNoticeItemIds = <String>{
      for (final n in _notices)
        if (n.isPrivate) '$_kNoticeItemPrefix${n.noticeId}',
    };
    final allItems = orderedByIds(
      <RoomListEntry>[..._rooms, ...boardItems, ...noticeItems],
      _order,
      (e) => e.roomId,
    );
    final selectedItemId = widget.selectedNoticeId != null
        ? '$_kNoticeItemPrefix${widget.selectedNoticeId}'
        : widget.selectedBoardId != null
        ? '$_kBoardItemPrefix${widget.selectedBoardId}'
        : widget.selectedRoomId;
    void selectItem(RoomListEntry item) {
      if (item.roomId.startsWith(_kNoticeItemPrefix)) {
        final id = item.roomId.substring(_kNoticeItemPrefix.length);
        final notice = widget.notices
            .where((n) => n.noticeId == id)
            .firstOrNull;
        if (notice != null) widget.onSelectNotice?.call(notice);
      } else if (item.roomId.startsWith(_kBoardItemPrefix)) {
        final id = item.roomId.substring(_kBoardItemPrefix.length);
        final board = widget.boards.where((b) => b.boardId == id).firstOrNull;
        if (board != null) widget.onSelectBoard?.call(board);
      } else {
        widget.onSelectRoom(item);
      }
    }

    // [index]は並べ替え有効時（[RoomListPane.onReorderItems]非null）のみ
    // 渡され、`leading`にドラッグハンドルを追加する（2026-09-08追加）。
    Widget buildRoomTileBody(
      BuildContext tileContext,
      RoomListEntry room,
      bool isSelected, {
      int? index,
    }) {
      // 左のアイコン（2026-12-02）。寄合は吹き出し、談論は看板。内寄合・内談論は、アイコンの
      // 角に「内」の小さな丸を重ねる（幅を取らない）。2026-11-28に寄合のアイコンを外したが、
      // 寄合と談論を区別するため、ユーザーが明示的に戻した。並べ替えが有効な時は、ドラッグ
      // ハンドルを出す。
      Widget? leadingFor({Color? color}) {
        final isBoard = room.roomId.startsWith(_kBoardItemPrefix);
        final isNotice = room.roomId.startsWith(_kNoticeItemPrefix);
        final isPrivate = isNotice
            ? privateNoticeItemIds.contains(room.roomId)
            : isBoard
            ? privateBoardItemIds.contains(room.roomId)
            : widget.privateRoomIds.contains(room.roomId);
        final iconColor = color ?? Theme.of(tileContext).colorScheme.onSurface;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (index != null) ...[
              ReorderableDragStartListener(
                index: index,
                child: Icon(Icons.drag_indicator, size: 18, color: color),
              ),
              const SizedBox(width: 6),
            ],
            PrivateMarkIcon(
              icon: isNotice
                  ? Icons.campaign_outlined
                  : isBoard
                  ? Icons.view_kanban_outlined
                  : Icons.chat_bubble_outline,
              size: 18,
              color: iconColor,
              isPrivate: isPrivate,
            ),
          ],
        );
      }

      // 記号の色は、載る面ごとに決める。アクセントで塗った選択中の行では、塗りの反対色
      // （`onPrimary`）にする（2026-12-12、ユーザー指示。以前は`onSurface`固定で、塗りの上でも
      // 変わらなかった）。ガラスは塗りが半透明なので`onSurface`のまま。

      if (gekigaBoxed) {
        // 外枠は呼び出し側（下の`GekigaJointedTileList`）が寄合一覧全体を
        // まとめて描くため、ここでは内容だけを返す（2026-08-04変更）。
        // ブロックが横長の時は、アイコンの左が詰まって見える為、左右の余白を広げる
        // （2026-12-04、ユーザー指示）。狭い時は従来の12のまま。
        return LayoutBuilder(
          builder: (context, constraints) => GekigaTileContent(
            selected: isSelected,
            contentPadding: EdgeInsets.symmetric(
              horizontal: constraints.maxWidth >= 240 ? 20 : 12,
              vertical: 16,
            ),
            leading: leadingFor(
              color: isSelected ? GekigaColors.panel : gekigaTextColor(context),
            ),
            title: _roomNameText(room.name),
            trailing: trailingOf(
              room,
              isSelected ? GekigaColors.panel : gekigaTextColor(context),
              onAccent: isSelected,
            ),
            onTap: () => selectItem(room),
          ),
        );
      }

      // 「丸で囲む」の時は、塗らず、線の枠で囲む。項目の箱・塗りは、ブロックが描く。
      // 囲みの範囲の中かは、項目の`context`で調べる（一覧の外の`context`では分からない）。
      final ringStyle = RingListScope.styleOf(tileContext);
      if (ringStyle != null) {
        final ringTile = ListTile(
          shape: appShape(context, 12),
          // 塗られた選択中の項目の中なら、`RingOnPrimary`の色。外なら通常の色。
          leading: Builder(
            builder: (c) => leadingFor(color: RingOnPrimary.activeColor(c))!,
          ),
          title: _roomNameText(room.name),
          // 囲みの選択中の項目は、`RingFill`で塗られる。塗られた項目の中では、件数の配色も入れ替える。
          trailing: Builder(
            builder: (c) =>
                trailingOf(
                  room,
                  RingOnPrimary.activeColor(c) ??
                      Theme.of(tileContext).colorScheme.onSurface,
                  onAccent: RingOnPrimary.isActive(c),
                ) ??
                const SizedBox.shrink(),
          ),
          onTap: () => selectItem(room),
        );
        return isSelected
            ? RingSelectedMarker(
                style: ringStyle,
                selectionKey: room.roomId,
                child: ringTile,
              )
            : ringTile;
      }

      if (isGlass) {
        // 選択・非選択で文字色は変えない（背景の塗りだけで選択状態を表す）。
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: GlassSurface(
            variant: GlassVariant.card,
            borderRadius: BorderRadius.circular(12),
            accentColorOverride: isSelected ? colorScheme.primary : null,
            child: Material(
              color: isSelected
                  ? colorScheme.primary.withValues(alpha: 0.45)
                  : Colors.transparent,
              child: ListTile(
                iconColor: isSelected
                    ? colorScheme.onPrimary
                    : colorScheme.onSurfaceVariant,
                textColor: isSelected
                    ? colorScheme.onPrimary
                    : colorScheme.onSurfaceVariant,
                leading: leadingFor(
                  color: isSelected
                      ? colorScheme.onPrimary
                      : colorScheme.onSurface,
                ),
                title: _roomNameText(room.name),
                trailing: trailingOf(
                  room,
                  isSelected
                      ? colorScheme.onPrimary
                      : colorScheme.onSurfaceVariant,
                  onAccent: isSelected,
                ),
                onTap: () => selectItem(room),
              ),
            ),
          ),
        );
      }

      if (uiStyle.isBoxed) {
        // 版画: 太枠と硬い影の箱（選択中はアクセント）。
        final fg = isSelected ? colorScheme.onPrimary : colorScheme.onSurface;
        return Padding(
          padding: const EdgeInsets.fromLTRB(2, 4, 6, 8),
          child: blockFitWidth(
            blockMaterialBox(
              context,
              color: isSelected
                  ? colorScheme.primary
                  : (Theme.of(context).brightness == Brightness.light
                        ? Colors.white
                        : colorScheme.surface),
              child: ListTile(
                iconColor: fg,
                textColor: fg,
                leading: leadingFor(color: fg),
                title: _roomNameText(room.name),
                trailing: trailingOf(room, fg, onAccent: isSelected),
                onTap: () => selectItem(room),
              ),
            ),
          ),
        );
      }

      if (uiStyle == AppUiStyle.kinari) {
        // 紙肌: 選択中は浮いた面、他はへこんだ面（2026-11-27）。
        final fg = isSelected ? colorScheme.onPrimary : colorScheme.onSurface;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: KinariTileFrame(
            selected: isSelected,
            child: ListTile(
              iconColor: fg,
              textColor: fg,
              leading: leadingFor(color: fg),
              title: _roomNameText(room.name),
              trailing: trailingOf(room, fg, onAccent: isSelected),
              onTap: () => selectItem(room),
            ),
          ),
        );
      }

      // 選択中の塗りは、`ListTile.selectedTileColor`ではなく、行ごとの`Material`で塗る。
      // `selectedTileColor`は、一番近い`Material`（ペイン全体）の上に描かれる為、並べ替えで
      // 行が動いても、塗りだけが元の位置に残っていた（フラットの縦画面で、非選択の行を
      // ドラッグすると、選択中のアクセントカラーの塗りだけが残る不具合、2026-11-27修正）。
      // フラット: 1行ずつ、アクセントカラーの線で囲む。
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Material(
          color: isSelected ? colorScheme.primary : colorScheme.surface,
          shape: appShape(
            context,
            12,
            side: BorderSide(color: colorScheme.primary),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            shape: appShape(context, 12),
            selected: isSelected,
            selectedColor: colorScheme.onPrimary,
            leading: leadingFor(
              color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface,
            ),
            title: _roomNameText(room.name),
            trailing: trailingOf(
              room,
              isSelected ? colorScheme.onPrimary : colorScheme.onSurface,
              onAccent: isSelected,
            ),
            onTap: () => selectItem(room),
          ),
        ),
      );
    }

    // 並べ替えの持ち手を出す項目か（寄合は寄合の並べ替え、談論は談論の並べ替えが
    // できる時だけ）。出す時は、一覧の中の位置を返す。
    int? handleIndexFor(int index) =>
        widget.onReorderItems != null ? index : null;
    final reorderEnabled = widget.onReorderItems != null;
    Widget buildRoomTile(RoomListEntry room, {int? index}) => DrawSelectionTile(
      selected: room.roomId == selectedItemId,
      builder: (context, sel) =>
          buildRoomTileBody(context, room, sel, index: index),
    );

    // 囲みの時は、大きなブロックを、寄合の有る所までで区切る（2026-11-26）。
    final ringFit = ref.watch(navBandMergedProvider);
    // 囲みでない時は、選択色を、並びの動き（液体・描き・滑り）で移す（2026-11-27）。
    final selectedRoomIndex = allItems.indexWhere(
      (r) => r.roomId == selectedItemId,
    );
    Widget liquidWrap(Widget list) => ringFit
        ? list
        : LiquidTileGroup(
            itemCount: allItems.length,
            selectedIndex: selectedRoomIndex < 0 ? null : selectedRoomIndex,
            suppressMotion: _suppressSelectionMotion,
            itemIds: [for (final e in allItems) e.roomId],
            ringRadius: kRingListOutlineRadius,
            child: list,
          );
    final zone = widget.headerZoneHeight != null;
    final paneContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HeaderZone(
          height: widget.headerZoneHeight,
          child: Padding(
            // 固定高の領域では、会話名の箱を領域の上端（語らい一覧の
            // 「一対／広場」タブの上端と同じ高さ）に置き、設定・＋は
            // タブ行の縦中央に揃える（2026-11-09）。
            padding: zone
                ? EdgeInsets.fromLTRB(16, 8, 8, 0)
                : const EdgeInsets.fromLTRB(16, 16, 8, 8),
            child: Row(
              crossAxisAlignment: zone
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                // 会話名・設定・＋は、語らい一覧のトグル・ボタンと同じ高さ・形
                // （[TalksNameChip]・[TalksControlButton]、2026-11-09）。
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    // 高さは箱に合わせる（無指定だと領域いっぱいに広がり、箱が
                    // ボタンより下にずれる）。
                    heightFactor: 1,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: TalksNameChip(label: widget.conversationName),
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.onOpenConversationSettings != null) ...[
                  const SizedBox(width: 8),
                  PickZone(
                    onCommit: widget.onOpenConversationSettings,
                    child: TalksControlButton(
                      icon: Icons.settings_outlined,
                      onPressed: widget.onOpenConversationSettings!,
                    ),
                  ),
                ],
                if (widget.onCreateRoom != null ||
                    widget.onCreateBoard != null) ...[
                  const SizedBox(width: 8),
                  if (widget.onCreateRoom != null &&
                      (widget.onCreateBoard != null ||
                          widget.onPromptCreateNotice != null))
                    // 寄合か談論かを、プルダウンで選ぶ（2026-12-02）。押したまま項目へなぞって離しても選べる。
                    PickZone(
                      slideFrom: false,
                      child: PressDragMenuButton<String>(
                        onSelected: (v) => v == 'board'
                            ? widget.onCreateBoard!.call()
                            : v == 'notice'
                            ? widget.onPromptCreateNotice!.call()
                            : _createRoom(
                                context,
                                strings,
                                vocab,
                                isGekiga,
                                isGlass,
                              ),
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
                        // 押下はPressDragMenuButton（Listener）が受ける。
                        child: TalksControlButton(
                          icon: Icons.add,
                          onPressed: () {},
                        ),
                      ),
                    )
                  else
                    PickZone(
                      onCommit: () => widget.onCreateRoom != null
                          ? _createRoom(
                              context,
                              strings,
                              vocab,
                              isGekiga,
                              isGlass,
                            )
                          : widget.onCreateBoard!.call(),
                      child: TalksControlButton(
                        icon: Icons.add,
                        onPressed: () => widget.onCreateRoom != null
                            ? _createRoom(
                                context,
                                strings,
                                vocab,
                                isGekiga,
                                isGlass,
                              )
                            : widget.onCreateBoard!.call(),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          // 背景の層が見える面だけ、一覧の上下端を透明へ滲ませる（2026-12-06）。
          // 上端の滲みは、上余白の中に収める。静止位置の先頭項目に掛からないようにする。
          child: VerticalEdgeFade(
            top: widget.listTopPadding < kRingListInset
                ? kRingListInset
                : widget.listTopPadding,
            enabled: backdropLayered(context),
            child: gekigaBoxed && !reorderEnabled
                ? SingleChildScrollView(
                    // 上下端で跳ね返らないようにする（2026-11-23追加）。
                    physics: const ClampingScrollPhysics(),
                    // ヘッダー行と同じ左右の余白に揃える（2026-08-04追加）。
                    // 上にも余白を入れ、区切り線に一覧の箱が接して被って
                    // 見える不具合を解消する（2026-08-04追加）。
                    padding: EdgeInsets.fromLTRB(
                      16,
                      widget.listTopPadding,
                      16,
                      0,
                    ),
                    child: FlickerFaceHidden(
                      child: GekigaJointedTileList(
                        seeds: [
                          for (final room in allItems) room.roomId.hashCode,
                        ],
                        selectedFlags: [
                          for (final room in allItems)
                            room.roomId == selectedItemId,
                        ],
                        children: [
                          for (final room in allItems) buildRoomTile(room),
                        ],
                      ),
                    ),
                  )
                : !gekigaBoxed && !reorderEnabled
                ? liquidWrap(
                    RingListBlock(
                      fitContent: true,
                      child: ListView(
                        shrinkWrap: ringFit,
                        // 上下端で跳ね返らないようにする（2026-11-23追加）。
                        physics: const ClampingScrollPhysics(),
                        // 選択中タイルの塗り潰し（selectedTileColor）が、左右は
                        // カラム間のVerticalDividerに（2026-08-12追加）、上は
                        // ヘッダー直下のDividerに（同日追加）接して重なって
                        // 見えないよう余白を持たせる。上余白12pxは劇画UI分岐
                        // （上の`SingleChildScrollView`、2026-08-04追加）と揃えた。
                        padding: ringListPadding(
                          ringFit,
                          top: widget.listTopPadding,
                        ),
                        children: [
                          for (final (i, room) in allItems.indexed)
                            LiquidRowIndex(
                              index: i,
                              child: buildRoomTile(room),
                            ),
                        ],
                      ),
                    ),
                  )
                // 囲みの時は、並べ替えが有効でも、大きなブロックにまとめる（2026-11-26）。
                : liquidWrap(
                    RingListBlock(
                      fitContent: true,
                      child: ReorderableListView(
                        shrinkWrap: ringFit,
                        // ブロック左端のドラッグハンドル（`Icons.drag_indicator`、
                        // `buildRoomTile`参照）のみでドラッグを開始させ、行本体の
                        // タップ＝寄合選択と競合しないようにする（2026-09-08追加）。
                        // 劇画UIも他のUIスタイルと同じくこの分岐で並べ替える
                        // （2026-09-12追加、以前は劇画UIだけ非対応だった。
                        // `GekigaJointedTileList`は2026-08-05の変更で複数の箱を
                        // 接合せず、間隔を空けてそれぞれ独立した箱として描くように
                        // なっている為、1件だけ渡しても他の項目と見た目が変わらない
                        // 独立した箱になる＝`ReorderableListView`の1行として個別に
                        // ドラッグ出来る）。
                        buildDefaultDragHandles: false,
                        // 上下端で跳ね返らないようにする（2026-11-23追加）。
                        physics: const ClampingScrollPhysics(),
                        // 劇画の箱の左端は、並べ替えできない時の一覧（上の`SingleChildScrollView`）と
                        // 同じく、ヘッダーの語らい名と同じ16に揃える。`ringListPadding`の8だと、
                        // 並べ替えできる広場でだけ、箱が語らい名より左へ出ていた。
                        padding: gekigaBoxed && !ringFit
                            ? EdgeInsets.fromLTRB(
                                16,
                                widget.listTopPadding,
                                16,
                                0,
                              )
                            : ringListPadding(
                                ringFit,
                                top: widget.listTopPadding,
                              ),
                        onReorderItem: (oldIndex, newIndex) => _handleReorder(
                          oldIndex,
                          newIndex,
                          [for (final e in allItems) e.roomId],
                        ),
                        proxyDecorator: (child, index, animation) =>
                            ringFit && !gekigaBoxed
                            ? _ringDragDecorator(
                                child,
                                animation,
                                colorScheme,
                                uiStyle,
                              )
                            : _dragLiftDecorator(
                                child,
                                index,
                                animation,
                                colorScheme,
                                gekigaBoxed,
                                showOutline: !uiStyle.isBoxed,
                              ),
                        // 寄合の後ろに談論を続ける。持ち手は、並べ替えできる区画の項目にだけ出す
                        // （談論の並べ替え、2026-12-02）。
                        children: [
                          for (final (index, room) in allItems.indexed)
                            KeyedSubtree(
                              key: ValueKey(room.roomId),
                              child: gekigaBoxed
                                  ? FlickerFaceHidden(
                                      child: GekigaJointedTileList(
                                        seeds: [room.roomId.hashCode],
                                        selectedFlags: [
                                          room.roomId == selectedItemId,
                                        ],
                                        children: [
                                          buildRoomTile(
                                            room,
                                            index: handleIndexFor(index),
                                          ),
                                        ],
                                      ),
                                    )
                                  : LiquidRowIndex(
                                      index: index,
                                      child: buildRoomTile(
                                        room,
                                        index: handleIndexFor(index),
                                      ),
                                    ),
                            ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );

    // 背景の層（粒子など）が有る間は、ガラスでもペイン全面を塗らない（2026-12-05）。全面の
    // `GlassSurface(chrome)`は、ぼかしと塗りで、背面の粒子を隠していた。隣のアイコンの列と同じ作り
    // （ペインは透明、ブロックだけが面を持つ）にする。行は自分で`GlassSurface`を持つので読める。
    final backdropVisible = Theme.of(context).scaffoldBackgroundColor.a < 1;
    return isGlass && !backdropVisible
        ? GlassSurface(
            variant: GlassVariant.chrome,
            borderRadius: BorderRadius.zero,
            enableEdgeStroke: false,
            child: Material(color: Colors.transparent, child: paneContent),
          )
        : Material(
            // 背景の粒子が出ている間は透明にして、ブロックの周りの余白にも粒子を見せる。
            color: Theme.of(context).paneFillColor,
            child: paneContent,
          );
  }
}

/// 寄合の新規追加ダイアログ（名前を入力するだけ、確認は無し）。
/// [RoomListPane]・[RoomTabBar]の両方から共通で使う（2026-08-03、
/// 横スクロールタブバー追加時に切り出した）。
Future<String?> promptForRoomName(
  BuildContext context,
  Strings strings,
  Vocabulary vocab, [
  bool isGekiga = false,
  bool isGlass = false,
  String nameRequiredText = '',
]) {
  final controller = TextEditingController();
  // 名前が空のまま確定されたら閉じず、入力欄の下に赤字で案内する。
  final showError = ValueNotifier<bool>(false);
  void submit(BuildContext ctx) {
    final name = controller.text.trim();
    if (name.isEmpty) {
      showError.value = true;
      return;
    }
    Navigator.of(ctx).pop(name);
  }

  final title = Text(strings.roomListAddDialogTitle(vocab.textChannel));
  final content = ValueListenableBuilder<bool>(
    valueListenable: showError,
    builder: (_, error, _) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isGekiga)
          GekigaTextField(
            controller: controller,
            autofocus: true,
            hintText: vocab.textChannel,
            onChanged: (_) {
              if (showError.value) showError.value = false;
            },
            onSubmitted: (_) => submit(context),
          )
        else
          ClearableTextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              hintText: vocab.textChannel,
              errorText: error ? nameRequiredText : null,
            ),
            onChanged: (_) {
              if (showError.value) showError.value = false;
            },
            onSubmitted: (_) => submit(context),
          ),
        if (isGekiga && error)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              nameRequiredText,
              style: TextStyle(color: Colors.red.shade700, fontSize: 12),
            ),
          ),
      ],
    ),
  );
  final actions = [
    TextButton(
      onPressed: () => Navigator.of(context).pop(),
      child: Text(strings.cancel),
    ),
    FilledButton(
      onPressed: () => submit(context),
      child: Text(strings.roomListAddButton),
    ),
  ];
  return showAppDialog<String>(
    context: context,
    // ガラスUIは素の`AlertDialog`だと`GlassTheme.dialogTheme.background
    // Color`がColors.transparentの為、実際の塗り・ぼかしを描く
    // `GlassSurface`でラップしていないと背景が透明のまま素通しになる
    // （2026-09-11発覚・修正、`group_delete_dialog.dart`等と同じ
    // `isGlass ? Dialog(child: GlassAlertDialog(...)) : KeyboardAlertDialog(...)`
    // 分岐に揃えた）。
    builder: (context) => isGlass
        ? ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: GlassAlertDialog(
              title: title,
              content: content,
              actions: actions,
            ),
          )
        : KeyboardAlertDialog(
            fillWidth: true,
            constraints: const BoxConstraints(maxWidth: 400),
            title: title,
            content: content,
            actions: actions,
          ),
  );
}

/// [height]が非nullの時、子を固定高の領域の縦中央に置く。
class _HeaderZone extends StatelessWidget {
  const _HeaderZone({required this.height, required this.child});
  final double? height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final h = height;
    if (h == null) return child;
    return SizedBox(
      height: h,
      child: Align(alignment: Alignment.topLeft, child: child),
    );
  }
}
