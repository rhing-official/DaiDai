import '../../theme/slant/slant_theme.dart';
import '../../widgets/preserved_motion.dart';
import '../../utils/attachment_upload.dart';
import '../../utils/auto_dismiss_banner.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';
import '../../providers/chat_name_line_enabled_provider.dart';
import '../../providers/board_memory.dart';
import '../../models/conversation_prefs.dart';
import '../../providers/conversation_prefs_providers.dart';
import '../../widgets/pane_visibility.dart';
import '../../widgets/unread_badge.dart';
import '../../utils/system_overlay.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/board_strings.dart';
import '../calendar/date_time_pick.dart';
import '../../l10n/vocabulary.dart';
import '../../models/app_ui_style.dart';
import '../../models/app_user.dart';
import '../../models/board.dart';
import '../../models/group.dart';
import '../../models/group_role.dart';
import '../../models/message.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/repository_providers.dart';
import '../../providers/selection_motion_provider.dart'
    show selectionFlickerProvider;
import '../../repositories/board_repository.dart';
import '../../providers/user_providers.dart';
import '../../utils/board_order.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/dialog_keyboard_shortcuts.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../widgets/pane_modal_popup.dart';
import '../../theme/gekiga/gekiga_colors.dart';
import '../../widgets/gekiga/gekiga_panel_box.dart'
    show kGekigaBoxThicknessBase;
