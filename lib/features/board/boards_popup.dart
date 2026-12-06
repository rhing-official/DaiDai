import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/board_strings.dart';
import '../../l10n/vocabulary.dart';
import '../../models/app_ui_style.dart';
import '../../models/app_user.dart';
import '../../models/board.dart';
import '../../models/group.dart';
import '../../models/group_role.dart';
import '../../models/message.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/board_repository.dart';
import '../../providers/user_providers.dart';
import '../../utils/board_order.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/dialog_keyboard_shortcuts.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../widgets/interactive_swipe_back.dart';
import '../../widgets/pane_modal_popup.dart';
import '../../theme/gekiga/gekiga_colors.dart';
import '../../widgets/gekiga/gekiga_rect_box.dart';
import '../../theme/motion.dart';
import '../../theme/popup_surface_colors.dart';
import '../../widgets/flat_icon_badge.dart';
import '../../widgets/gekiga/gekiga_icon_badge.dart';
import '../../widgets/glass/glass_icon_badge.dart';
import '../../widgets/header_menu_parts.dart';
import '../../widgets/glass/glass_surface.dart';
import '../../widgets/kinari_surface.dart';
import '../../widgets/styled_pane_rule.dart';
import '../../theme/block/block_theme.dart';
import '../chat/button_anchored_menu.dart';
import '../../utils/board_layout.dart';
import '../../widgets/pane_divider_box.dart';
import '../../widgets/liquid_tile_group.dart';
import '../../widgets/press_drag_menu.dart';
import '../chat/chat_screen.dart';

/// 談論（プロジェクトボード）の一覧と中身を、画面に重なるポップアップで出す（2026-12-02）。
/// アルバム・ノートと同じ[showAlbumDetailPopup]で、広場・一対のどちらからも、単一モード・
/// 複数モードのどちらでも同じ経路で開ける。Web・スマホ・PCで同じウィジェット。
///
/// [canManage]は、談論の作成・削除・列の編集・内談論の閲覧メンバーの指定ができるか
/// （広場は`manageBoards`権限、一対は常に真）。[allMemberIds]は、広場の全員・一対の2人。
Future<void> showBoardsPopup(
  BuildContext context, {
  required bool isDm,
  required String parentId,
  required AppUser currentUser,
  required bool canManage,
  required List<String> allMemberIds,
  String? initialBoardId,
}) {
  return showAlbumDetailPopup<void>(
    context,
    wide: true,
    builder: (dialogContext) => BoardsPopupView(
      isDm: isDm,
      parentId: parentId,
      currentUser: currentUser,
      canManage: canManage,
      allMemberIds: allMemberIds,
      initialBoardId: initialBoardId,
      onClose: () => Navigator.of(dialogContext).pop(),
    ),
  );
}

/// 談論の作成フォーム（名前・鍵付きか・見られる人）を出し、決まったら作って、その談論を
/// ポップアップで開く（2026-12-02、寄合一覧の「＋」から）。作らなかったら何もしない。
/// [allMemberIds]は、広場の全員・一対の2人。一対は鍵付きを選べない。
Future<void> createBoardAndOpen(
  BuildContext context,
  WidgetRef ref, {
  required bool isDm,
  required String parentId,
  required AppUser currentUser,
  required bool canManage,
  required List<String> allMemberIds,
  void Function(String boardId)? onCreated,
}) async {
  final id = await _promptAndCreateBoard(
    context,
    ref,
    isDm: isDm,
    parentId: parentId,
    currentUser: currentUser,
    allMemberIds: allMemberIds,
  );
  if (id == null || !context.mounted) return;
  // 寄合一覧に並べて、ペインの中で開く場合は、呼び出し側が選択状態にする（2026-12-02）。
  if (onCreated != null) {
    onCreated(id);
    return;
  }
  await showBoardsPopup(
    context,
    isDm: isDm,
    parentId: parentId,
    currentUser: currentUser,
    canManage: canManage,
    allMemberIds: allMemberIds,
    initialBoardId: id,
  );
}

/// 作った談論のidを返す。キャンセル・名前が空なら null。
Future<String?> _promptAndCreateBoard(
  BuildContext context,
  WidgetRef ref, {
  required bool isDm,
  required String parentId,
  required AppUser currentUser,
  required List<String> allMemberIds,
}) async {
  final s = ref.read(boardStringsProvider);
  final vocab = ref.read(vocabularyProvider);
  final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
  final result = await showBoardDialog<_NewBoard>(
    context,
    isGlass: isGlass,
    title: Text(vocab.projectBoard),
    content: _NewBoardForm(
      s: s,
      showPrivate: !isDm,
      allMemberIds: allMemberIds,
      creatorId: currentUser.userId,
      groupId: isDm ? null : parentId,
    ),
    actions: const [],
  );
  if (result == null || result.name.isEmpty) return null;
  final memberIds = result.isPrivate
      ? {...result.memberIds, currentUser.userId}.toList()
      : List<String>.of(allMemberIds);
  return ref
      .read(boardRepositoryProvider)
      .createBoard(
        isDm: isDm,
        parentId: parentId,
        name: result.name,
        isPrivate: result.isPrivate,
        memberIds: memberIds,
        initialColumnNames: s.defaultColumns,
        createdBy: currentUser.userId,
      );
}

/// 確認・入力に使う小さなダイアログ。ガラスUIは素の`AlertDialog`だと背景が透けるため、
/// `GlassAlertDialog`に差し替える（`room_list_pane.dart`の`promptForRoomName`と同じ）。
Future<T?> showBoardDialog<T>(
  BuildContext context, {
  required bool isGlass,
  required Widget title,
  required Widget content,
  required List<Widget> actions,

  /// 入力欄付きは、最初から最大幅に固定する（[KeyboardAlertDialog.fillWidth]、2026-12-02）。
  bool fillWidth = false,
}) {
  return showAppDialog<T>(
    context: context,
    builder: (_) => isGlass
        ? ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: GlassAlertDialog(
              title: title,
              content: content,
              actions: actions,
            ),
          )
        : KeyboardAlertDialog(
            constraints: const BoxConstraints(maxWidth: 400),
            fillWidth: fillWidth,
            title: title,
            content: content,
            actions: actions,
          ),
  );
}

Future<String?> promptBoardText(
  BuildContext context, {
  required bool isGlass,
  required BoardStrings s,
  required String title,
  required String hint,
  String initial = '',
}) {
  final controller = TextEditingController(text: initial);
  return showBoardDialog<String>(
    context,
    isGlass: isGlass,
    fillWidth: true,
    title: Text(title),
    content: TextField(
      controller: controller,
      autofocus: true,
      maxLength: 60,
      decoration: InputDecoration(hintText: hint),
      onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(s.cancel),
      ),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(controller.text.trim()),
        child: Text(s.save),
      ),
    ],
  );
}

Future<bool> confirmBoardDelete(
  BuildContext context, {
  required bool isGlass,
  required BoardStrings s,
  required String message,
}) async {
  final result = await showBoardDialog<bool>(
    context,
    isGlass: isGlass,
    title: Text(s.delete),
    content: Text(message),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(false),
        child: Text(s.cancel),
      ),
      // 後戻りしにくい操作の確定ボタンは、固定の濃い赤に白文字（CLAUDE.mdの方針）。
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Colors.red.shade700,
          foregroundColor: Colors.white,
        ),
        onPressed: () => Navigator.of(context).pop(true),
        child: Text(s.delete),
      ),
    ],
  );
  return result ?? false;
}

class BoardsPopupView extends ConsumerStatefulWidget {
  const BoardsPopupView({
    required this.isDm,
    required this.parentId,
    required this.currentUser,
    required this.canManage,
    required this.allMemberIds,
    required this.onClose,
    this.initialBoardId,
    super.key,
  });

  final bool isDm;
  final String parentId;
  final AppUser currentUser;
  final bool canManage;
  final List<String> allMemberIds;
  final VoidCallback onClose;

  /// 開いた直後に表示する談論（作った直後など）。
  final String? initialBoardId;

  @override
  ConsumerState<BoardsPopupView> createState() => _BoardsPopupViewState();
}

class _BoardsPopupViewState extends ConsumerState<BoardsPopupView> {
  late String? _boardId = widget.initialBoardId;
  late final Stream<List<Board>> _boards = ref
      .read(boardRepositoryProvider)
      .watchBoards(
        isDm: widget.isDm,
        parentId: widget.parentId,
        userId: widget.currentUser.userId,
      );

