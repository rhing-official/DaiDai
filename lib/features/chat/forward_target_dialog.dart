import '../../theme/slant/slant_theme.dart';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/board_strings.dart';
import '../../models/board.dart';
import '../../models/conversation_sort_order.dart';
import '../../models/notice.dart';
import '../../providers/conversation_prefs_providers.dart';
import '../../providers/conversation_sort_order_provider.dart';
import '../../utils/board_order.dart';
import '../../utils/group_permissions.dart';
import '../../utils/kana_sort.dart';
import 'room_list_pane.dart' show orderedByIds;
import '../../utils/media_cache.dart';
import '../../utils/dialog_size.dart';
import '../../widgets/kinari_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/strings.dart';
import '../../l10n/vocabulary.dart';
import '../../models/app_ui_style.dart';
import '../../models/direct_message.dart';
import '../../models/dm_room.dart';
import '../../models/group.dart';
import '../../models/profile_card.dart' show ImageFocal;
import '../../providers/app_ui_style_provider.dart';
import '../../providers/block_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/user_providers.dart';
import '../../theme/block/block_theme.dart';
import '../../theme/gekiga/gekiga_colors.dart';
import '../../utils/forward_message.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/focal_circle_avatar.dart';
import '../../widgets/gekiga/gekiga_panel_box.dart';
import '../../widgets/gekiga/gekiga_text_field.dart';
import '../../widgets/glass/glass_avatar.dart';
import '../../widgets/sticker_image.dart';
import '../../widgets/delayed_spinner.dart';
import 'talks_tab.dart' show BlockTalkTileWrap, watchDmListLabel;
import '../../widgets/clearable_text_field.dart';

/// この幅以上の画面では、右に転送内容のプレビューを置く2ペインにする。
const double _kForwardWideBreakpoint = 760;

/// 転送先（一対・広場の寄合、お触れ、談論のカード）を選ぶポップアップ（2026-11-05）。
/// 国の選択ダイアログと同じ、検索欄付きの作り。
///
/// 2026-12-07: 区切り無しで大量の語らいが縦に並び、見づらかった為、階層に分けた。最初の画面は
/// 「最近」「一対」「広場」の見出しで並べる。中身の有る語らいは次の画面で寄合・お触れ・談論に
/// 分け、談論はカードを状態ごとに並べる。検索は全体の名前に当たる。[preview]を渡し、画面が
/// 広い時は、右に転送内容のプレビューを出し、選んでから「転送」で確定する（狭い時は、選んだ
/// 瞬間に確定）。キャンセルはnull。
Future<ForwardTarget?> showForwardTargetDialog(
  BuildContext context, {
  required String currentUserId,
  ForwardPreview? preview,
  void Function(ForwardTarget target)? onPicked,
}) {
  return showAppDialog<ForwardTarget>(
    context: context,
    builder: (_) => _ForwardTargetDialog(
      currentUserId: currentUserId,
      preview: preview,
      onPicked: onPicked,
    ),
  );
}

class _ForwardTargetDialog extends ConsumerStatefulWidget {
  const _ForwardTargetDialog({
    required this.currentUserId,
    this.preview,
    this.onPicked,
  });

  /// 転送先が確定した時に、ポップアップの戻り値とは別に呼ぶ（戻り値が届かない場面の保険）。
  final void Function(ForwardTarget target)? onPicked;

  final String currentUserId;
  final ForwardPreview? preview;

  @override
  ConsumerState<_ForwardTargetDialog> createState() =>
      _ForwardTargetDialogState();
}

/// 一覧の中の今の場所。最初の画面はnull。
typedef _Page = ({String conversationId, String? boardId});

/// 1つの語らいの中の、選べるもの。
class _Children {
  const _Children({
    this.rooms = const [],
    this.notices = const [],
    this.boards = const [],
    this.cards = const {},
  });