import '../../widgets/gekiga/gekiga_rect_box.dart';
import '../../widgets/gekiga/monochrome_box.dart';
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
import '../../widgets/pane_divider_box.dart';
import '../../widgets/vertical_edge_fade.dart';
import '../../widgets/liquid_tile_group.dart';
import '../../widgets/ring_list_scope.dart';
import '../../widgets/press_drag_menu.dart';
import '../chat/chat_screen.dart';
import '../chat/chat_name_line.dart';
import '../../widgets/app_text_context_menu.dart';
import '../../theme/gekiga/gekiga_theme.dart';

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
      contextMenuBuilder: appTextContextMenu,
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
              contextMenuBuilder: appTextContextMenu,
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
  late final String _memoryKey =
      'boards/${widget.currentUser.userId}/${widget.parentId}';

  late final Stream<List<Board>> _boards = ref
      .read(boardMemoryProvider)
      .remember(
        _memoryKey,
        ref
            .read(boardRepositoryProvider)
            .watchBoards(
              isDm: widget.isDm,
              parentId: widget.parentId,
              userId: widget.currentUser.userId,
            ),
      );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Board>>(
      initialData: ref.read(boardMemoryProvider).recall(_memoryKey),
      stream: _boards,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final board = snapshot.data!
            .where((b) => b.boardId == widget.boardId)
            .firstOrNull;
        if (board == null) {
          // 覚えの値には、後から作った談論が無いので、届くまで待つ。
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox.shrink();
          }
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

/// 談論ごとの、別の項目へ移る為に、左の看板を収納している最中か。
class BoardLeavingNotifier extends Notifier<bool> {
  BoardLeavingNotifier(this.boardId);

  final String boardId;

  @override
  bool build() => false;

  void set(bool leaving) => state = leaving;
}

final boardLeavingProvider =
    NotifierProvider.family<BoardLeavingNotifier, bool, String>(
      BoardLeavingNotifier.new,
    );

/// 収納している最中の、行き先のメンバー。名前の行の人数とアイコンを、収納と同時に動かす為
/// （2026-12-08）。nullは、談論のメンバーのまま。
class BoardNextMembersNotifier extends Notifier<List<String>?> {
  BoardNextMembersNotifier(this.boardId);

  final String boardId;

  @override
  List<String>? build() => null;

  void set(List<String>? memberIds) => state = memberIds;
}

final boardNextMembersProvider =
    NotifierProvider.family<BoardNextMembersNotifier, List<String>?, String>(
      BoardNextMembersNotifier.new,
    );

/// 談論から別の寄合・談論・お触れへ移る時に、左の看板を、先に、左へ収納してから、[leave]で
/// 切り替える（2026-12-02）。カードを開いていない時や、横画面で自動で選んだカードの時も収納する
/// （2026-12-08）。看板が出ていない（狭い画面・収納済み）時は、待たずに、すぐ[leave]。
Future<void> leaveBoardWithCollapse(
  WidgetRef ref,
  String? boardId,
  VoidCallback leave, {
  List<String>? nextMemberIds,
}) async {
  if (boardId == null ||
      !ref.read(boardPanelOpenProvider(boardId)) ||
      !ref.read(boardPaneWideProvider(boardId))) {
    leave();
    return;
  }
  final leaving = ref.read(boardLeavingProvider(boardId).notifier);
  final next = ref.read(boardNextMembersProvider(boardId).notifier);
  next.set(nextMemberIds?.isEmpty ?? true ? null : nextMemberIds);
  leaving.set(true);
  await Future<void>.delayed(slideDuration);
  leave();
  leaving.set(false);
  next.set(null);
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

  /// 横画面で、自動で選んだカード。利用者が選んだ`_cardId`とは別に持つ。
  String? _autoCardId;

  /// 狭い画面で、メッセージ画面の代わりに、状態のパネルを全幅で出しているか。
  bool _narrowShowPanel = false;

  /// 開いているカード。談論から出て（別の寄合へ移る・別の画面へ行く）戻っても、元の画面になるよう、
  /// 画面の外（談論ごとの記憶）に持つ（2026-12-02）。
  String? get _cardId =>
      ref.read(boardOpenCardIdProvider(widget.board.boardId));
  set _cardId(String? v) =>
      ref.read(boardOpenCardIdProvider(widget.board.boardId).notifier).set(v);

  late final String _cardsKey =
      'cards/${widget.currentUser.userId}/${widget.board.boardId}';

  late final Stream<List<BoardCard>> _cards = ref
      .read(boardMemoryProvider)
      .remember(
        _cardsKey,
        ref
            .read(boardRepositoryProvider)
            .watchCards(
              isDm: widget.isDm,
              parentId: widget.board.parentId,
              boardId: widget.board.boardId,
            ),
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
    await _saveColumns([
      ...widget.board.columns,
      BoardColumn(id: id, name: name),
    ]);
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
          showAutoDismissBanner(context, message: s.lastColumnCannotDelete);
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
      context,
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

  bool _unreadResetPending = false;

  /// 開いているカードの未読の返信を、見ている間はすぐ既読にする（2026-12-10）。裏に隠れているだけの
  /// 画面は、既読にしない。
  void _resetCardUnreadWhileViewing(String cardId, int count) {
    if (count <= 0 || _unreadResetPending || !PaneVisibility.of(context)) {
      return;
    }
    _unreadResetPending = true;
    Future.microtask(() async {
      try {
        await ref
            .read(conversationPrefsRepositoryProvider)
            .setLastRead(
              userId: widget.currentUser.userId,
              conversationId: widget.board.parentId,
              roomId: boardCardUnreadKey(widget.board.boardId, cardId),
            );
      } catch (_) {
        // 失敗しても、次の未読数の変化・再構築で、もう一度試す。
      } finally {
        _unreadResetPending = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(boardStringsProvider);
    final board = widget.board;
    ref.watch(boardPanelOpenProvider(board.boardId));
    // カードごとの未読の返信（看板のカードの件数、2026-12-10）。
    final cardUnread = boardCardUnreadOf(
      ref
              .watch(conversationPrefsProvider(widget.currentUser.userId))
              .value?[board.parentId]
              ?.unreadByRoom ??
          const {},
      board.boardId,
    );
    // 別の項目へ移る時の収納は、外から指示される為、購読して、再構築する。
    final leaving = ref.watch(boardLeavingProvider(board.boardId));
    return StreamBuilder<List<BoardCard>>(
      initialData: ref.read(boardMemoryProvider).recall(_cardsKey),
      stream: _cards,
      builder: (context, snapshot) {
        final cards = snapshot.data ?? const <BoardCard>[];
        final manualOpened = _cardId == null
            ? null
            : cards.where((c) => c.cardId == _cardId).firstOrNull;
        // 戻ってきた直後は、カードの読み込みが終わるまで、看板を一瞬出さない。
        if (_cardId != null && !snapshot.hasData) {
          return const SizedBox.shrink();
        }
        // 開いていたカードが消えていた時は、カードを開いていない状態へ戻す。
        if (_cardId != null && manualOpened == null) {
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
        return _CardUnreadScope(
          unread: cardUnread,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 720;
              // 横画面は、何も選んでいない時、進行中の先頭のカードを自動で選ぶ（2026-12-07）。
              // 縦画面は、利用者が選んだカードだけを開く。自動の選択は、画面の記憶へ書かない。
              final autoOpened =
                  wide && manualOpened == null && snapshot.hasData
                  ? cards.where((c) => c.cardId == _autoCardId).firstOrNull ??
                        pickInitialBoardCard(board, cards)
                  : null;
              if (wide && manualOpened == null)
                _autoCardId = autoOpened?.cardId;
              final opened = manualOpened ?? autoOpened;
              // 開いているカードの返信は、届いた分をすぐ既読にする（お触れ・寄合と同じ）。
              if (opened != null) {
                _resetCardUnreadWhileViewing(
                  opened.cardId,
                  cardUnread[opened.cardId] ?? 0,
                );
              }
              final wideNotifier = ref.read(
                boardPaneWideProvider(board.boardId).notifier,
              );
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => wideNotifier.set(wide),
              );
              final cardView = opened == null
                  ? null
                  : BoardCardView(
                      board: board,
                      card: opened,
                      isDm: widget.isDm,
                      currentUser: widget.currentUser,
                      canManage: widget.canManage,
                      panelOpen: wide ? _panelOpen : _narrowShowPanel,
                      leaving: leaving,
                      leavingMemberIds: ref.watch(
                        boardNextMembersProvider(board.boardId),
                      ),
                      onTogglePanel: () => setState(() {
                        if (wide) {
                          _panelOpen = !_panelOpen;
                        } else {
                          _narrowShowPanel = !_narrowShowPanel;
                        }
                      }),
                    );
              final openedColumn = opened == null
                  ? null
                  : board.columns
                            .where((c) => c.id == opened.columnId)
                            .firstOrNull ??
                        board.columns.firstOrNull;
              // 看板。談論を開くと、まずこれを出す（2026-12-06）。状態ごとの区画に、カードを縦に並べる。
              final panel = BoardStatusPanel(
                board: board,
                cards: cards,
                selectedCardId: opened?.cardId,
                openedColumnId: openedColumn?.id,
                canManage: widget.canManage,
                s: s,
                onOpenCard: (c) => setState(() {
                  _cardId = c.cardId;
                  _narrowShowPanel = false;
                }),
                onAddCard: (columnId) => _addCard(columnId, cards),
                onMove: (card, columnId, index) =>
                    _moveCard(card, columnId, index, cards),
                onAddColumn: widget.canManage ? _addColumn : null,
                menuButton: widget.canManage ? _buildMenuButton() : null,
                onColumnAction: _columnAction,
                onReorderColumns: _saveColumns,
                // 狭い画面で、カードを開いている時は、メッセージ画面へ戻るボタンを持つ。
                onClose: !wide && opened != null
                    ? () => setState(() => _narrowShowPanel = false)
                    : null,
              );
              // 狭い画面は、看板を全幅で出す。カードを開いている時は、メッセージ画面と切り替える。
              if (!wide) {
                return opened == null || _narrowShowPanel ? panel : cardView!;
              }
              // 広い画面は、左に看板、右にメッセージ画面を並べる。カードを開くまで、右は空。看板は、
              // 左へ滑って収納・展開する（2026-12-02）。区切りの線は、看板と一緒に動く。
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SlidingPanel(
                    open: !leaving && (opened == null || _panelOpen),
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
                  // 返信のスワイプで動くメッセージ（アイコン含む）が、左の看板へはみ出さない
                  // よう、メッセージ画面の枠で切る（寄合のペインと同じ、2026-12-02）。
                  Expanded(
                    child: cardView == null
                        ? const SizedBox.shrink()
                        : ClipRect(child: cardView),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

/// リポジトリ・一対か・親のid・談論のidの組。
typedef BoardRepositoryRef = (BoardRepository, bool, String, String);

/// ドラッグボタン。寄合一覧の並べ替え（`room_list_pane.dart`）と同じアイコンと大きさ。
const Widget _kDragHandleIcon = Icon(Icons.drag_indicator, size: 18);

/// ドラッグボタンだけから、すぐにドラッグを始める。落とし先の判定は[_BoardStatusPanelState]が
/// 指の座標から行うので、`DragTarget`は使わない。
class _DragHandle extends StatelessWidget {
  const _DragHandle({
    required this.anchorKey,
    required this.feedback,
    required this.onStarted,
    required this.onUpdate,
    required this.onEnd,
  });

  /// 指に付けて動かす見た目の元。押した位置の、この箱の中での座標を保つ。
  final GlobalKey anchorKey;
  final WidgetBuilder feedback;
  final VoidCallback onStarted;
  final ValueChanged<Offset> onUpdate;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    return Draggable<Object>(
      data: anchorKey,
      dragAnchorStrategy: (_, _, position) {
        final box = anchorKey.currentContext?.findRenderObject() as RenderBox?;
        return box?.globalToLocal(position) ?? Offset.zero;
      },
      feedback: Material(
        type: MaterialType.transparency,
        child: Opacity(opacity: 0.9, child: Builder(builder: feedback)),
      ),
      onDragStarted: onStarted,
      onDragUpdate: (details) => onUpdate(details.globalPosition),
      // 受け手が無いので、どの終わり方もここに来る。ドラッグ中にこのボタンが消えても呼ばれる。
      onDraggableCanceled: (_, _) => onEnd(),
      child: _kDragHandleIcon,
    );
  }
}

/// 看板のカードごとの未読の返信の件数（カードのid→件数）を、カードのタイルへ渡す。
class _CardUnreadScope extends InheritedWidget {
  const _CardUnreadScope({required this.unread, required super.child});

  final Map<String, int> unread;

  static int of(BuildContext context, String cardId) =>
      context
          .dependOnInheritedWidgetOfExactType<_CardUnreadScope>()
          ?.unread[cardId] ??
      0;

  @override
  bool updateShouldNotify(_CardUnreadScope oldWidget) =>
      !mapEquals(unread, oldWidget.unread);
}

class _CardTile extends ConsumerWidget {
  const _CardTile({
    required this.conversationId,
    required this.card,
    required this.s,
    required this.handle,
    required this.onTap,
    this.selected = false,
  });

  final String conversationId;
  final BoardCard card;
  final BoardStrings s;

  /// 題名の左のドラッグボタン。
  final Widget handle;
  final VoidCallback? onTap;

  /// 開いているカード（メッセージ画面に出ているカード）。語らい・寄合の一覧の選択中と同じく、
  /// アクセントカラーで塗り潰す（劇画は、白地に黒字へ反転。2026-12-02）。
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uiStyle = ref.watch(appUiStyleProvider);
    final unread = _CardUnreadScope.of(context, card.cardId);
    final brightness = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final accent = scheme.primary;
    // 面と文字の色は、寄合一覧のブロック（`room_list_pane.dart`）と同じ作りに揃える（2026-12-05）。
    // 劇画は、黒い列に白い札。選択中は白地に黒字から反転する。
    final Color ink = switch (uiStyle) {
      AppUiStyle.gekiga => selected ? Colors.black : gekigaTextColor(context),
      AppUiStyle.glass => selected ? scheme.onPrimary : scheme.onSurfaceVariant,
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
        customBorder: appInkShape(context, BorderRadius.circular(radius)),
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  handle,
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      card.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (unread > 0) ...[
                    const SizedBox(width: 6),
                    UnreadBadge(count: unread, onAccent: selected),
                  ],
                ],
              ),
              if (card.dueAt != null ||
                  card.done ||
                  card.assigneeIds.isNotEmpty) ...[
                const SizedBox(height: 6),
                _CardDueLine(
                  card: card,
                  s: s,
                  ink: ink,
                  selected: selected,
                  conversationId: conversationId,
                ),
              ],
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
    // 揺らぎの選択の動きの間は、全ての面（塗り・枠）を持たない（2026-12-13、ユーザー指示）。ガラス・版画・
    // チョーク・紙肌の面は、共通の部品が[FaceHidden]を読んで消す。劇画・斜陽・フラットは、ここで自前の
    // 面を描くので、面を省く。
    final faceless = RingListScope.styleOf(context) != null;
    final Widget face = switch (uiStyle) {
      AppUiStyle.gekiga when faceless => inner,
      AppUiStyle.slant when faceless => inner,
      AppUiStyle.flat when faceless => inner,
      AppUiStyle.gekiga => Container(
        decoration: appBoxDecoration(
          context,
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
      AppUiStyle.slant => Material(
        color: selected ? accent : scheme.surface,
        shape: SlantBorder(),
        clipBehavior: Clip.antiAlias,
        child: inner,
      ),
      AppUiStyle.flat => Material(
        color: selected ? accent : scheme.surface,
        shape: appShape(context, radius, side: BorderSide(color: accent)),
        clipBehavior: Clip.antiAlias,
        child: inner,
      ),
    };
    return DefaultTextStyle.merge(
      style: TextStyle(color: ink),
      child: IconTheme.merge(
        data: IconThemeData(color: ink),
        child: face,
      ),
    );
  }
}

/// 担当者のアイコンの並び。多い時は、先頭の[max]人と、残りの人数。
class _AssigneeAvatars extends ConsumerWidget {
  const _AssigneeAvatars({
    required this.userIds,
    required this.conversationId,
    this.max = 3,
    this.size = 24,
  });

  final List<String> userIds;
  final String conversationId;
  final int max;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = userIds.take(max).toList();
    final rest = userIds.length - shown.length;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final id in shown)
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: MemberAvatar(
              userId: id,
              rhingSeed: ref.watch(watchedUserProvider(id)).value?.rhingSeed,
              conversationId: conversationId,
              size: size,
            ),
          ),
        if (rest > 0)
          Padding(
            padding: const EdgeInsets.only(left: 2),
            child: Text('+$rest'),
          ),
      ],
    );
  }
}

/// 期限を過ぎていて、完了していないか。一覧の赤い表示に使う。
bool isCardOverdue(BoardCard card, DateTime now) {
  final due = card.dueAt;
  return due != null && !card.done && due.toDate().isBefore(now);
}

/// カードの一覧の1枚に出す、期限と完了の行。期限切れで未完了なら、固定の濃い赤。選択中は、
/// アクセントカラーの上で読めるよう、文字色のまま出す。
class _CardDueLine extends StatelessWidget {
  const _CardDueLine({
    required this.card,
    required this.s,
    required this.ink,
    required this.selected,
    required this.conversationId,
  });

  final String conversationId;

  final BoardCard card;
  final BoardStrings s;
  final Color ink;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final overdue = isCardOverdue(card, DateTime.now());
    final color = overdue && !selected ? Colors.red.shade700 : ink;
    return Row(
      children: [
        Icon(
          card.done ? Icons.check_circle_outline : Icons.event_outlined,
          size: 14,
          color: color,
        ),
        if (card.dueAt != null) ...[
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              s.dueLabel(card.dueAt!.toDate()),
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
        if (card.assigneeIds.isNotEmpty) ...[
          const Spacer(),
          _AssigneeAvatars(
            userIds: card.assigneeIds,
            conversationId: conversationId,
            max: 2,
            size: 18,
          ),
        ],
      ],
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
    final foreground = popupCardForeground(context, brightness, uiStyle);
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
    this.leaving = false,
    this.leavingMemberIds,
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

  /// 別の項目へ移る為に、看板を収納している最中か。開閉ボタンも一緒に収納する。
  final bool leaving;

  /// 収納している最中の、行き先のメンバー。
  final List<String>? leavingMemberIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(boardStringsProvider);
    final repo = ref.watch(boardRepositoryProvider);
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final canDelete = canManage || card.createdBy == currentUser.userId;
    final currentColumn =
        board.columns.where((c) => c.id == card.columnId).firstOrNull ??
        (board.columns.isEmpty ? null : board.columns.first);
    final narrow = MediaQuery.sizeOf(context).width < 600;
    // 状態の選択と削除。広い画面は、見出しの同じ行の右端。狭い画面は、2行目の右端（2026-12-07）。
    final actions = <Widget>[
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
      // 担当者のアイコンと、選ぶボタン。選ぶ一覧は、談論の閲覧者を選ぶ一覧（`ViewerPicker`）を
      // そのまま使う（2026-12-22）。談論から外れた人は、アイコンに出さない。
      if (card.assigneeIds.any(board.memberIds.contains))
        Center(
          child: _AssigneeAvatars(
            userIds: [
              for (final id in card.assigneeIds)
                if (board.memberIds.contains(id)) id,
            ],
            conversationId: board.parentId,
          ),
        ),
      BoardHeaderIconButton(
        icon: Icons.person_add_alt_outlined,
        onPressed: () async {
          final selected = Set<String>.of(
            card.assigneeIds.where(board.memberIds.contains),
          );
          final ok = await showBoardDialog<bool>(
            context,
            isGlass: isGlass,
            title: Text(s.assigneesTitle),
            content: StatefulBuilder(
              builder: (context, setLocal) => SizedBox(
                width: 360,
                child: ViewerPicker(
                  groupId: isDm ? null : board.parentId,
                  memberIds: board.memberIds,
                  selected: selected,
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
          await repo.setCardAssignees(
            isDm: isDm,
            parentId: board.parentId,
            boardId: board.boardId,
            cardId: card.cardId,
            // 並びは、談論のメンバーの並びに揃える。
            assigneeIds: [
              for (final id in board.memberIds)
                if (selected.contains(id)) id,
            ],
            assignedBy: currentUser.userId,
          );
        },
      ),
      if (card.dueAt != null)
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              s.dueLabel(card.dueAt!.toDate()),
              style: TextStyle(
                color: isCardOverdue(card, DateTime.now())
                    ? Colors.red.shade700
                    : null,
              ),
            ),
          ),
        ),
      // 期限。付ける・付け直すは、日付と時刻を選ぶポップアップ（標準の時刻ピッカーは直接
      // 呼ばない、`pickDateAndTime`、2026-12-22）。外すボタンは、期限が有る時だけ。
      BoardHeaderIconButton(
        icon: Icons.event_outlined,
        onPressed: () async {
          final now = DateTime.now();
          final picked = await pickDateAndTime(
            context,
            conversationId: board.parentId,
            initial: card.dueAt?.toDate() ?? now.add(const Duration(days: 1)),
            firstDate: DateTime(now.year, now.month, now.day),
            lastDate: DateTime(now.year + 5, 12, 31),
            title: s.dueTitle,
          );
          if (picked == null) return;
          await repo.setCardDue(
            isDm: isDm,
            parentId: board.parentId,
            boardId: board.boardId,
            cardId: card.cardId,
            dueAt: picked,
          );
        },
      ),
      if (card.dueAt != null)
        BoardHeaderIconButton(
          icon: Icons.event_busy_outlined,
          onPressed: () => repo.setCardDue(
            isDm: isDm,
            parentId: board.parentId,
            boardId: board.boardId,
            cardId: card.cardId,
            dueAt: null,
          ),
        ),
      // 完了の印。1つのボタンで、押すたびに切り替える。列の移動とは連動しない。
      BoardHeaderIconButton(
        icon: card.done ? Icons.check_circle : Icons.radio_button_unchecked,
        onPressed: () => repo.setCardDone(
          isDm: isDm,
          parentId: board.parentId,
          boardId: board.boardId,
          cardId: card.cardId,
          done: !card.done,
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
    ];
    // 戻る矢印は出さない（ユーザー指示、2026-12-02）。代わりに、左の状態のパネルの
    // 開閉ボタン（パネルの「看板へ戻る」から看板へ戻る）。
    final toggle = _SlidingPanel(
      open: !leaving,
      enter: false,
      child: BoardHeaderIconButton(
        // 開いている間は塗りのアイコン、閉じている間は線のアイコン。
        icon: panelOpen ? Icons.view_sidebar : Icons.view_sidebar_outlined,
        onPressed: onTogglePanel,
      ),
    );
    // 談論の人数とメンバーのアイコン。名前は、狭い画面だけで、談論の名前ではなくカードの題名。
    // 広い画面は設定に関わらず出し、狭い画面は設定に従う（2026-12-07）。
    final nameLine =
        board.memberIds.isNotEmpty &&
            (!narrow || ref.watch(chatNameLineEnabledProvider))
        ? ChatNameLine(
            data: ChatNameLineData(
              name: card.title,
              memberIds: leavingMemberIds ?? board.memberIds,
              conversationId: board.parentId,
              ownerFirst: !isDm,
            ),
            color: ref.watch(appUiStyleProvider) == AppUiStyle.gekiga
                ? Colors.white
                : Theme.of(context).colorScheme.onSurface,
            showName: narrow,
          )
        : null;
    final isGekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    final topPadding = MediaQuery.paddingOf(context).top;
    // 人数とアイコンは、寄合・お触れ（`ChatScreen`）と同じ高さに出す（2026-12-08）。余白の
    // 数値で寄せず、向こうと同じ部品と寸法を使う。広い画面は`AppBar`の見出し、狭い画面は
    // 高さ36の行の中の上下4。
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 狭い画面は、1行目に名前の行を左端から出し、2行目の左端に開閉ボタン、右端に状態の
        // 選択と削除を置く。名前の行の左の余白は、通常のメッセージ画面と同じ16（2026-12-07）。
        if (narrow) ...[
          if (nameLine != null)
            SizedBox(
              height: topPadding + 36,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, topPadding + 4, 16, 4),
                child: nameLine,
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              4,
              nameLine == null ? topPadding + 4 : 4,
              8,
              4,
            ),
            child: Row(children: [toggle, const Spacer(), ...actions]),
          ),
        ] else
          SizedBox(
            height: topPadding + kToolbarHeight,
            child: AppBar(
              systemOverlayStyle: systemOverlayStyleOf(context),
              foregroundColor: isGekiga ? Colors.white : null,
              backgroundColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              shadowColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              shape: const Border(),
              automaticallyImplyLeading: false,
              centerTitle: false,
              titleSpacing: 0,
              title: Row(
                children: [
                  const SizedBox(width: 4),
                  toggle,
                  // カードの題名は、見出しに出さない（左の列に出ている、2026-12-02）。
                  if (nameLine != null)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: nameLine,
                      ),
                    )
                  else
                    const Spacer(),
                ],
              ),
              actions: [...actions, const SizedBox(width: 8)],
            ),
          ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: _CardReplies(
              key: ValueKey('board-card-${card.cardId}'),
              memoryKey: 'replies/${currentUser.userId}/${card.cardId}',
              watch: () => repo.watchReplies(
                isDm: isDm,
                parentId: board.parentId,
                boardId: board.boardId,
                cardId: card.cardId,
              ),
              builder: (replies, initialReplies) => ChatScreen(
                key: ValueKey('board-reply-${card.cardId}'),
                hideToolbar: true,
                title: card.title,
                currentUserId: currentUser.userId,
                isDm: isDm,
                // 返信は、寄合の機能（アルバム・ノート・予定・送信予約・既読）に紐づけない。
                forceShowSenderInfo: true,
                readReceiptsEnabled: false,
                messagesStream: replies,
                initialMessages: initialReplies,
                // 段階1は、最新の50件だけ（古い返信の読み込みは段階2）。
                hasMoreHistory: false,
                // 画像・動画・ファイル・ぺったんの返信（2026-12-07）。
                onSendAttachment:
                    (attachment, {onProgress, caption, replyTo, sendAt}) =>
                        repo.sendAttachmentReply(
                          isDm: isDm,
                          parentId: board.parentId,
                          boardId: board.boardId,
                          cardId: card.cardId,
                          senderId: currentUser.userId,
                          senderRhingSeed: currentUser.rhingSeed,
                          bytes: attachment.bytes,
                          fileName: attachment.fileName,
                          contentType: attachment.contentType,
                          quality: attachment.quality,
                          onProgress: onProgress,
                          caption: caption,
                          replyTo: replyTo,
                        ),
                onSendMultiAttachment:
                    (attachments, {onProgress, caption, replyTo, sendAt}) =>
                        repo.sendMultiAttachmentReply(
                          isDm: isDm,
                          parentId: board.parentId,
                          boardId: board.boardId,
                          cardId: card.cardId,
                          senderId: currentUser.userId,
                          senderRhingSeed: currentUser.rhingSeed,
                          items: [
                            for (final a in attachments)
                              AttachmentUploadInput(
                                bytes: a.bytes,
                                fileName: a.fileName,
                                contentType: a.contentType,
                                quality: a.quality,
                              ),
                          ],
                          onProgress: onProgress,
                          caption: caption,
                          replyTo: replyTo,
                        ),
                onSendSticker: (sticker, {sendAt, replyTo}) =>
                    repo.sendStickerReply(
                      isDm: isDm,
                      parentId: board.parentId,
                      boardId: board.boardId,
                      cardId: card.cardId,
                      senderId: currentUser.userId,
                      senderRhingSeed: currentUser.rhingSeed,
                      stickerId: sticker.stickerId,
                      stickerName: sticker.name,
                      stickerUrl: sticker.imageUrl,
                      replyTo: replyTo,
                    ),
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
          ),
        ),
      ],
    );
  }
}

/// カードの返信の購読を持つ。描き直しのたびに購読し直さず、前に開いた時の返信を先に出す。
class _CardReplies extends ConsumerStatefulWidget {
  const _CardReplies({
    required this.memoryKey,
    required this.watch,
    required this.builder,
    super.key,
  });

  final String memoryKey;
  final Stream<List<Message>> Function() watch;
  final Widget Function(Stream<List<Message>> replies, List<Message>? initial)
  builder;

  @override
  ConsumerState<_CardReplies> createState() => _CardRepliesState();
}

class _CardRepliesState extends ConsumerState<_CardReplies> {
  late final Stream<List<Message>> _replies = ref
      .read(boardMemoryProvider)
      .remember(widget.memoryKey, widget.watch());

  @override
  Widget build(BuildContext context) => widget.builder(
    _replies,
    ref.read(boardMemoryProvider).recall(widget.memoryKey),
  );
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
        AppUiStyle.flat || AppUiStyle.slant => FlatIconBadge(icon: icon),
        AppUiStyle.kinari => KinariIconBadge(icon: icon),
      },
      onPressed: onPressed,
    );
  }
}

/// 左の状態のパネルの幅。
const double kBoardStatusPanelWidth = 300;

/// [child]を、左へ滑らせて、収納・展開する（幅を0↔元の幅で動かし、はみ出す分は切る）。[enter]が
/// 真なら、最初に現れる時も、左から滑って入る。動きは、寄合一覧の出入りと同じ（`_RoomPaneEntry`）。
class _SlidingPanel extends StatelessWidget {
  const _SlidingPanel({
    required this.open,
    required this.child,
    this.width,
    this.enter = true,
  });

  final bool open;

  /// [child]に与える幅。nullなら、[child]自身の幅。
  final double? width;
  final bool enter;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PreservedTweenAnimationBuilder<double>(
      // [enter]なら0から開く。以降は、今の値から、開閉の値へ動く。
      tween: Tween<double>(begin: enter || !open ? 0 : 1, end: open ? 1 : 0),
      duration: slideDuration,
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => ClipRect(
        // 開き切っている間は切らない。ボタンの影が欠けない為。
        clipBehavior: t == 1 ? Clip.none : Clip.hardEdge,
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: t,
          child: FractionalTranslation(
            translation: Offset(t - 1, 0),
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
/// ドラッグボタンで、カードを別の位置や状態へ移し、状態の箱を並び替える。落とす位置は、
/// アクセントカラーの線で示す。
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
    required this.onColumnAction,
    required this.onReorderColumns,
    this.onAddColumn,
    this.menuButton,
    this.onClose,
    super.key,
  });

  final Board board;
  final List<BoardCard> cards;

  /// 開いているカード。開いていなければnull（談論を開いた直後）。
  final String? selectedCardId;

  /// 開いているカードが入っている状態。最初から展開する。カードを開いていなければnull。
  final String? openedColumnId;
  final bool canManage;
  final BoardStrings s;
  final void Function(BoardCard) onOpenCard;
  final void Function(String columnId) onAddCard;
  final void Function(BoardCard card, String columnId, int index) onMove;

  /// 状態の三点リーダ（改名・削除）。
  final void Function(BoardColumn column, String action) onColumnAction;

  /// 状態の箱を並び替えた後の並び。
  final void Function(List<BoardColumn> columns) onReorderColumns;

  /// 状態を足す「＋」。nullなら出さない（権限が無い）。
  final VoidCallback? onAddColumn;

  /// 談論のメニュー（ハンバーガー）。nullなら出さない（権限が無い）。
  final Widget? menuButton;

  /// 狭い画面で、パネルを閉じて、メッセージ画面へ戻る。nullなら、ボタンを出さない。
  final VoidCallback? onClose;

  @override
  ConsumerState<BoardStatusPanel> createState() => _BoardStatusPanelState();
}

class _BoardStatusPanelState extends ConsumerState<BoardStatusPanel> {
  // カードを開いていなければ、全ての状態を展開する（一覧性）。開いていれば、その状態だけ。
  late final Set<String> _expanded = widget.openedColumnId != null
      ? {widget.openedColumnId!}
      : {for (final c in widget.board.columns) c.id};

  final _areaKey = GlobalKey();
  final _sectionKeys = <String, GlobalKey>{};
  final _headerKeys = <String, GlobalKey>{};
  final _cardKeys = <String, GlobalKey>{};

  GlobalKey _keyOf(Map<String, GlobalKey> keys, String id) =>
      keys.putIfAbsent(id, GlobalKey.new);

  /// ドラッグ中の項目。
  ({bool isColumn, String id})? _drag;

  /// 今の落とし先。[slot]は画面の並びでの番号で、線の座標は一覧の領域の中の値。
  ({String columnId, int slot, double left, double width, double y})? _drop;

  Offset? _pointer;
  EdgeDraggingAutoScroller? _autoScroller;

  Rect? _rectOf(GlobalKey? key) {
    final box = key?.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// [rects]の[slot]番目の前の隙間の中央。端は、項目の外へ4pxずらす。
  double _gapY(List<Rect> rects, int slot) {
    if (slot <= 0) return rects.first.top - 4;
    if (slot >= rects.length) return rects.last.bottom + 4;
    return (rects[slot - 1].bottom + rects[slot].top) / 2;
  }

  ({String columnId, int slot, double left, double width, double y})? _dropAt(
    Offset pointer,
  ) {
    final drag = _drag;
    final area = _rectOf(_areaKey);
    if (drag == null || area == null || !area.contains(pointer)) return null;
    final columns = widget.board.columns;
    final sections = [for (final c in columns) ?_rectOf(_sectionKeys[c.id])];
    if (sections.isEmpty || sections.length != columns.length) return null;

    ({String columnId, int slot, double left, double width, double y}) target(
      String columnId,
      int slot,
      Rect line,
      double y,
    ) => (
      columnId: columnId,
      slot: slot,
      left: line.left - area.left,
      width: line.width,
      y: y - area.top,
    );

    if (drag.isColumn) {
      final slot = dropSlot(sections.map((r) => r.center.dy), pointer.dy);
      return target(drag.id, slot, sections.first, _gapY(sections, slot));
    }

    // 箱の間の隙間は、上下の箱で半分ずつ分ける。
    var index = sections.indexWhere((r) => pointer.dy < r.bottom + 4);
    if (index < 0) index = sections.length - 1;
    final columnId = columns[index].id;
    final grouped = groupCardsByColumn(columns, widget.cards);
    final cards = grouped[columnId] ?? const <BoardCard>[];
    final rects = [
      if (_expanded.contains(columnId))
        for (final c in cards) ?_rectOf(_cardKeys[c.cardId]),
    ];
    // 収納中の箱と空の箱は、末尾に入る。線は見出しの下端。
    if (rects.isEmpty) {
      final header = _rectOf(_headerKeys[columnId]);
      if (header == null) return null;
      return target(
        columnId,
        cards.length,
        sections[index].deflate(8),
        header.bottom,
      );
    }
    final slot = dropSlot(rects.map((r) => r.center.dy), pointer.dy);
    return target(columnId, slot, rects.first, _gapY(rects, slot));
  }

  void _startDrag(bool isColumn, String id) {
    setState(() => _drag = (isColumn: isColumn, id: id));
    final context = _sectionKeys.values
        .map((k) => k.currentContext)
        .nonNulls
        .firstOrNull;
    if (context == null) return;
    // 上下の端へ寄せると一覧を送る。寄合一覧の`ReorderableListView`と同じ仕組み。
    _autoScroller = EdgeDraggingAutoScroller(
      Scrollable.of(context),
      velocityScalar: 20,
      onScrollViewScrolled: () {
        final pointer = _pointer;
        if (pointer != null) _updateDrag(pointer);
      },
    );
  }

  void _updateDrag(Offset pointer) {
    if (!mounted) return;
    _pointer = pointer;
    _autoScroller?.startAutoScrollIfNecessary(
      Rect.fromCenter(center: pointer, width: 1, height: 48),
    );
    setState(() => _drop = _dropAt(pointer));
  }

  void _endDrag() {
    _autoScroller?.stopAutoScroll();
    _autoScroller = null;
    final drag = _drag;
    final drop = _drop;
    _pointer = null;
    if (!mounted) return;
    setState(() {
      _drag = null;
      _drop = null;
    });
    if (drag == null || drop == null) return;
    final columns = widget.board.columns;
    if (drag.isColumn) {
      final moved = moveColumn(columns, drag.id, drop.slot);
      final changed = [
        for (var i = 0; i < columns.length; i++) columns[i].id != moved[i].id,
      ].contains(true);
      if (changed) widget.onReorderColumns(moved);
      return;
    }
    final card = widget.cards.where((c) => c.cardId == drag.id).firstOrNull;
    if (card == null) return;
    final grouped = groupCardsByColumn(columns, widget.cards);
    final ids = [
      for (final c in grouped[drop.columnId] ?? const <BoardCard>[]) c.cardId,
    ];
    final index = indexWithoutDragged(ids, card.cardId, drop.slot);
    if (index == ids.indexOf(card.cardId)) return;
    widget.onMove(card, drop.columnId, index);
  }

  @override
  void dispose() {
    _autoScroller?.stopAutoScroll();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant BoardStatusPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 開いているカードが、別の状態へ移った時は、その状態を展開する。
    final opened = widget.openedColumnId;
    if (opened != null && oldWidget.openedColumnId != opened) {
      _expanded.add(opened);
    }
    // 新しく足した状態は、展開して出す。
    final oldIds = {for (final c in oldWidget.board.columns) c.id};
    for (final c in widget.board.columns) {
      if (!oldIds.contains(c.id)) _expanded.add(c.id);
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
    final selectedId = widget.selectedCardId;
    final selectedIndex = selectedId == null ? -1 : order.indexOf(selectedId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 4),
          child: Row(
            children: [
              if (widget.onClose != null)
                BoardHeaderIconButton(
                  icon: Icons.view_sidebar,
                  onPressed: widget.onClose!,
                ),
              const Spacer(),
              // 状態を足す「＋」。ハンバーガーの左隣（2026-12-06）。
              if (widget.onAddColumn != null)
                BoardHeaderIconButton(
                  icon: Icons.add,
                  onPressed: widget.onAddColumn!,
                ),
              // 談論のメニュー（改名・見られる人・削除）。寄合と同じハンバーガー。
              ?widget.menuButton,
            ],
          ),
        ),
        Expanded(
          // 背景の層が見える面だけ、上下端を透明へ滲ませる（2026-12-06）。
          // 上端の滲みは、上余白（12）の中に収め、静止位置の先頭項目に掛からないようにする。
          child: Stack(
            key: _areaKey,
            fit: StackFit.expand,
            children: [
              VerticalEdgeFade(
                top: 12,
                enabled: backdropLayered(context),
                child: ListView(
                  // 左右の余白は、看板に並べた時と同じ（左6・右は区切りの箱が持つ）。
                  padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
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
                              // 並び替えても、展開の状態が箱に付いて動くように。
                              key: ValueKey(column.id),
                              sectionKey: _keyOf(_sectionKeys, column.id),
                              headerKey: _keyOf(_headerKeys, column.id),
                              cardKeyOf: (id) => _keyOf(_cardKeys, id),
                              draggingId: _drag?.id,
                              onDragStart: _startDrag,
                              onDragUpdate: _updateDrag,
                              onDragEnd: _endDrag,
                              conversationId: widget.board.parentId,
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
                              canManage: widget.canManage,
                              onAction: (action) =>
                                  widget.onColumnAction(column, action),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // 落とす位置の線。一覧の上に重ね、中身の配置は動かさない。
              if (_drop case final drop?)
                Positioned(
                  key: const ValueKey('board-drop-line'),
                  left: drop.left,
                  top: drop.y - 1.5,
                  width: drop.width,
                  height: 3,
                  child: IgnorePointer(
                    child: ColoredBox(
                      color: Theme.of(context).colorScheme.primary,
                    ),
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
    required this.sectionKey,
    required this.headerKey,
    required this.cardKeyOf,
    required this.draggingId,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.conversationId,
    required this.column,
    required this.cards,
    required this.expanded,
    required this.indexOf,
    required this.s,
    required this.onToggle,
    required this.onOpenCard,
    required this.onAddCard,
    required this.canManage,
    required this.onAction,
    super.key,
  });

  /// 落とし先の判定に使う、箱・見出し・カードの矩形の鍵。
  final GlobalKey sectionKey;
  final GlobalKey headerKey;
  final GlobalKey Function(String cardId) cardKeyOf;

  /// ドラッグ中の項目のid。薄く出す。
  final String? draggingId;
  final void Function(bool isColumn, String id) onDragStart;
  final ValueChanged<Offset> onDragUpdate;
  final VoidCallback onDragEnd;

  /// 担当者のアイコンを、会話用のカードで引くための、親の会話のid。
  final String conversationId;
  final BoardColumn column;
  final List<BoardCard> cards;
  final bool expanded;
  final bool canManage;

  /// 状態の三点リーダの選択（改名・削除）。
  final void Function(String action) onAction;

  /// カードidから、選択の動きの並び（[LiquidTileGroup]）の番号。
  final Map<String, int> indexOf;
  final BoardStrings s;
  final VoidCallback onToggle;
  final void Function(BoardCard) onOpenCard;
  final VoidCallback onAddCard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uiStyle = ref.watch(appUiStyleProvider);
    final brightness = Theme.of(context).brightness;
    final foreground = popupCardForeground(context, brightness, uiStyle);
    final body = DefaultTextStyle.merge(
      style: TextStyle(color: foreground),
      child: IconTheme.merge(
        data: IconThemeData(color: foreground),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              key: headerKey,
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                child: Row(
                  children: [
                    if (canManage) ...[
                      _DragHandle(
                        anchorKey: headerKey,
                        onStarted: () => onDragStart(true, column.id),
                        onUpdate: onDragUpdate,
                        onEnd: onDragEnd,
                        feedback: (_) => _headerFeedback(
                          context,
                          brightness,
                          uiStyle,
                          foreground,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Text(
                        '${column.name}  ${cards.length}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    // 状態のメニュー。プルダウンは、押したまま項目へなぞって選べる部品
                    // （`PressDragMenuButton`、CLAUDE.md、2026-12-02）。
                    if (canManage)
                      PressDragMenuButton<String>(
                        onSelected: onAction,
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
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Opacity(
                          key: cardKeyOf(card.cardId),
                          opacity: draggingId == card.cardId ? 0.35 : 1,
                          child: LiquidTile(
                            // カードは幅いっぱいの箱。動いている間も、幅を保つ（2026-12-05）。
                            fill: true,
                            index: indexOf[card.cardId] ?? i,
                            builder: (context, sel) => _CardTile(
                              conversationId: conversationId,
                              card: card,
                              s: s,
                              selected: sel,
                              onTap: () => onOpenCard(card),
                              handle: _DragHandle(
                                anchorKey: cardKeyOf(card.cardId),
                                onStarted: () =>
                                    onDragStart(false, card.cardId),
                                onUpdate: onDragUpdate,
                                onEnd: onDragEnd,
                                feedback: (_) => SizedBox(
                                  width: 250,
                                  child: _CardTile(
                                    conversationId: conversationId,
                                    card: card,
                                    s: s,
                                    selected: sel,
                                    onTap: null,
                                    handle: _kDragHandleIcon,
                                  ),
                                ),
                              ),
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
    // 劇画の枠は、黒と白の二重線で、箱の内側へ約8.6px食い込む。中身の余白は8pxなので、そのままだと
    // カードの白い枠が箱の枠に触れて重なる。枠の太さの分だけ、中身を内側へ寄せる（2026-12-12）。
    // 揺らぎの間は、状態の箱の面（塗り・枠）を描かない（2026-12-13、ユーザー指示「揺らぎが看板の裏に
    // 隠れているから前面に出して」）。揺らぎのラベルは、並び（[LiquidTileGroup]）の後ろに敷くので、
    // 状態の箱の塗りが上から覆うと、選択中のカードのラベルが隠れる。ラベルをカードの文字より前へ
    // 出すと文字が読めなくなるため、箱の面の側を省き、ラベルを箱の上に見せる。劇画の枠が内側へ寄せる
    // 余白は、中身の位置を変えないよう、残す。
    final flicker = ref.watch(selectionFlickerProvider);
    final box = flicker
        ? (uiStyle == AppUiStyle.gekiga
              ? Padding(
                  padding: EdgeInsets.all(
                    MonochromeBoxPainter.fillInsetFor(
                      kGekigaBoxThicknessBase,
                      null,
                    ),
                  ),
                  child: body,
                )
              : body)
        : uiStyle == AppUiStyle.gekiga
        ? GekigaRectBox(
            child: Padding(
              padding: EdgeInsets.all(
                MonochromeBoxPainter.fillInsetFor(
                  kGekigaBoxThicknessBase,
                  null,
                ),
              ),
              child: body,
            ),
          )
        : DecoratedBox(
            decoration: popupCardDecoration(
              context,
              brightness,
              uiStyle,
              radius: 12,
            ),
            child: body,
          );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Opacity(
        key: sectionKey,
        opacity: draggingId == column.id ? 0.35 : 1,
        child: box,
      ),
    );
  }

  /// 状態の箱を動かしている間、指に付ける見出しだけの箱。
  Widget _headerFeedback(
    BuildContext context,
    Brightness brightness,
    AppUiStyle uiStyle,
    Color foreground,
  ) {
    final width = (headerKey.currentContext?.findRenderObject() as RenderBox?)
        ?.size
        .width;
    return Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: popupCardDecoration(context, brightness, uiStyle, radius: 12),
      child: IconTheme.merge(
        data: IconThemeData(color: foreground),
        child: Row(
          children: [
            _kDragHandleIcon,
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${column.name}  ${cards.length}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(color: foreground),
              ),
            ),
          ],
        ),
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