  Future<void> _create() async {
    final id = await _promptAndCreateBoard(
      context,
      ref,
      isDm: widget.isDm,
      parentId: widget.parentId,
      currentUser: widget.currentUser,
      allMemberIds: widget.allMemberIds,
    );
    if (id != null && mounted) setState(() => _boardId = id);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(boardStringsProvider);
    final vocab = ref.watch(vocabularyProvider);
    return StreamBuilder<List<Board>>(
      stream: _boards,
      builder: (context, snapshot) {
        final boards = snapshot.data ?? const <Board>[];
        final selected = _boardId == null
            ? null
            : boards.where((b) => b.boardId == _boardId).firstOrNull;
        if (_boardId != null && snapshot.hasData && selected == null) {
          // 削除された・見られなくなった談論は、一覧へ戻る。
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _boardId = null);
          });
        }
        if (selected != null) {
          return BoardPane(
            key: ValueKey(selected.boardId),
            board: selected,
            isDm: widget.isDm,
            currentUser: widget.currentUser,
            canManage: widget.canManage,
            allMemberIds: widget.allMemberIds,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 8, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      vocab.projectBoard,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (widget.canManage)
                    IconButton(
                      tooltip: '',
                      icon: const Icon(Icons.add),
                      onPressed: _create,
                    ),
                  IconButton(
                    tooltip: '',
                    icon: const Icon(Icons.close),
                    onPressed: widget.onClose,
                  ),
                ],
              ),
            ),
            const StyledPaneRule(),
            Expanded(
              child: boards.isEmpty
                  ? Center(
                      child: snapshot.connectionState == ConnectionState.waiting
                          ? const CircularProgressIndicator()
                          : Text(s.empty),
                    )
                  : ListView(
                      children: [
                        for (final b in boards)
                          ListTile(
                            leading: Icon(
                              b.isPrivate
                                  ? Icons.lock_outline
                                  : Icons.dashboard_outlined,
                            ),
                            title: Text(
                              b.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: b.isPrivate
                                ? Text(vocab.privateProjectBoard)
                                : null,
                            onTap: () => setState(() => _boardId = b.boardId),
                          ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _NewBoard {
  const _NewBoard(this.name, this.isPrivate, this.memberIds);
  final String name;
  final bool isPrivate;
  final List<String> memberIds;
}

/// 談論の作成フォーム（名前・鍵付きか・見られる人）。決定したら[_NewBoard]を返す。
class _NewBoardForm extends ConsumerStatefulWidget {
  const _NewBoardForm({
    required this.s,
    required this.showPrivate,
    required this.allMemberIds,
    required this.creatorId,
    required this.groupId,
  });

  final BoardStrings s;

  /// 広場のid。一対ならnull（ロールが無い）。
  final String? groupId;
  final bool showPrivate;
  final List<String> allMemberIds;
  final String creatorId;

  @override
  ConsumerState<_NewBoardForm> createState() => _NewBoardFormState();
}

class _NewBoardFormState extends ConsumerState<_NewBoardForm> {
  final _name = TextEditingController();
  bool _private = false;
  late final Set<String> _selected = {widget.creatorId};

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool _showNameError = false;

  void _submit() {
    final name = _name.text.trim();
    // 名前が空なら閉じず、入力欄の下に案内を出す。
    if (name.isEmpty) {
      setState(() => _showNameError = true);
      return;
    }
    Navigator.of(context).pop(_NewBoard(name, _private, _selected.toList()));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return SizedBox(
      width: 360,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              maxLength: 60,
              decoration: InputDecoration(
                hintText: s.nameHint,
                errorText: _showNameError ? s.nameRequired : null,
              ),
              onChanged: (_) {
                if (_showNameError) setState(() => _showNameError = false);
              },
              onSubmitted: (_) => _submit(),
            ),
            if (widget.showPrivate) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.lock_outline),
                title: Text(s.privateSwitch),
                subtitle: Text(s.privateHint),
                value: _private,
                onChanged: (v) => setState(() => _private = v),
              ),
              if (_private)
                ViewerPicker(
                  groupId: widget.groupId,
                  memberIds: widget.allMemberIds,
                  selected: _selected,
                  lockedId: widget.creatorId,
                  onChanged: () => setState(() {}),
                ),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(s.cancel),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _submit, child: Text(s.createButton)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final _pickerGroupProvider = StreamProvider.autoDispose.family<Group?, String>(
  (ref, groupId) => ref.watch(groupRepositoryProvider).watchGroup(groupId),
);

final _pickerRolesProvider = StreamProvider.autoDispose
    .family<List<GroupRole>, String>(
      (ref, groupId) => ref.watch(groupRepositoryProvider).watchRoles(groupId),
    );

/// 内談論・内寄合の「見られる人」を選ぶ一覧（2026-12-02）。広場ならロールとメンバーの両方を
/// 選べる。ロールを選ぶと、今そのロールを持つ人が、まとめて入る（後からロールを付けた人は、
/// 自動では入らない。見られる人を変える画面で足す）。一対（[groupId]がnull）はメンバーだけ。
class ViewerPicker extends ConsumerWidget {
  const ViewerPicker({
    required this.memberIds,
    required this.selected,
    required this.onChanged,
    this.groupId,
    this.lockedId,
    super.key,
  });

  final String? groupId;
  final List<String> memberIds;
  final Set<String> selected;
  final VoidCallback onChanged;

  /// 外せない人（作成者）。
  final String? lockedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(boardStringsProvider);
    final id = groupId;
    final group = id == null ? null : ref.watch(_pickerGroupProvider(id)).value;
    final roles = id == null
        ? const <GroupRole>[]
        : [
            for (final r
                in ref.watch(_pickerRolesProvider(id)).value ?? const [])
              if (!r.isEveryone) r,
          ];

    List<String> holdersOf(GroupRole role) => [
      for (final m in memberIds)
        if (group?.roleAssignments[m]?.contains(role.roleId) ?? false) m,
    ];

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 300),
      child: ListView(
        shrinkWrap: true,
        children: [
          if (roles.isNotEmpty) ...[
            _PickerHeading(s.rolesTitle),
            for (final role in roles)
              Builder(
                builder: (context) {
                  final holders = holdersOf(role);
                  final chosen = holders.where(selected.contains).length;
                  return CheckboxListTile(
                    dense: true,
                    tristate: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: holders.isEmpty || chosen == 0
                        ? false
                        : (chosen == holders.length ? true : null),
                    title: Text(
                      '${role.name}（${holders.length}）',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onChanged: holders.isEmpty
                        ? null
                        : (_) {
                            final all = chosen == holders.length;
                            for (final h in holders) {
                              if (h == lockedId) continue;
                              if (all) {
                                selected.remove(h);
                              } else {
                                selected.add(h);
                              }
                            }
                            onChanged();
                          },
                  );
                },
              ),
            _PickerHeading(s.membersSection),
          ],
          for (final m in memberIds)
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: selected.contains(m),
              title: Text(
                '@${ref.watch(watchedUserProvider(m)).value?.rhingSeed ?? m}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onChanged: m == lockedId
                  ? null
                  : (v) {
                      if (v == true) {
                        selected.add(m);
                      } else {
                        selected.remove(m);
                      }
                      onChanged();
                    },
            ),
        ],
      ),
    );
  }
}

class _PickerHeading extends StatelessWidget {
  const _PickerHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 2),
    child: Text(text, style: Theme.of(context).textTheme.labelMedium),
  );
}

/// 寄合一覧に並べた談論を、ペインの中に出す（2026-12-02）。談論の購読を持ち、談論が消えた
/// （削除された・見られなくなった）ら[onGone]を呼ぶ。広い画面のペイン・狭い画面の全画面ルート・
/// 寄合タブバーのある画面で共通に使う。
class BoardPaneHost extends ConsumerStatefulWidget {
  const BoardPaneHost({
    required this.boardId,
    required this.isDm,
    required this.parentId,
    required this.currentUser,
    required this.canManage,
    required this.allMemberIds,
    required this.onGone,
    super.key,
  });

  final String boardId;
  final bool isDm;
  final String parentId;
  final AppUser currentUser;
  final bool canManage;
  final List<String> allMemberIds;
  final VoidCallback onGone;

  @override
  ConsumerState<BoardPaneHost> createState() => _BoardPaneHostState();
}

class _BoardPaneHostState extends ConsumerState<BoardPaneHost> {
  late final Stream<List<Board>> _boards = ref
      .read(boardRepositoryProvider)
      .watchBoards(
        isDm: widget.isDm,
        parentId: widget.parentId,
        userId: widget.currentUser.userId,
      );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Board>>(
      stream: _boards,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final board = snapshot.data!
            .where((b) => b.boardId == widget.boardId)
            .firstOrNull;
        if (board == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) widget.onGone();
          });
          return const SizedBox.shrink();
        }
        return BoardPane(
          key: ValueKey(board.boardId),
          board: board,
          isDm: widget.isDm,
          currentUser: widget.currentUser,
          canManage: widget.canManage,
          allMemberIds: widget.allMemberIds,
        );
      },
    );
  }
}

/// 1つの談論の中身。看板（列にカードを並べて動かす）。カードを開くと、返信の会話を出す。
/// 談論ごとの、開いているカード（nullなら看板）。談論の画面が閉じても残す。アプリを閉じるまで有効。
class BoardOpenCardNotifier extends Notifier<String?> {
  BoardOpenCardNotifier(this.boardId);

  final String boardId;

  @override
  String? build() => null;

  void set(String? cardId) => state = cardId;
}

final boardOpenCardIdProvider =
    NotifierProvider.family<BoardOpenCardNotifier, String?, String>(
      BoardOpenCardNotifier.new,
    );