  /// 寄合（id・名前）。寄合の機能がオフの語らいは、送り先の1つだけで、名前は空。
  final List<({String id, String name})> rooms;
  final List<Notice> notices;

  /// カードが有る談論だけ。
  final List<Board> boards;
  final Map<String, List<BoardCard>> cards;

  /// 次の画面へ進むか。選べるものが寄合1つだけなら、押した時に確定する。
  bool get nested =>
      rooms.length > 1 || notices.isNotEmpty || boards.isNotEmpty;
}

/// 一覧に出す語らい1件。
typedef _Conversation = ({
  ForwardTargetKind kind,
  String id,
  String name,
  Widget Function() avatar,
  List<String> itemOrder,
});

const _kRecentLimit = 5;

class _ForwardTargetDialogState extends ConsumerState<_ForwardTargetDialog> {
  late final Future<List<DirectMessage>> _dms;
  late final Future<List<Group>> _groups;
  String _query = '';
  final _searchController = TextEditingController();

  /// 開いている画面。空なら最初の画面。
  final List<_Page> _pages = [];

  /// 語らいごとの中身（読み込み済みのもの）と、読み込み中の処理。
  final Map<String, _Children> _children = {};
  final Map<String, Future<void>> _loading = {};

  /// 直近の転送先（新しい順）。
  List<ForwardTarget> _recent = const [];

  /// 2ペインの時に選んだ転送先と、その表示名。
  ForwardTarget? _selected;
  String _selectedLabel = '';

  String get _recentKey => 'forwardRecent_${widget.currentUserId}';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _dms = ref
        .read(directMessageRepositoryProvider)
        .watchDirectMessages(widget.currentUserId)
        .first;
    _groups = ref
        .read(groupRepositoryProvider)
        .watchGroups(widget.currentUserId)
        .first;
    _loadRecent();
    _dms.then((dms) {
      if (!mounted) return;
      for (final dm in dms) {
        _loading[dm.dmId] = _loadDm(dm);
      }
    });
    _groups.then((groups) {
      if (!mounted) return;
      for (final group in groups) {
        _loading[group.groupId] = _loadGroup(group);
      }
    });
  }

  Future<void> _loadRecent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_recentKey);
      if (saved == null) return;
      final list = [
        for (final e in jsonDecode(saved) as List) ?ForwardTarget.fromJson(e),
      ];
      if (mounted) setState(() => _recent = list);
    } catch (_) {}
  }

  Future<void> _remember(ForwardTarget target) async {
    final list = [
      target,
      ..._recent.where((t) => t.key != target.key),
    ].take(_kRecentLimit).toList();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _recentKey,
        jsonEncode([for (final t in list) t.toJson()]),
      );
    } catch (_) {}
  }

  Future<T> _orElse<T>(Future<T> future, T fallback) =>
      future.catchError((Object _) => fallback);

  /// 談論と、そのカード。カードの無い談論は除く。
  Future<(List<Board>, Map<String, List<BoardCard>>)> _loadBoards({
    required bool isDm,
    required String parentId,
  }) async {
    final repo = ref.read(boardRepositoryProvider);
    final boards = await _orElse(
      repo
          .watchBoards(
            isDm: isDm,
            parentId: parentId,
            userId: widget.currentUserId,
          )
          .first,
      const <Board>[],
    );
    final cards = <String, List<BoardCard>>{};
    await Future.wait([
      for (final b in boards)
        _orElse(
          repo
              .watchCards(isDm: isDm, parentId: parentId, boardId: b.boardId)
              .first,
          const <BoardCard>[],
        ).then((list) => cards[b.boardId] = list),
    ]);
    return (
      [
        for (final b in boards)
          if (cards[b.boardId]?.isNotEmpty ?? false) b,
      ],
      cards,
    );
  }

  Future<void> _loadDm(DirectMessage dm) async {
    final repo = ref.read(directMessageRepositoryProvider);
    final boardsFuture = _loadBoards(isDm: true, parentId: dm.dmId);
    // お触れは、自分が作ったものだけに投稿できる。寄合の機能がオフの一対は、お触れが
    // 見えないので出さない。
    final noticesFuture = dm.roomsEnabled
        ? _orElse(
            ref
                .read(noticeRepositoryProvider)
                .watchNotices(
                  isDm: true,
                  parentId: dm.dmId,
                  userId: widget.currentUserId,
                )
                .first,
            const <Notice>[],
          )
        : Future.value(const <Notice>[]);
    var rooms = await _orElse(
      repo.watchRooms(dmId: dm.dmId, userId: widget.currentUserId).first,
      const <DmRoom>[],
    );
    final (boards, cards) = await boardsFuture;
    final notices = [
      for (final n in await noticesFuture)
        if (n.createdBy == widget.currentUserId) n,
    ];
    // 寄合の機能がオフの一対は、最も古い寄合に送る（通話履歴の送信と同じ扱い）。
    if (!dm.roomsEnabled && rooms.isNotEmpty) {
      rooms = [
        rooms.reduce(
          (a, b) =>
              (a.createdAt?.millisecondsSinceEpoch ?? 0) <=
                  (b.createdAt?.millisecondsSinceEpoch ?? 0)
              ? a
              : b,
        ),
      ];
    }
    if (!mounted) return;
    setState(() {
      _children[dm.dmId] = _Children(
        rooms: orderedByIds(
          [
            for (final r in rooms)
              (id: r.roomId, name: dm.roomsEnabled ? r.name : ''),
          ],
          dm.itemOrder.isNotEmpty ? dm.itemOrder : dm.roomOrder,
          (r) => r.id,
        ),
        notices: orderedByIds(
          notices,
          dm.itemOrder,
          (n) => 'notice:${n.noticeId}',
        ),
        boards: orderedByIds(boards, dm.itemOrder, (b) => 'board:${b.boardId}'),
        cards: cards,
      );
    });
  }

  Future<void> _loadGroup(Group group) async {
    final boardsFuture = _loadBoards(isDm: false, parentId: group.groupId);
    final noticesFuture =
        canPostNotice(group: group, userId: widget.currentUserId)
        ? _orElse(
            ref
                .read(noticeRepositoryProvider)
                .watchNotices(
                  isDm: false,
                  parentId: group.groupId,
                  userId: widget.currentUserId,
                )
                .first,
            const <Notice>[],
          )
        : Future.value(const <Notice>[]);
    var rooms = await _orElse(
      ref
          .read(groupRepositoryProvider)
          .watchRooms(groupId: group.groupId, userId: widget.currentUserId)
          .first,
      const <Room>[],
    );
    final notices = await noticesFuture;
    final (boards, cards) = await boardsFuture;
    if (!group.roomsEnabled && rooms.isNotEmpty) rooms = [rooms.first];
    if (!mounted) return;
    setState(() {
      _children[group.groupId] = _Children(
        rooms: orderedByIds(
          [
            for (final r in rooms)
              (id: r.roomId, name: group.roomsEnabled ? r.name : ''),
          ],
          group.itemOrder.isNotEmpty ? group.itemOrder : group.roomOrder,
          (r) => r.id,
        ),
        notices: orderedByIds(
          notices,
          group.itemOrder,
          (n) => 'notice:${n.noticeId}',
        ),
        boards: orderedByIds(
          boards,
          group.itemOrder,
          (b) => 'board:${b.boardId}',
        ),
        cards: cards,
      );
    });
  }

  bool _isWide(BuildContext context) =>
      widget.preview != null &&
      MediaQuery.sizeOf(context).width >= _kForwardWideBreakpoint;

  /// 転送先を決める。2ペインなら選択だけ（「転送」で確定）、そうでなければ閉じて返す。
  void _commit(ForwardTarget target, String label) {
    debugPrint('[forwardDialog] commit ${target.key} wide=${_isWide(context)}');
    if (_isWide(context)) {
      setState(() {
        _selected = target;
        _selectedLabel = label;
      });
    } else {
      _confirm(target);
    }
  }

  void _confirm(ForwardTarget target) {
    _remember(target);
    widget.onPicked?.call(target);
    Navigator.of(context).pop(target);
  }

  void _openPage(_Page page) => setState(() {
    _pages.add(page);
    _query = '';
    _searchController.clear();
  });

  /// 語らいの行を押した時。中身が有れば次の画面へ、寄合1つだけなら確定する。
  Future<void> _tapConversation(_Conversation c) async {
    await _loading[c.id];
    if (!mounted) return;
    final children = _children[c.id];
    if (children == null) return;
    if (children.nested) {
      _openPage((conversationId: c.id, boardId: null));
    } else if (children.rooms.length == 1) {
      _commitRoom(c, children.rooms.first);
    }
  }

  void _commitRoom(_Conversation c, ({String id, String name}) room) => _commit(
    ForwardTarget(kind: c.kind, conversationId: c.id, roomId: room.id),
    room.name.isEmpty ? c.name : '${c.name} / ${room.name}',
  );

  void _commitNotice(_Conversation c, Notice notice) => _commit(
    ForwardTarget(
      kind: c.kind,
      conversationId: c.id,
      noticeId: notice.noticeId,
    ),
    '${c.name} / ${notice.name}',
  );

  ForwardTarget _cardTarget(_Conversation c, Board board, BoardCard card) =>
      ForwardTarget(
        kind: c.kind,
        conversationId: c.id,
        boardId: board.boardId,
        cardId: card.cardId,
      );

  /// 直近の転送先の表示名。今は選べない宛先はnull。
  String? _labelOf(ForwardTarget t, Map<String, _Conversation> conversations) {
    final c = conversations[t.conversationId];
    final children = _children[t.conversationId];
    if (c == null || children == null) return null;
    if (t.cardId != null) {
      final board = children.boards
          .where((b) => b.boardId == t.boardId)
          .firstOrNull;
      final card = children.cards[t.boardId]
          ?.where((e) => e.cardId == t.cardId)
          .firstOrNull;
      if (board == null || card == null) return null;
      return '${c.name} / ${board.name} / ${card.title}';
    }
    if (t.noticeId != null) {
      final notice = children.notices
          .where((n) => n.noticeId == t.noticeId)
          .firstOrNull;
      return notice == null ? null : '${c.name} / ${notice.name}';
    }
    final room = children.rooms.where((r) => r.id == t.roomId).firstOrNull;
    if (room == null) return null;
    return room.name.isEmpty ? c.name : '${c.name} / ${room.name}';
  }

  /// 語らい一覧と同じ並び（ピン留めが先。並べ替えの設定が五十音順なら名前順）。
  List<_Conversation> _sorted(List<_Conversation> list) {
    final order = ref.watch(conversationSortOrderProvider);
    final prefs =
        ref.watch(conversationPrefsProvider(widget.currentUserId)).value ??
        const {};
    final base = [...list];
    if (order == ConversationSortOrder.kana) {
      base.sort((a, b) => compareKana(a.name, b.name));
    }
    return [
      ...base.where((c) => prefs[c.id]?.pinned ?? false),
      ...base.where((c) => !(prefs[c.id]?.pinned ?? false)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final vocab = ref.watch(vocabularyProvider);
    final noticeName = ref.watch(boardStringsProvider).noticeName;
    final blocked =
        ref.watch(blockedUserIdsProvider(widget.currentUserId)).value ??
        const <String>{};
    final query = _query.trim().toLowerCase();
    final uiStyle = ref.watch(appUiStyleProvider);
    final isGlass = uiStyle == AppUiStyle.glass;
    final isGekiga = uiStyle == AppUiStyle.gekiga;
    final colorScheme = Theme.of(context).colorScheme;
    final wide = _isWide(context);

    // 劇画は、語らい一覧と同じ接合したモノクロボックス（`GekigaTileContent`）で、
    // 版画は太枠と硬い影の箱で描く。
    Widget tile({
      Widget? leading,
      required String title,
      String? subtitle,
      Widget? trailing,
      bool selected = false,
      required VoidCallback onTap,
    }) {
      if (isGekiga) {
        return Padding(
          padding: const EdgeInsets.only(bottom: GekigaJointedTileList.gap),
          child: GekigaJointedTileList(
            seeds: [title.hashCode],
            selectedFlags: [selected],
            children: [
              GekigaTileContent(
                selected: selected,
                leading: leading,
                title: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: subtitle == null ? null : Text(subtitle),
                trailing: trailing,
                onTap: onTap,
              ),
            ],
          ),
        );
      }
      final isBlock = uiStyle.isBoxed;
      final listTile = ListTile(
        leading: leading,
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: subtitle == null
            ? null
            : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: trailing,
        selected: selected && !isBlock,
        selectedTileColor: isGlass
            ? colorScheme.primary.withValues(alpha: 0.45)
            : colorScheme.primary,
        selectedColor: isGlass
            ? colorScheme.onSurfaceVariant
            : colorScheme.onPrimary,
        shape: appShape(context, 12),
        onTap: onTap,
      );
      // 版画は、語らい一覧の行と同じ太枠と硬い影の箱で囲む（他のスタイルはそのまま）。
      return isBlock
          ? BlockTalkTileWrap(selected: selected, child: listTile)
          : listTile;
    }

    /// 区切りの見出し。上に線を引いて、まとまりを分ける。
    Widget header(String label, {required bool first}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!first) const Divider(height: 17),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          child: Text(
            label,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: isGekiga ? GekigaColors.onPanel : colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );

    final tiles = <Widget>[];
    void section(String label, List<Widget> items) {
      if (items.isEmpty) return;
      tiles
        ..add(header(label, first: tiles.isEmpty))
        ..addAll(items);
    }

    bool isSelected(ForwardTarget t) => _selected?.key == t.key;

    Widget roomTile(
      _Conversation c,
      ({String id, String name}) room, {
      String? subtitle,
    }) => tile(
      leading: const Icon(Icons.chat_bubble_outline),
      title: room.name.isEmpty ? c.name : room.name,
      subtitle: subtitle,
      selected: isSelected(
        ForwardTarget(kind: c.kind, conversationId: c.id, roomId: room.id),
      ),
      onTap: () => _commitRoom(c, room),
    );

    Widget noticeTile(_Conversation c, Notice notice, {String? subtitle}) =>
        tile(
          leading: const Icon(Icons.campaign_outlined),
          title: notice.name,
          subtitle: subtitle,
          selected: isSelected(
            ForwardTarget(
              kind: c.kind,
              conversationId: c.id,
              noticeId: notice.noticeId,
            ),
          ),
          onTap: () => _commitNotice(c, notice),
        );

    Widget boardTile(_Conversation c, Board board, {String? subtitle}) => tile(
      leading: const Icon(Icons.view_kanban_outlined),
      title: board.name,
      subtitle: subtitle,
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _openPage((conversationId: c.id, boardId: board.boardId)),
    );

    Widget conversationTile(_Conversation c) => tile(
      leading: c.avatar(),
      title: c.name,
      trailing: (_children[c.id]?.nested ?? false)
          ? const Icon(Icons.chevron_right)
          : null,
      selected:
          _selected != null &&
          _selected!.conversationId == c.id &&
          !(_children[c.id]?.nested ?? true),
      onTap: () => _tapConversation(c),
    );

    var pageTitle = strings.forwardDialogTitle;
    final list = FutureBuilder<List<Object>>(
      future: Future.wait<Object>([_dms, _groups]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const DelayedSpinner();
        }
        final dmList = <_Conversation>[];
        for (final dm in snapshot.data![0] as List<DirectMessage>) {
          final otherId = dm.otherUserId(widget.currentUserId);
          if (blocked.contains(otherId)) continue;
          final other = ref.watch(watchedUserProvider(otherId)).value;
          dmList.add((
            kind: ForwardTargetKind.dm,
            id: dm.dmId,
            name: watchDmListLabel(ref, dm, widget.currentUserId),
            avatar: () => _avatar(
              isGlass,
              colorScheme,
              other?.effectiveIconFor(dm.dmId)?.url,
              other?.effectiveIconFocalFor(dm.dmId),
              Icons.person,
              isGekiga: isGekiga,
            ),
            itemOrder: dm.itemOrder,
          ));
        }
        final groupList = <_Conversation>[
          for (final g in snapshot.data![1] as List<Group>)
            (
              kind: ForwardTargetKind.group,
              id: g.groupId,
              name: g.name,
              avatar: () => _avatar(
                isGlass,
                colorScheme,
                g.profileCard?.iconUrl,
                g.profileCard?.iconFocal,
                Icons.groups,
                isGekiga: isGekiga,
              ),
              itemOrder: g.itemOrder,
            ),
        ];
        final dms = _sorted(dmList);
        final groups = _sorted(groupList);
        final byId = {
          for (final c in [...dms, ...groups]) c.id: c,
        };
        _names.addAll({for (final c in byId.values) c.id: c.name});

        final page = _pages.lastOrNull;
        tiles.clear();
        if (query.isNotEmpty) {
          // 検索は、どの画面からでも全体を探す。語らい名・寄合名・お触れ名・談論名に当たる。
          bool match(String s) => s.toLowerCase().contains(query);
          section(vocab.dm, [
            for (final c in dms)
              if (match(c.name)) conversationTile(c),
          ]);
          section(vocab.plaza, [
            for (final c in groups)
              if (match(c.name)) conversationTile(c),
          ]);
          final all = [...dms, ...groups];
          section(vocab.textChannel, [
            for (final c in all)
              for (final r in _children[c.id]?.rooms ?? const [])
                if (r.name.isNotEmpty && match(r.name))
                  roomTile(c, r, subtitle: c.name),
          ]);
          section(noticeName, [
            for (final c in all)
              for (final n in _children[c.id]?.notices ?? const <Notice>[])
                if (match(n.name)) noticeTile(c, n, subtitle: c.name),
          ]);
          section(vocab.projectBoard, [
            for (final c in all)
              for (final b in _children[c.id]?.boards ?? const <Board>[])
                if (match(b.name)) boardTile(c, b, subtitle: c.name),
          ]);
        } else if (page == null) {
          section(strings.forwardRecent, [
            for (final t in _recent)
              if (_labelOf(t, byId) case final label?)
                tile(
                  leading: byId[t.conversationId]!.avatar(),
                  title: label,
                  selected: isSelected(t),
                  onTap: () => _commit(t, label),
                ),
          ]);
          section(vocab.dm, [for (final c in dms) conversationTile(c)]);
          section(vocab.plaza, [for (final c in groups) conversationTile(c)]);
        } else {
          final c = byId[page.conversationId];
          final children = _children[page.conversationId];
          if (c != null && children != null) {
            final board = children.boards
                .where((b) => b.boardId == page.boardId)
                .firstOrNull;
            if (board == null) {
              section(vocab.textChannel, [
                for (final r in children.rooms) roomTile(c, r),
              ]);
              section(noticeName, [
                for (final n in children.notices) noticeTile(c, n),
              ]);
              section(vocab.projectBoard, [
                for (final b in children.boards) boardTile(c, b),
              ]);
            } else {
              final grouped = groupCardsByColumn(
                board.columns,
                children.cards[board.boardId] ?? const <BoardCard>[],
              );
              for (final column in board.columns) {
                section(column.name, [
                  for (final card in grouped[column.id] ?? const <BoardCard>[])
                    tile(
                      title: card.title,
                      selected: isSelected(_cardTarget(c, board, card)),
                      onTap: () => _commit(
                        _cardTarget(c, board, card),
                        '${c.name} / ${board.name} / ${card.title}',
                      ),
                    ),
                ]);
              }
            }
          }
        }
        return _list(List.of(tiles), strings.forwardNoResults);
      },
    );

    // 今の画面の見出し。語らい名か、談論名。
    final page = _pages.lastOrNull;
    final pageName = page == null ? null : _pageName(page);
    if (pageName != null) pageTitle = pageName;

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isGekiga)
          GekigaTextField(
            controller: _searchController,
            hintText: strings.forwardSearchHint,
            prefixIcon: const Icon(Icons.search, color: GekigaColors.onPanel),
            onChanged: (value) => setState(() => _query = value),
          )
        else
          ClearableTextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: strings.forwardSearchHint,
              prefixIcon: const Icon(Icons.search),
              border: appOutlineInputBorder(context),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        const SizedBox(height: 8),
        Expanded(child: list),
      ],
    );

    return AlertDialog(
      // 2ペインの時は、テーマの既定の最大幅（劇画は400px）では2列が収まらないので広げる。
      constraints: wide
          ? const BoxConstraints(minWidth: 280, maxWidth: 1100)
          : null,
      title: Row(
        children: [
          if (_pages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => setState(() {
                _pages.removeLast();
                _query = '';
                _searchController.clear();
              }),
            ),
          Expanded(
            child: Text(
              pageTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SizedBox(
        // 狭い画面では、ポップアップの左右の余白（AlertDialogの外側40×2＋内側24×2＝128px）と
        // 余裕16pxを除いた幅に収める（以前は112pxで、16pxはみ出していた）。
        width: wide
            ? (MediaQuery.sizeOf(context).width - 144).clamp(600.0, 960.0)
            : (MediaQuery.sizeOf(context).width - 144).clamp(200.0, 360.0),
        // コンピューター（2ペイン）は、画面の高さに合わせて大きく出す。
        height: wide
            ? (MediaQuery.sizeOf(context).height * 0.72).clamp(440.0, 760.0)
            : dialogHeightFor(context, 440),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: 420, child: left),
                  const VerticalDivider(width: 33),
                  Expanded(
                    child: _PreviewPane(
                      preview: widget.preview!,
                      strings: strings,
                      uiStyle: uiStyle,
                      selectedLabel: _selected == null ? null : _selectedLabel,
                      onConfirm: _selected == null
                          ? null
                          : () => _confirm(_selected!),
                    ),
                  ),
                ],
              )
            : left,
      ),
    );
  }

  /// 開いている画面の名前（語らい名、又は談論名）。
  String? _pageName(_Page page) {
    if (page.boardId case final boardId?) {
      return _children[page.conversationId]?.boards
          .where((b) => b.boardId == boardId)
          .firstOrNull
          ?.name;
    }
    return _names[page.conversationId];
  }

  /// 語らいの名前（見出し用）。一覧を組み立てる時に覚える。
  final Map<String, String> _names = {};

  Widget _avatar(
    bool isGlass,
    ColorScheme colorScheme,
    String? url,
    ImageFocal? focal,
    IconData fallbackIcon, {
    bool isGekiga = false,
  }) {
    return isGlass
        ? GlassAvatar(
            size: 40,
            image: url != null ? cachedNetworkImage(url) : null,
            focal: focal,
            fallback: url != null
                ? null
                : Icon(fallbackIcon, color: colorScheme.onSurfaceVariant),
          )
        : FocalCircleAvatar(
            url: url,
            focal: focal,
            foregroundColor: isGekiga
                ? GekigaColors.onPanel
                : colorScheme.onSurfaceVariant,
            fallback: Icon(fallbackIcon),
          );
  }

  Widget _list(List<Widget> tiles, String emptyLabel) {
    if (tiles.isEmpty) return Center(child: Text(emptyLabel));
    if (ref.watch(appUiStyleProvider) == AppUiStyle.gekiga) {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: tiles,
        ),
      );
    }
    return ListView(children: tiles);
  }
}