/// 談論ごとの、左の状態のパネルが開いているか。
class BoardPanelOpenNotifier extends Notifier<bool> {
  BoardPanelOpenNotifier(this.boardId);

  final String boardId;

  @override
  bool build() => true;

  void set(bool open) => state = open;
}

final boardPanelOpenProvider =
    NotifierProvider.family<BoardPanelOpenNotifier, bool, String>(
      BoardPanelOpenNotifier.new,
    );

/// 談論の画面が、広い画面（左に状態のパネルを並べる幅）で出ているか。[leaveBoardWithCollapse]が、
/// 収納の動きを待つか決めるのに使う。
class BoardPaneWideNotifier extends Notifier<bool> {
  BoardPaneWideNotifier(this.boardId);

  final String boardId;

  @override
  bool build() => false;

  void set(bool wide) {
    if (state != wide) state = wide;
  }
}

final boardPaneWideProvider =
    NotifierProvider.family<BoardPaneWideNotifier, bool, String>(
      BoardPaneWideNotifier.new,
    );

/// 開いているカードを持つ談論から、別の寄合・談論へ移る時に、左の状態のパネルを、先に、左へ収納
/// してから、[leave]で切り替える（2026-12-02）。談論が看板のまま・カードを開いていない・
/// パネルが出ていない（狭い画面・収納済み）時は、待たずに、すぐ[leave]。[leave]の後、パネルは
/// 開いた状態へ戻す（談論へ戻ると、パネルは開いている）。
Future<void> leaveBoardWithCollapse(
  WidgetRef ref,
  String? boardId,
  VoidCallback leave,
) async {
  if (boardId == null ||
      ref.read(boardOpenCardIdProvider(boardId)) == null ||
      !ref.read(boardPanelOpenProvider(boardId)) ||
      !ref.read(boardPaneWideProvider(boardId))) {
    leave();
    return;
  }
  final panel = ref.read(boardPanelOpenProvider(boardId).notifier);
  panel.set(false);
  await Future<void>.delayed(slideDuration);
  leave();
  panel.set(true);
}

class BoardPane extends ConsumerStatefulWidget {
  const BoardPane({
    required this.board,
    required this.isDm,
    required this.currentUser,
    required this.canManage,
    required this.allMemberIds,
    super.key,
  });

  final Board board;
  final bool isDm;
  final AppUser currentUser;
  final bool canManage;
  final List<String> allMemberIds;

  @override
  ConsumerState<BoardPane> createState() => _BoardPaneState();
}

class _BoardPaneState extends ConsumerState<BoardPane> {
  final _menuKey = GlobalKey();

  /// カードを開いている時の、左の状態のパネルが開いているか（広い画面）。
  bool get _panelOpen => ref.read(boardPanelOpenProvider(widget.board.boardId));
  set _panelOpen(bool v) =>
      ref.read(boardPanelOpenProvider(widget.board.boardId).notifier).set(v);

  /// 狭い画面で、メッセージ画面の代わりに、状態のパネルを全幅で出しているか。
  bool _narrowShowPanel = false;

  /// 直近の描画で、広い画面（左にパネルを並べる幅）だったか。
  bool _wide = true;

  /// 看板へ戻る。広い画面では、パネルを左へ収納してから切り替える。
  Future<void> _backToBoard() async {
    if (_wide && _panelOpen) {
      setState(() => _panelOpen = false);
      await Future<void>.delayed(slideDuration);
      if (!mounted) return;
    }
    setState(() {
      _cardId = null;
      _panelOpen = true;
      _narrowShowPanel = false;
    });
  }

  /// 開いているカード。談論から出て（別の寄合へ移る・別の画面へ行く）戻っても、元の画面になるよう、
  /// 画面の外（談論ごとの記憶）に持つ（2026-12-02）。
  String? get _cardId =>
      ref.read(boardOpenCardIdProvider(widget.board.boardId));
  set _cardId(String? v) =>
      ref.read(boardOpenCardIdProvider(widget.board.boardId).notifier).set(v);

  late final Stream<List<BoardCard>> _cards = ref
      .read(boardRepositoryProvider)
      .watchCards(
        isDm: widget.isDm,
        parentId: widget.board.parentId,
        boardId: widget.board.boardId,
      );

  BoardRepositoryRef get _repo => (
    ref.read(boardRepositoryProvider),
    widget.isDm,
    widget.board.parentId,
    widget.board.boardId,
  );

  bool get _isGlass => ref.read(appUiStyleProvider) == AppUiStyle.glass;

  Future<void> _addCard(String columnId, List<BoardCard> all) async {
    final s = ref.read(boardStringsProvider);
    final title = await promptBoardText(
      context,
      isGlass: _isGlass,
      s: s,
      title: s.addCard,
      hint: s.cardTitleHint,
    );
    if (title == null || title.isEmpty) return;
    final (repo, isDm, parentId, boardId) = _repo;
    await repo.createCard(
      isDm: isDm,
      parentId: parentId,
      boardId: boardId,
      title: title,
      columnId: columnId,
      order: orderForAppend(all, columnId),
      createdBy: widget.currentUser.userId,
    );
  }

  Future<void> _moveCard(
    BoardCard card,
    String columnId,
    int index,
    List<BoardCard> all,
  ) async {
    final grouped = groupCardsByColumn(widget.board.columns, all);
    final target = [
      for (final c in grouped[columnId] ?? const <BoardCard>[])
        if (c.cardId != card.cardId) c,
    ];
    final order = orderForInsert(target, index.clamp(0, target.length));
    final (repo, isDm, parentId, boardId) = _repo;
    await repo.moveCard(
      isDm: isDm,
      parentId: parentId,
      boardId: boardId,
      cardId: card.cardId,
      columnId: columnId,
      order: order,
    );
  }

  Future<void> _saveColumns(List<BoardColumn> columns) async {
    final (repo, isDm, parentId, boardId) = _repo;
    await repo.setColumns(
      isDm: isDm,
      parentId: parentId,
      boardId: boardId,
      columns: columns,
    );
  }

  Future<void> _addColumn() async {
    final s = ref.read(boardStringsProvider);
    final name = await promptBoardText(
      context,
      isGlass: _isGlass,
      s: s,
      title: s.addColumn,
      hint: s.columnNameHint,
    );
    if (name == null || name.isEmpty) return;
    final id = 'c${DateTime.now().microsecondsSinceEpoch}';
    // 新しい箱は、今ある箱の一番右の隣（上端）に置く。
    final position = nextColumnPosition(
      resolvePositions([
        for (final c in widget.board.columns) c.id,
      ], widget.board.positions),
    );
    await _saveColumns([
      ...widget.board.columns,
      BoardColumn(id: id, name: name),
    ]);
    await _savePositions({...widget.board.positions, id: position});
  }

  /// 看板の面での、箱の位置を保存する。談論のメンバーなら誰でもできる。
  Future<void> _savePositions(Map<String, BoardPoint> positions) {
    final (repo, isDm, parentId, boardId) = _repo;
    return repo.setPositions(
      isDm: isDm,
      parentId: parentId,
      boardId: boardId,
      positions: positions,
    );
  }