/// 右ペイン。転送する内容のプレビューと、選んだ転送先・「転送」ボタン。
class _PreviewPane extends StatelessWidget {
  const _PreviewPane({
    required this.preview,
    required this.strings,
    required this.uiStyle,
    required this.selectedLabel,
    required this.onConfirm,
  });

  final ForwardPreview preview;
  final Strings strings;
  final AppUiStyle uiStyle;
  final String? selectedLabel;
  final VoidCallback? onConfirm;

  Widget _content(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = uiStyle == AppUiStyle.gekiga
        ? GekigaColors.onPanel
        : scheme.onSurface;
    final text = preview.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (preview.stickerUrl != null)
          StickerImage(preview.stickerUrl!, width: 120, height: 120),
        if (preview.media.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final m in preview.media)
                appClipRRect(
                  context,
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: preview.media.length == 1 ? 320 : 120,
                    height: preview.media.length == 1 ? 240 : 120,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image(
                          image: cachedNetworkImage(m.url),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => ColoredBox(
                            color: scheme.surfaceContainerHighest,
                            child: Icon(
                              m.isVideo ? Icons.videocam : Icons.image,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (m.isVideo)
                          const Center(
                            child: Icon(
                              Icons.play_circle_fill,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        for (final name in preview.files)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.insert_drive_file_outlined, size: 18, color: fg),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: fg),
                  ),
                ),
              ],
            ),
          ),
        if (text != null && text.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(
              top: preview.media.isEmpty && preview.files.isEmpty ? 0 : 8,
            ),
            child: Text(text, style: TextStyle(color: fg)),
          ),
      ],
    );
  }

  Widget _card(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final content = Padding(
      padding: const EdgeInsets.all(12),
      child: SizedBox(width: double.infinity, child: _content(context)),
    );
    switch (uiStyle) {
      case AppUiStyle.gekiga:
        return GekigaJointedTileList(
          seeds: const [7],
          selectedFlags: const [false],
          children: [content],
        );
      case AppUiStyle.chalk:
      case AppUiStyle.block:
        return blockMaterialBox(
          context,
          color: Theme.of(context).brightness == Brightness.light
              ? Colors.white
              : scheme.surface,
          child: content,
        );
      case AppUiStyle.kinari:
        return KinariInset(color: scheme.surface, radius: 12, child: content);
      case AppUiStyle.slant:
        return DecoratedBox(
          decoration: slantDecoration(color: scheme.surfaceContainerHigh),
          child: content,
        );
      case AppUiStyle.glass:
      case AppUiStyle.flat:
        return DecoratedBox(
          decoration: appBoxDecoration(
            context,
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
          ),
          child: content,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: uiStyle == AppUiStyle.gekiga
          ? GekigaColors.onPanel.withValues(alpha: 0.75)
          : Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.forwardPreviewTitle,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(right: 6, bottom: 8),
            child: Align(alignment: Alignment.topLeft, child: _card(context)),
          ),
        ),
        const SizedBox(height: 8),
        if (selectedLabel == null)
          Text(strings.forwardChooseHint, style: hint)
        else ...[
          Text(
            '→ $selectedLabel',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: uiStyle == AppUiStyle.gekiga
                ? GekigaJointedTileList(
                    seeds: [strings.forwardConfirm.hashCode],
                    selectedFlags: const [true],
                    children: [
                      GekigaButton(
                        label: strings.forwardConfirm,
                        icon: Icons.send,
                        onPressed: onConfirm,
                      ),
                    ],
                  )
                : FilledButton.icon(
                    icon: const Icon(Icons.send, size: 18),
                    label: Text(strings.forwardConfirm),
                    onPressed: onConfirm,
                  ),
          ),
        ],
      ],
    );
  }
}