  Future<void> _columnAction(BoardColumn column, String action) async {
    final s = ref.read(boardStringsProvider);
    final columns = List<BoardColumn>.of(widget.board.columns);
    final i = columns.indexWhere((c) => c.id == column.id);
    if (i < 0) return;
    switch (action) {
      case 'rename':
        final name = await promptBoardText(
          context,
          isGlass: _isGlass,
          s: s,
          title: s.rename,
          hint: s.columnNameHint,
          initial: column.name,
        );
        if (name == null || name.isEmpty) return;
        columns[i] = column.copyWith(name: name);
      case 'delete':
        if (columns.length <= 1) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(s.lastColumnCannotDelete)));
          return;
        }
        final ok = await confirmBoardDelete(
          context,
          isGlass: _isGlass,
          s: s,
          message: s.deleteColumnConfirm(column.name),
        );
        if (!ok) return;
        columns.removeAt(i);
    }
    await _saveColumns(columns);
  }

  /// 寄合のハンバーガーメニューと同じ見た目のボタン（UIスタイルごとのアイコンの箱）。
  Widget _buildMenuButton() => BoardHeaderIconButton(
    key: _menuKey,
    icon: Icons.menu,
    onPressed: _openMenu,
  );

  /// 名前の変更・見られる人の変更（内談論）・削除を、寄合と同じ、ボタン直下に開く
  /// パネルで出す。
  Future<void> _openMenu() async {
    final position = computeButtonAnchoredMenuPosition(
      context,
      buttonKey: _menuKey,
    );
    if (position == null) return;
    final s = ref.read(boardStringsProvider);
    final foreground = popupCardForeground(
      Theme.of(context).brightness,
      ref.read(appUiStyleProvider),
    );
    final action = await showAnchoredMenu<String>(
      context: context,
      position: position,
      anchorKey: _menuKey,
      color: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      items: [
        PopupMenuItem<String>(
          enabled: false,
          padding: EdgeInsets.zero,
          child: HeaderMenuPanel(
            children: [
              HeaderMenuTile<String>(
                label: s.rename,
                foreground: foreground,
                value: 'rename',
              ),
              if (widget.board.isPrivate)
                HeaderMenuTile<String>(
                  label: s.membersEdit,
                  foreground: foreground,
                  value: 'members',
                ),
              HeaderMenuTile<String>(
                label: s.delete,
                foreground: foreground,
                destructive: true,
                centered: true,
                value: 'delete',
              ),
            ],
          ),
        ),
      ],
    );
    if (action == null || !mounted) return;
    await _boardMenu(action);
  }

  Future<void> _boardMenu(String action) async {
    final s = ref.read(boardStringsProvider);
    final board = widget.board;
    final (repo, isDm, parentId, boardId) = _repo;
    switch (action) {
      case 'rename':
        final name = await promptBoardText(
          context,
          isGlass: _isGlass,
          s: s,
          title: s.rename,
          hint: s.nameHint,
          initial: board.name,
        );
        if (name == null || name.isEmpty) return;
        await repo.renameBoard(
          isDm: isDm,
          parentId: parentId,
          boardId: boardId,
          name: name,
        );
      case 'members':
        final selected = Set<String>.of(board.memberIds);
        final ok = await showBoardDialog<bool>(
          context,
          isGlass: _isGlass,
          title: Text(s.membersTitle),
          content: StatefulBuilder(
            builder: (context, setLocal) => SizedBox(
              width: 360,
              child: ViewerPicker(
                groupId: isDm ? null : parentId,
                memberIds: widget.allMemberIds,
                selected: selected,
                lockedId: board.createdBy,
                onChanged: () => setLocal(() {}),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(s.save),
            ),
          ],
        );
        if (ok != true) return;
        await repo.setBoardMembers(
          isDm: isDm,
          parentId: parentId,
          boardId: boardId,
          memberIds: {...selected, board.createdBy}.toList(),
        );
      case 'delete':
        final ok = await confirmBoardDelete(
          context,
          isGlass: _isGlass,
          s: s,
          message: s.deleteBoardConfirm(board.name),
        );
        if (!ok) return;
        await repo.deleteBoard(
          isDm: isDm,
          parentId: parentId,
          boardId: boardId,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(boardStringsProvider);
    final board = widget.board;
    // パネルの開閉は、外（別の寄合へ移る時の収納）からも変わる為、購読して、再構築する。
    ref.watch(boardPanelOpenProvider(board.boardId));
    return StreamBuilder<List<BoardCard>>(
      stream: _cards,
      builder: (context, snapshot) {
        final cards = snapshot.data ?? const <BoardCard>[];
        final opened = _cardId == null
            ? null
            : cards.where((c) => c.cardId == _cardId).firstOrNull;
        if (opened != null) {
          return LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 720;
              _wide = wide;
              final wideNotifier = ref.read(
                boardPaneWideProvider(board.boardId).notifier,
              );
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => wideNotifier.set(wide),
              );
              final cardView = BoardCardView(
                board: board,
                card: opened,
                isDm: widget.isDm,
                currentUser: widget.currentUser,
                canManage: widget.canManage,
                panelOpen: wide ? _panelOpen : _narrowShowPanel,
                onTogglePanel: () => setState(() {
                  if (wide) {
                    _panelOpen = !_panelOpen;
                  } else {
                    _narrowShowPanel = !_narrowShowPanel;
                  }
                }),
              );
              final column =
                  board.columns
                      .where((c) => c.id == opened.columnId)
                      .firstOrNull ??
                  (board.columns.isEmpty ? null : board.columns.first);
              if (column == null) return cardView;
              final panel = BoardStatusPanel(
                board: board,
                cards: cards,
                selectedCardId: opened.cardId,
                openedColumnId: column.id,
                canManage: widget.canManage,
                s: s,
                onOpenCard: (c) => setState(() {
                  _cardId = c.cardId;
                  _narrowShowPanel = false;
                }),
                onAddCard: (columnId) => _addCard(columnId, cards),
                onMove: (card, columnId, index) =>
                    _moveCard(card, columnId, index, cards),
                onBack: _backToBoard,
                // 狭い画面では、パネルが全幅になるので、メッセージ画面へ戻るボタンを持つ。
                onClose: wide
                    ? null
                    : () => setState(() => _narrowShowPanel = false),
              );
              // 狭い画面は、メッセージ画面の代わりに、パネルを全幅で出す。
              if (!wide) return _narrowShowPanel ? panel : cardView;
              // 広い画面は、メッセージ画面の左に、状態のパネルを並べる。パネルは、左へ滑って
              // 収納・展開する（2026-12-02）。区切りの線は、パネルと一緒に動く。
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SlidingPanel(
                    open: _panelOpen,
                    width: kBoardStatusPanelWidth + kPaneDividerWidth,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(width: kBoardStatusPanelWidth, child: panel),
                        // 他の区切り（寄合一覧など）と同じ部品。
                        const PaneDividerBox(),
                      ],
                    ),
                  ),
                  // 返信のスワイプで動くメッセージ（アイコン含む）が、左のパネルへはみ出さない
                  // よう、メッセージ画面の枠で切る（寄合のペインと同じ、2026-12-02）。
                  Expanded(child: ClipRect(child: cardView)),
                ],
              );
            },
          );
        }
        // 戻ってきた直後は、カードの読み込みが終わるまで、看板を一瞬出さない。
        if (_cardId != null && !snapshot.hasData) {
          return const SizedBox.shrink();
        }
        if (_cardId != null && snapshot.hasData) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _cardId = null;
                _panelOpen = true;
                _narrowShowPanel = false;
              });
            }
          });
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 8, 4),
              child: Row(
                children: [
                  // 戻る矢印は出さない（ユーザー指示、2026-12-05）。
                  const SizedBox(width: 12),
                  // 談論の名前は、見出しに出さない（一覧に出ている、2026-12-02）。
                  const Spacer(),
                  // 状態の箱を足す「＋」。ハンバーガーの左隣（2026-12-02）。
                  if (widget.canManage)
                    BoardHeaderIconButton(
                      icon: Icons.add,
                      onPressed: _addColumn,
                    ),
                  // 寄合と同じハンバーガーメニュー（2026-12-02）。
                  if (widget.canManage) _buildMenuButton(),
                ],
              ),
            ),
            const StyledPaneRule(),
            Expanded(
              child: _KanbanView(
                board: board,
                cards: cards,
                canManage: widget.canManage,
                s: s,
                onOpenCard: (c) => setState(() => _cardId = c.cardId),
                onAddCard: (columnId) => _addCard(columnId, cards),
                onMove: (card, columnId, index) =>
                    _moveCard(card, columnId, index, cards),
                onSavePositions: _savePositions,
                onColumnAction: _columnAction,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// リポジトリ・一対か・親のid・談論のidの組。
typedef BoardRepositoryRef = (BoardRepository, bool, String, String);

class _KanbanView extends StatefulWidget {
  const _KanbanView({
    required this.board,
    required this.cards,
    required this.canManage,
    required this.s,
    required this.onOpenCard,
    required this.onAddCard,
    required this.onMove,
    required this.onSavePositions,
    required this.onColumnAction,
  });

  final Board board;
  final List<BoardCard> cards;
  final bool canManage;
  final BoardStrings s;
  final void Function(BoardCard) onOpenCard;
  final void Function(String columnId) onAddCard;
  final void Function(BoardCard card, String columnId, int index) onMove;

  /// 箱の位置を保存する（離した時に1回。談論のメンバーなら誰でもできる）。
  final Future<void> Function(Map<String, BoardPoint> positions)
  onSavePositions;
  final void Function(BoardColumn column, String action) onColumnAction;

  @override
  State<_KanbanView> createState() => _KanbanViewState();
}

/// 看板。箱（状態）を、縦横にスクロールする広い面の上に、自由に置ける（2026-12-02）。
/// 箱は、三点リーダ以外のどこを掴んでも動かせる。位置は、談論のデータに保存され、全員に同じ配置が見える。
class _KanbanViewState extends State<_KanbanView> {
  final _horizontal = ScrollController();
  final _vertical = ScrollController();

  /// 箱を動かしている間の位置（保存が済むまで、画面の中だけ）。
  Map<String, BoardPoint>? _live;

  /// 今、掴んでいる箱。掴んでいる間は、面のスクロールを止める。
  String? _draggingId;

  /// 最後に掴んだ箱。一番手前に描く。
  String? _frontId;

  /// 掴んだ時の、箱の位置と、面のスクロール位置。動かしている間の位置は、これらから、毎回
  /// 計算する（差分を足し込まない。端で止まった分のずれが溜まって、ポインタから離れていた）。
  BoardPoint _grabStart = const BoardPoint(0, 0);
  Offset _grabScroll = Offset.zero;

  /// 面の左端で、さらに右へ引いた量（右スワイプの「戻る」へ中継する、2026-12-03）。寄合の
  /// メッセージ吹き出しが、右方向のドラッグを戻るへ中継するのと同じ。面の横スクロールが右への
  /// ドラッグを吸収する為、戻れなかった。
  double _relayDx = 0;
  InteractiveSwipeBackController? _relaying;

  /// 箱を掴んで動かしている間、右スワイプの「戻る」を止めている先（2026-12-05）。箱の移動は、
  /// ジェスチャーの競り合いに入らない生のポインタで受ける為、戻るのドラッグが同時に働いてしまう。
  InteractiveSwipeBackController? _blockedSwipeBack;

  void _blockSwipeBack() {
    if (_blockedSwipeBack != null) return;
    final swipeBack = InteractiveSwipeBackScope.maybeOf(context);
    if (swipeBack == null) return;
    _blockedSwipeBack = swipeBack..block();
    // 中継中の戻るも、始まっていれば、やめる。
    _relaying = null;
    _relayDx = 0;
  }

  void _unblockSwipeBack() {
    _blockedSwipeBack?.unblock();
    _blockedSwipeBack = null;
  }

  bool _onScrollNotification(ScrollNotification n) {
    if (n.metrics.axis != Axis.horizontal) return false;
    final swipeBack = InteractiveSwipeBackScope.maybeOf(context);
    if (swipeBack == null) return false;
    if (n is OverscrollNotification &&
        n.dragDetails != null &&
        n.overscroll < 0) {
      // 中継先が、今は受けない状態（語らい一覧が畳まれていない広い画面）なら、流さない
      // （2026-12-06）。流すと、右へ引いただけで、語らい一覧が隠れる。寄合のメッセージ吹き出し
      // （`chat_screen.dart`の`_onDragUpdate`）と同じく、引いている最中は流し続ける。
      if (!swipeBack.isGestureActive &&
          !(swipeBack.relayEnabled?.call() ?? true)) {
        return false;
      }
      // 左端（先頭）で、右へ引いている。
      _relayDx -= n.overscroll;
      _relaying = swipeBack;
      swipeBack.syncFromExternalDrag(context, _relayDx);
    } else if (_relaying != null &&
        n is ScrollUpdateNotification &&
        n.dragDetails != null) {
      // 中継中に、左へ戻した分だけ、引いた量を減らす。
      _relayDx = (_relayDx - (n.scrollDelta ?? 0)).clamp(0.0, double.infinity);
      swipeBack.syncFromExternalDrag(context, _relayDx);
    } else if (_relaying != null && n is ScrollEndNotification) {
      final relaying = _relaying!;
      _relaying = null;
      _relayDx = 0;
      relaying.endExternalDrag(context, n.dragDetails?.primaryVelocity);
    }
    return false;
  }

  @override
  void dispose() {
    _unblockSwipeBack();
    _relaying?.abandonExternalDrag();
    _relaying = null;
    _horizontal.dispose();
    _vertical.dispose();
    super.dispose();
  }

  /// 保存済みの位置（動かしている最中の位置を含まない）。
  Map<String, BoardPoint> _resolvedSaved() => resolvePositions([
    for (final c in widget.board.columns) c.id,
  ], widget.board.positions);

  Map<String, BoardPoint> _resolved() => {
    ...resolvePositions([
      for (final c in widget.board.columns) c.id,
    ], widget.board.positions),
    ...?_live,
  };

  void _dragStart(String id) {
    _blockSwipeBack();
    final all = _resolved();
    setState(() {
      _draggingId = id;
      _frontId = id;
      _live = Map.of(all);
      _grabStart = all[id] ?? const BoardPoint(0, 0);
      _grabScroll = Offset(
        _horizontal.hasClients ? _horizontal.offset : 0,
        _vertical.hasClients ? _vertical.offset : 0,
      );
    });
  }

  /// [total]は、掴んだ位置からの、ポインタの移動量の合計。面がスクロールした分も足す。
  void _dragUpdate(String id, Offset total) {
    final live = _live;
    if (live == null) return;
    final scrollNow = Offset(
      _horizontal.hasClients ? _horizontal.offset : 0,
      _vertical.hasClients ? _vertical.offset : 0,
    );
    final scrolled = scrollNow - _grabScroll;
    setState(
      () => live[id] = clampPoint(
        _grabStart.x + total.dx + scrolled.dx,
        _grabStart.y + total.dy + scrolled.dy,
      ),
    );
  }

  /// マウスのホイール（縦回転）。縦に動かせる間は、面の縦スクロールが先に受ける（内側の
  /// `Scrollable`が先に登録する）。縦に動かせない（箱が縦に収まっている）時は、ここが受けて、
  /// 横へ動かす。箱の中の一覧が動かせる時は、その一覧が先に受ける（2026-12-02）。
  void _onWheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    if (event.scrollDelta.dy.abs() <= event.scrollDelta.dx.abs()) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (e) {
      if (!_horizontal.hasClients) return;
      final position = _horizontal.position;
      final target =
          (position.pixels + (e as PointerScrollEvent).scrollDelta.dy).clamp(
            position.minScrollExtent,
            position.maxScrollExtent,
          );
      _horizontal.jumpTo(target);
    });
  }

  /// 箱を動かす操作を取り消して、元の位置へ戻す（カードのドラッグが始まった時）。
  void _dragCancel() {
    _unblockSwipeBack();
    setState(() {
      _draggingId = null;
      _live = null;
    });
  }

  Future<void> _dragEnd(String id) async {
    final moved = _live?[id];
    _unblockSwipeBack();
    setState(() => _draggingId = null);
    // 動かしていない（タップ・ボタンの押下だけ）時は、保存しない。
    if (moved == null || moved == _resolvedSaved()[id]) {
      if (mounted) setState(() => _live = null);
      return;
    }
    try {
      await widget.onSavePositions({...widget.board.positions, id: moved});
    } finally {
      // 保存した位置は、データの側に入っている。画面の中だけの位置は、もう要らない。
      if (mounted) setState(() => _live = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final grouped = groupCardsByColumn(widget.board.columns, widget.cards);
    final positions = _resolved();
    // 最後に掴んだ箱を、一番手前（最後）に描く。
    final columns = [
      for (final c in widget.board.columns)
        if (c.id != _frontId) c,
      for (final c in widget.board.columns)
        if (c.id == _frontId) c,
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = canvasSize(
          positions: positions,
          cardCounts: {
            for (final c in widget.board.columns)
              c.id: grouped[c.id]?.length ?? 0,
          },
          viewportWidth: constraints.maxWidth,
          viewportHeight: constraints.maxHeight,
        );
        // 左端で右へ引いた分を、戻るへ中継する為、端で止まる物理にする（端で跳ね返る物理では、
        // 端を越えた通知が来ない）。
        final physics = _draggingId == null
            ? const ClampingScrollPhysics()
            : const NeverScrollableScrollPhysics();
        // マウスのドラッグでも、面を動かせるようにする（標準はタッチだけ）。縦のホイールは縦、
        // Shift＋ホイール・トラックパッドの横スワイプは横へ動く。
        return Listener(
          onPointerSignal: _onWheel,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScrollNotification,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: {
                  ...ScrollConfiguration.of(context).dragDevices,
                  PointerDeviceKind.mouse,
                },
              ),
              child: SingleChildScrollView(
                controller: _vertical,
                physics: physics,
                child: SingleChildScrollView(
                  controller: _horizontal,
                  scrollDirection: Axis.horizontal,
                  physics: physics,
                  child: SizedBox(
                    width: size.width,
                    height: size.height,
                    child: Stack(
                      children: [
                        for (final column in columns)
                          // 列のidで見分ける。掴んだ箱を最前面（最後）へ並べ替えるので、鍵が無いと、
                          // 並べ替えで、位置が同じ番号の別の箱へ、掴んでいる操作（ポインタ）の
                          // 受け手が入れ替わり、別の箱が動いていた。
                          Positioned(
                            key: ValueKey('board-column-${column.id}'),
                            left: positions[column.id]!.x,
                            top: positions[column.id]!.y,
                            child: _ColumnView(
                              column: column,
                              cards: grouped[column.id] ?? const [],
                              canManage: widget.canManage,
                              s: widget.s,
                              onOpenCard: widget.onOpenCard,
                              onAddCard: () => widget.onAddCard(column.id),
                              onMove: (card, index) =>
                                  widget.onMove(card, column.id, index),
                              onAction: (action) =>
                                  widget.onColumnAction(column, action),
                              onDragStart: () => _dragStart(column.id),
                              onDragUpdate: (d) => _dragUpdate(column.id, d),
                              onDragEnd: () => _dragEnd(column.id),
                              onDragCancel: _dragCancel,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ColumnView extends ConsumerStatefulWidget {
  const _ColumnView({
    required this.column,
    required this.cards,
    required this.canManage,
    required this.s,
    required this.onOpenCard,
    required this.onAddCard,
    required this.onMove,
    required this.onAction,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.onDragCancel,
  });

  /// 箱の、三点リーダ以外のどこを掴んでも、箱を動かせる（看板の面の上の位置を変える）。
  /// [onDragUpdate]には、掴んだ位置からの、ポインタの移動量の合計を渡す。
  final VoidCallback onDragStart;
  final ValueChanged<Offset> onDragUpdate;
  final VoidCallback onDragEnd;

  /// カードのドラッグが始まった時、箱を動かす操作を取り消して、元の位置へ戻す。
  final VoidCallback onDragCancel;
  final BoardColumn column;
  final List<BoardCard> cards;
  final bool canManage;
  final BoardStrings s;
  final void Function(BoardCard) onOpenCard;
  final VoidCallback onAddCard;
  final void Function(BoardCard card, int index) onMove;
  final void Function(String action) onAction;

  @override
  ConsumerState<_ColumnView> createState() => _ColumnViewState();
}

class _ColumnViewState extends ConsumerState<_ColumnView> {
  /// カードの一覧のスクロール。箱が上限の高さを超えている間、一覧を縦にドラッグすると、箱では
  /// なく、一覧が動く（スクロールを優先する）。
  final _cardsScroll = ScrollController();

  /// 内側の部品（三点リーダ・スクロール中の一覧）が、この押下を、箱のドラッグに使わせない印。
  /// ポインタの通知は、内側から外側の順に届くので、内側が立てた印を、外側が見て、下ろす。
  bool _blocked = false;

  /// 今、箱を動かしている最中か。
  bool _dragging = false;

  /// 掴んだ時の、ポインタの画面上の位置。動きは、毎回の差分の足し算ではなく、ここからの
  /// 合計で渡す（足し算だと、箱が端で止まった分や、取りこぼした分が、ずれとして溜まる）。
  Offset _grabAt = Offset.zero;

  @override
  void dispose() {
    _cardsScroll.dispose();
    super.dispose();
  }

  bool get _listScrollable =>
      _cardsScroll.hasClients && _cardsScroll.position.maxScrollExtent > 0;

  void _onDown(PointerDownEvent e) {
    if (_blocked) {
      _blocked = false;
      _dragging = false;
      return;
    }
    _dragging = true;
    _grabAt = e.position;
    widget.onDragStart();
  }

  void _onMove(PointerMoveEvent e) {
    if (_dragging) widget.onDragUpdate(e.position - _grabAt);
  }

  void _onUp(PointerEvent e) {
    if (!_dragging) return;
    _dragging = false;
    widget.onDragEnd();
  }

  /// カードのドラッグが始まったら、箱の移動は、取り消す。
  void _cancelBoxDrag() {
    if (!_dragging) return;
    _dragging = false;
    widget.onDragCancel();
  }

  @override
  Widget build(BuildContext context) {
    final column = widget.column;
    final cards = widget.cards;
    final canManage = widget.canManage;
    final s = widget.s;
    final uiStyle = ref.watch(appUiStyleProvider);
    final brightness = Theme.of(context).brightness;
    final foreground = popupCardForeground(brightness, uiStyle);
    final body = DefaultTextStyle.merge(
      style: TextStyle(color: foreground),
      child: IconTheme.merge(
        data: IconThemeData(color: foreground),
        child: Column(
          // 箱の高さは、カードの数に合わせる（上限は、看板の高さ。超えたら、箱の中でスクロール）。
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 4, 0),
              child: Row(
                children: [
                  // 箱は、三点リーダ以外のどこを掴んでも動く。
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        '${column.name}  ${cards.length}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                  ),
                  // 列のメニュー。プルダウンは、必ず、押したまま項目へなぞって選べる部品
                  // （`PressDragMenuButton`）にする（CLAUDE.md、2026-12-02）。
                  if (canManage)
                    // 三点リーダは、箱のドラッグに使わせない。
                    Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: (_) => _blocked = true,
                      child: PressDragMenuButton<String>(
                        onSelected: widget.onAction,
                        menuWidth: 200,
                        items: [
                          PressDragMenuItem(
                            value: 'rename',
                            icon: Icons.edit_outlined,
                            label: s.rename,
                          ),
                          PressDragMenuItem(
                            value: 'delete',
                            icon: Icons.delete_outline,
                            label: s.delete,
                          ),
                        ],
                        child: IconButton(
                          tooltip: '',
                          iconSize: 20,
                          icon: const Icon(Icons.more_vert),
                          // 押下は`PressDragMenuButton`（Listener）が受ける。
                          onPressed: () {},
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Flexible(
              // 列の空いている所（末尾）へ落とすと、列の最後に入る。
              child: DragTarget<BoardCard>(
                onWillAcceptWithDetails: (_) => true,
                onAcceptWithDetails: (d) => widget.onMove(d.data, cards.length),
                builder: (context, candidate, _) => Listener(
                  behavior: HitTestBehavior.translucent,
                  // 一覧が縦にスクロールできる間は、その上の押下は、一覧のスクロールに使う。
                  onPointerDown: (_) {
                    if (_listScrollable) _blocked = true;
                  },
                  child: ListView(
                    controller: _cardsScroll,
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                    children: [
                      for (final (i, card) in cards.indexed)
                        DragTarget<BoardCard>(
                          onWillAcceptWithDetails: (d) =>
                              d.data.cardId != card.cardId,
                          // カードの上へ落とすと、そのカードの前に入る。
                          onAcceptWithDetails: (d) => widget.onMove(d.data, i),
                          builder: (context, candidate, _) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _DraggableCard(
                              card: card,
                              s: s,
                              highlight: candidate.isNotEmpty,
                              onTap: () => widget.onOpenCard(card),
                              onDragStarted: _cancelBoxDrag,
                            ),
                          ),
                        ),
                      TextButton.icon(
                        onPressed: widget.onAddCard,
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(s.addCard),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    // 列の面は、UIスタイルに合わせる。劇画は黒い面にギザギザの太線、版画は太枠と硬い影、
    // チョークは手描きの枠、紙肌はへこんだ面、フラット・ガラスは中立の面に細い線
    // （ポップアップのカードと同じ装飾、2026-12-02）。
    // 高さの変化（カードの追加・削除・移動）は、滑らかに伸び縮みさせる。
    final box = uiStyle == AppUiStyle.gekiga
        ? Container(
            width: 270,
            margin: const EdgeInsets.only(right: 12),
            child: GekigaRectBox(child: body),
          )
        : Container(
            width: 270,
            margin: const EdgeInsets.only(right: 12),
            decoration: popupCardDecoration(
              context,
              brightness,
              uiStyle,
              radius: 12,
            ),
            child: body,
          );
    // 高さは、カードの数に合わせる。10件を超えたら、上限の高さで止まり、箱の中でスクロールする。
    // 箱のどこを掴んでも動かせる（三点リーダ・スクロール中の一覧を除く）。面のスクロールの掴みと
    // 取り合わないよう、生のポインタで受ける（掴んでいる間、面のスクロールは止まる）。
    return MouseRegion(
      cursor: SystemMouseCursors.grab,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _onDown,
        onPointerMove: _onMove,
        onPointerUp: _onUp,
        onPointerCancel: _onUp,
        child: AnimatedSize(
          alignment: Alignment.topCenter,
          duration: slideDuration,
          curve: Curves.easeOutCubic,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: kBoardColumnMaxHeight),
            child: box,
          ),
        ),
      ),
    );
  }
}

class _DraggableCard extends StatelessWidget {
  const _DraggableCard({
    required this.card,
    required this.s,
    required this.highlight,
    required this.onTap,
    this.onDragStarted,
    this.selected = false,
  });

  /// 開いているカード。アクセントカラーで塗り潰す。
  final bool selected;

  final BoardCard card;
  final BoardStrings s;
  final bool highlight;
  final VoidCallback onTap;

  /// カードのドラッグが始まった時（箱を動かす操作の取り消しに使う）。
  final VoidCallback? onDragStarted;

  @override
  Widget build(BuildContext context) {
    final tile = _CardTile(
      card: card,
      s: s,
      highlight: highlight,
      onTap: onTap,
      selected: selected,
    );
    return LongPressDraggable<BoardCard>(
      data: card,
      delay: const Duration(milliseconds: 150),
      onDragStarted: onDragStarted,
      feedback: Material(
        type: MaterialType.transparency,
        child: SizedBox(
          width: 250,
          child: Opacity(
            opacity: 0.9,
            child: _CardTile(
              card: card,
              s: s,
              highlight: false,
              onTap: null,
              selected: selected,
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: tile),
      child: tile,
    );
  }
}

class _CardTile extends ConsumerWidget {
  const _CardTile({
    required this.card,
    required this.s,
    required this.highlight,
    required this.onTap,
    this.selected = false,
  });

  final BoardCard card;
  final BoardStrings s;
  final bool highlight;
  final VoidCallback? onTap;

  /// 開いているカード（メッセージ画面に出ているカード）。語らい・寄合の一覧の選択中と同じく、
  /// アクセントカラーで塗り潰す（劇画は、白地に黒字へ反転。2026-12-02）。
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uiStyle = ref.watch(appUiStyleProvider);
    final brightness = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final accent = scheme.primary;
    // 面と文字の色は、寄合一覧のブロック（`room_list_pane.dart`）と同じ作りに揃える（2026-12-05）。
    // 劇画は、黒い列に白い札。選択中は白地に黒字から反転する。
    final Color ink = switch (uiStyle) {
      AppUiStyle.gekiga => selected ? Colors.black : GekigaColors.onPanel,
      AppUiStyle.glass => scheme.onSurfaceVariant,
      _ => selected ? scheme.onPrimary : scheme.onSurface,
    };
    final radius = uiStyle == AppUiStyle.gekiga ? 2.0 : 12.0;
    final inner = Material(
      type: MaterialType.transparency,
      // `Material`は、中の文字の既定の色を、テーマの本文の色へ戻す。外側の
      // `DefaultTextStyle`の色（アクセントカラー上の反対色など）が効かなくなる為、
      // ここで、同じ色を渡す（2026-12-02）。
      textStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(color: ink),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(card.title, maxLines: 3, overflow: TextOverflow.ellipsis),
              if (card.replyCount > 0) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.chat_bubble_outline, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      s.repliesCount(card.replyCount),
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: ink),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
    final Widget face = switch (uiStyle) {
      AppUiStyle.gekiga => Container(
        decoration: BoxDecoration(
          color: selected ? GekigaColors.onPanel : GekigaColors.panel,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: GekigaColors.onPanel, width: 2),
        ),
        child: inner,
      ),
      AppUiStyle.glass => GlassSurface(
        variant: GlassVariant.card,
        borderRadius: BorderRadius.circular(radius),
        accentColorOverride: selected ? accent : null,
        child: Material(
          color: selected ? accent.withValues(alpha: 0.45) : Colors.transparent,
          child: inner,
        ),
      ),
      // 版画・チョーク: 太枠と硬い影（チョークは、チョークの線）。幅は縮めず、いっぱいに広げる。
      AppUiStyle.block || AppUiStyle.chalk => Padding(
        padding: const EdgeInsets.only(right: 4, bottom: 4),
        child: blockMaterialBox(
          context,
          radius: radius,
          color: selected
              ? accent
              : (brightness == Brightness.light
                    ? Colors.white
                    : scheme.surface),
          child: inner,
        ),
      ),
      AppUiStyle.kinari => KinariTileFrame(
        selected: selected,
        radius: radius,
        child: inner,
      ),
      AppUiStyle.flat => Material(
        color: selected ? accent : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: accent),
        ),
        clipBehavior: Clip.antiAlias,
        child: inner,
      ),
    };
    // ドラッグの落とし先は、アクセントカラーの太い枠（面の上に重ねる）。
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: highlight ? Border.all(color: accent, width: 3) : null,
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: ink),
        child: IconTheme.merge(
          data: IconThemeData(color: ink),
          child: face,
        ),
      ),
    );
  }
}

/// カードの状態（列）を選ぶプルダウン。見た目は、ポップアップのカードと同じ装飾（UIスタイルごと）。
class _StatusPullDown extends ConsumerWidget {
  const _StatusPullDown({
    required this.columns,
    required this.current,
    required this.onSelected,
  });

  final List<BoardColumn> columns;
  final BoardColumn current;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uiStyle = ref.watch(appUiStyleProvider);
    final brightness = Theme.of(context).brightness;
    final foreground = popupCardForeground(brightness, uiStyle);
    return PressDragMenuButton<String>(
      items: [
        for (final c in columns)
          PressDragMenuItem(
            value: c.id,
            icon: c.id == current.id
                ? Icons.check_circle
                : Icons.radio_button_unchecked,
            label: c.name,
          ),
      ],
      onSelected: onSelected,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
        decoration: popupCardDecoration(
          context,
          brightness,
          uiStyle,
          radius: 20,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.flag_outlined, size: 16, color: foreground),
            const SizedBox(width: 6),
            Text(
              current.name,
              style: TextStyle(color: foreground, fontWeight: FontWeight.bold),
            ),
            Icon(Icons.arrow_drop_down, size: 22, color: foreground),
          ],
        ),
      ),
    );
  }
}

/// カードの詳細。題名・列・返信の会話（寄合と同じ`ChatScreen`）を出す。
class BoardCardView extends ConsumerWidget {
  const BoardCardView({
    required this.board,
    required this.card,
    required this.isDm,
    required this.currentUser,
    required this.canManage,
    required this.panelOpen,
    required this.onTogglePanel,
    super.key,
  });

  final Board board;
  final BoardCard card;
  final bool isDm;
  final AppUser currentUser;
  final bool canManage;

  /// 左の状態のパネルが開いているか。見出しの左端のボタンのアイコンに使う。
  final bool panelOpen;
  final VoidCallback onTogglePanel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(boardStringsProvider);
    final repo = ref.watch(boardRepositoryProvider);
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final canDelete = canManage || card.createdBy == currentUser.userId;
    final currentColumn =
        board.columns.where((c) => c.id == card.columnId).firstOrNull ??
        (board.columns.isEmpty ? null : board.columns.first);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 8, 4),
          child: Row(
            children: [
              // 戻る矢印は出さない（ユーザー指示、2026-12-02）。代わりに、左の状態のパネルの
              // 開閉ボタン（パネルの「看板へ戻る」から看板へ戻る）。
              BoardHeaderIconButton(
                // 開いている間は塗りのアイコン、閉じている間は線のアイコン。
                icon: panelOpen
                    ? Icons.view_sidebar
                    : Icons.view_sidebar_outlined,
                onPressed: onTogglePanel,
              ),
              // カードの題名は、見出しに出さない（左の列に出ている、2026-12-02）。
              const Spacer(),
              // 状態（列）の選択は、押したまま項目へなぞって選べるプルダウン（寄合の「＋」と同じ
              // 部品）。今の状態を、右端の矢印付きの箱に出し、開いた一覧では、今の状態に
              // チェックを付ける（2026-12-02）。
              if (currentColumn != null)
                _StatusPullDown(
                  columns: board.columns,
                  current: currentColumn,
                  onSelected: (columnId) => repo.moveCard(
                    isDm: isDm,
                    parentId: board.parentId,
                    boardId: board.boardId,
                    cardId: card.cardId,
                    columnId: columnId,
                    order: card.order,
                  ),
                ),
              if (canDelete)
                BoardHeaderIconButton(
                  icon: Icons.delete_outline,
                  onPressed: () async {
                    final ok = await confirmBoardDelete(
                      context,
                      isGlass: isGlass,
                      s: s,
                      message: s.deleteCardConfirm,
                    );
                    if (!ok) return;
                    await repo.deleteCard(
                      isDm: isDm,
                      parentId: board.parentId,
                      boardId: board.boardId,
                      cardId: card.cardId,
                    );
                  },
                ),
            ],
          ),
        ),
        const StyledPaneRule(),
        Expanded(
          child: ChatScreen(
            key: ValueKey('board-card-${card.cardId}'),
            hideToolbarRule: true,
            title: card.title,
            currentUserId: currentUser.userId,
            isDm: isDm,
            // 返信は、寄合の機能（アルバム・ノート・予定・送信予約・既読）に紐づけない。
            forceShowSenderInfo: true,
            readReceiptsEnabled: false,
            messagesStream: repo.watchReplies(
              isDm: isDm,
              parentId: board.parentId,
              boardId: board.boardId,
              cardId: card.cardId,
            ),
            // 段階1は、最新の50件だけ（古い返信の読み込みは段階2）。
            hasMoreHistory: false,
            onSend:
                (
                  content, {
                  silent = false,
                  replyTo,
                  mentions = MessageMentions.none,
                  sendAt,
                }) => repo.sendReply(
                  isDm: isDm,
                  parentId: board.parentId,
                  boardId: board.boardId,
                  cardId: card.cardId,
                  senderId: currentUser.userId,
                  senderRhingSeed: currentUser.rhingSeed,
                  content: content,
                  replyTo: replyTo,
                ),
          ),
        ),
      ],
    );
  }
}

/// 談論・カード画面の見出しのアイコンボタン。UIスタイルごとのアイコンの箱（寄合のハンバーガーと
/// 同じ）で出す（2026-12-02）。ハンバーガー、左のパネルの開閉、カードの削除で共用する。
class BoardHeaderIconButton extends ConsumerWidget {
  const BoardHeaderIconButton({
    required this.icon,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uiStyle = ref.watch(appUiStyleProvider);
    return IconButton(
      tooltip: '',
      icon: switch (uiStyle) {
        AppUiStyle.gekiga => GekigaIconBadge(
          icon: icon,
          size: 32,
          seed: gekigaToolbarIconSeed,
        ),
        AppUiStyle.glass => GlassIconBadge(icon: icon, size: 32, opaque: true),
        AppUiStyle.block || AppUiStyle.chalk => BlockIconBadge(icon: icon),
        AppUiStyle.flat => FlatIconBadge(icon: icon),
        AppUiStyle.kinari => KinariIconBadge(icon: icon),
      },
      onPressed: onPressed,
    );
  }
}

/// 左の状態のパネルの幅。
const double kBoardStatusPanelWidth = 300;

/// [child]を、左へ滑らせて、収納・展開する（幅を0↔[width]で動かし、はみ出す分は切る）。最初に
/// 現れる時も、左から滑って入る。動きは、寄合一覧の出入りと同じ（`_RoomPaneEntry`）。
class _SlidingPanel extends StatelessWidget {
  const _SlidingPanel({
    required this.open,
    required this.width,
    required this.child,
  });

  final bool open;
  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      // 最初の表示は、0から開く。以降は、今の値から、開閉の値へ動く。
      tween: Tween<double>(begin: 0, end: open ? 1 : 0),
      duration: slideDuration,
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => ClipRect(
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: t,
          child: Transform.translate(
            offset: Offset(-(1 - t) * width, 0),
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
      child: child,
    );
  }
}

/// カードを開いている時の、左の状態のパネル（2026-12-02）。全ての状態を縦に並べ、見出しを押すと
/// 展開・収納する。展開した状態のカードを押すと、右のメッセージ画面が、そのカードに切り替わる。
/// カードをドラッグして、別の状態へ移せる。
class BoardStatusPanel extends ConsumerStatefulWidget {
  const BoardStatusPanel({
    required this.board,
    required this.cards,
    required this.selectedCardId,
    required this.openedColumnId,
    required this.canManage,
    required this.s,
    required this.onOpenCard,
    required this.onAddCard,
    required this.onMove,
    required this.onBack,
    this.onClose,
    super.key,
  });

  final Board board;
  final List<BoardCard> cards;
  final String selectedCardId;

  /// 開いているカードが入っている状態。最初から展開する。
  final String openedColumnId;
  final bool canManage;
  final BoardStrings s;
  final void Function(BoardCard) onOpenCard;
  final void Function(String columnId) onAddCard;
  final void Function(BoardCard card, String columnId, int index) onMove;
  final VoidCallback onBack;

  /// 狭い画面で、パネルを閉じて、メッセージ画面へ戻る。nullなら、ボタンを出さない。
  final VoidCallback? onClose;

  @override
  ConsumerState<BoardStatusPanel> createState() => _BoardStatusPanelState();
}

class _BoardStatusPanelState extends ConsumerState<BoardStatusPanel> {
  late final Set<String> _expanded = {widget.openedColumnId};

  @override
  void didUpdateWidget(covariant BoardStatusPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 開いているカードが、別の状態へ移った時は、その状態を展開する。
    if (oldWidget.openedColumnId != widget.openedColumnId) {
      _expanded.add(widget.openedColumnId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final grouped = groupCardsByColumn(widget.board.columns, widget.cards);
    // 選択の動きの並び。状態の順に、全てのカードを1列に並べた番号（収納中の状態のカードも数える）。
    final order = <String>[
      for (final column in widget.board.columns)
        for (final card in grouped[column.id] ?? const <BoardCard>[])
          card.cardId,
    ];
    final indexOf = {for (final (i, id) in order.indexed) id: i};
    final selectedIndex = order.indexOf(widget.selectedCardId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              if (widget.onClose != null)
                BoardHeaderIconButton(
                  icon: Icons.view_sidebar,
                  onPressed: widget.onClose!,
                ),
              // 「看板へ戻る」は、箱（ブロック）にする。面は、状態の箱と同じ（UIスタイルごと）。
              // 箱の横幅は、文字に合わせる（パネルの幅を超える時は、文字を省略する）。
              Flexible(
                child: _BackBlock(
                  label: widget.s.backToBoard,
                  onTap: widget.onBack,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            // 左右の余白は、看板に並べた時と同じ（左6・右は区切りの箱が持つ）。
            padding: const EdgeInsets.fromLTRB(6, 4, 6, 12),
            children: [
              // 開いているカードの選択の動き（設定>使い心地）を、状態をまたいで、1つの並びとして
              // 出す（2026-12-05）。一覧と一緒に動くよう、並びは、一覧の中に置く。
              LiquidTileGroup(
                itemCount: order.length,
                selectedIndex: selectedIndex < 0 ? null : selectedIndex,
                itemIds: order,
                ringRadius: 10,
                ringOutlineOnly: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final column in widget.board.columns)
                      _PanelSection(
                        column: column,
                        cards: grouped[column.id] ?? const [],
                        indexOf: indexOf,
                        expanded: _expanded.contains(column.id),
                        s: widget.s,
                        onToggle: () => setState(() {
                          if (!_expanded.remove(column.id)) {
                            _expanded.add(column.id);
                          }
                        }),
                        onOpenCard: widget.onOpenCard,
                        onAddCard: () => widget.onAddCard(column.id),
                        onMove: (card, index) =>
                            widget.onMove(card, column.id, index),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 状態のパネルの、状態1つぶんの箱。見出しを押すと、カードの一覧が展開・収納し、箱の高さが
/// 滑らかに伸び縮みする。箱の面は、看板の列と同じ（UIスタイルごと）。
class _PanelSection extends ConsumerWidget {
  const _PanelSection({
    required this.column,
    required this.cards,
    required this.expanded,
    required this.indexOf,
    required this.s,
    required this.onToggle,
    required this.onOpenCard,
    required this.onAddCard,
    required this.onMove,
  });

  final BoardColumn column;
  final List<BoardCard> cards;
  final bool expanded;

  /// カードidから、選択の動きの並び（[LiquidTileGroup]）の番号。
  final Map<String, int> indexOf;
  final BoardStrings s;
  final VoidCallback onToggle;
  final void Function(BoardCard) onOpenCard;
  final VoidCallback onAddCard;
  final void Function(BoardCard card, int index) onMove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uiStyle = ref.watch(appUiStyleProvider);
    final brightness = Theme.of(context).brightness;
    final foreground = popupCardForeground(brightness, uiStyle);
    final body = DefaultTextStyle.merge(
      style: TextStyle(color: foreground),
      child: IconTheme.merge(
        data: IconThemeData(color: foreground),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${column.name}  ${cards.length}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0,
                      duration: slideDuration,
                      curve: Curves.easeOutCubic,
                      child: const Icon(Icons.expand_more, size: 22),
                    ),
                  ],
                ),
              ),
            ),
            _Collapsible(
              open: expanded,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, card) in cards.indexed)
                      DragTarget<BoardCard>(
                        onWillAcceptWithDetails: (d) =>
                            d.data.cardId != card.cardId,
                        // カードの上へ落とすと、そのカードの前に入る。
                        onAcceptWithDetails: (d) => onMove(d.data, i),
                        builder: (context, candidate, _) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: LiquidTile(
                            // カードは幅いっぱいの箱。動いている間も、幅を保つ（2026-12-05）。
                            fill: true,
                            index: indexOf[card.cardId] ?? i,
                            builder: (context, sel) => _DraggableCard(
                              card: card,
                              s: s,
                              highlight: candidate.isNotEmpty,
                              selected: sel,
                              onTap: () => onOpenCard(card),
                            ),
                          ),
                        ),
                      ),
                    TextButton.icon(
                      onPressed: onAddCard,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(s.addCard),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    final box = uiStyle == AppUiStyle.gekiga
        ? GekigaRectBox(child: body)
        : DecoratedBox(
            decoration: popupCardDecoration(
              context,
              brightness,
              uiStyle,
              radius: 12,
            ),
            child: body,
          );
    // 見出しの上へ落とすと、その状態の末尾へ入る。
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DragTarget<BoardCard>(
        onWillAcceptWithDetails: (_) => true,
        onAcceptWithDetails: (d) => onMove(d.data, cards.length),
        builder: (context, candidate, _) => box,
      ),
    );
  }
}

/// [child]を、高さで、滑らかに展開・収納する（2026-12-02）。収納の間も、中身を残したまま、
/// 高さを縮めて切る（中身を先に消して、空の箱だけが縮むことが無いように）。
class _Collapsible extends StatelessWidget {
  const _Collapsible({required this.open, required this.child});

  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: open ? 1 : 0),
      duration: slideDuration,
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        // 完全に収納したら、中身は作らない（描画の負荷・ドラッグの受け手を残さない）。
        if (t == 0) return const SizedBox(width: double.infinity);
        return ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: t,
            child: Opacity(opacity: t, child: child),
          ),
        );
      },
      child: child,
    );
  }
}

/// パネルの上端の「看板へ戻る」の箱。状態の箱と同じ面（UIスタイルごと。劇画は黒い面にギザギザの
/// 太線、版画は太枠と硬い影、チョークは手描きの枠、紙肌はへこんだ面、フラット・ガラスは中立の面に
/// 細い線）で、全幅。押すと、波紋と、手のカーソル。
class _BackBlock extends ConsumerWidget {
  const _BackBlock({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uiStyle = ref.watch(appUiStyleProvider);
    final brightness = Theme.of(context).brightness;
    final foreground = popupCardForeground(brightness, uiStyle);
    final content = Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: foreground, fontWeight: FontWeight.bold),
            child: IconTheme.merge(
              data: IconThemeData(color: foreground),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.view_kanban_outlined, size: 18),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: uiStyle == AppUiStyle.gekiga
          ? GekigaRectBox(child: content)
          : DecoratedBox(
              decoration: popupCardDecoration(
                context,
                brightness,
                uiStyle,
                radius: 12,
              ),
              child: content,
            ),
    );
  }
}
