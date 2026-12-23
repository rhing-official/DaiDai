import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/board_strings.dart';
import '../../models/app_ui_style.dart';
import '../../models/app_user.dart';
import '../../models/group.dart';
import '../../models/message.dart';
import '../../models/message_cursor.dart';
import '../../models/notice.dart';
import '../../models/standard_emoji.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/block_providers.dart';
import '../../providers/group_emoji_providers.dart';
import '../../utils/attachment_upload.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/notice_repository.dart';
import '../../theme/popup_surface_colors.dart';
import '../../utils/auto_dismiss_banner.dart';
import '../../utils/group_permissions.dart';
import '../../widgets/pane_visibility.dart';
import '../../widgets/header_menu_parts.dart';
import '../board/boards_popup.dart';
import '../chat/button_anchored_menu.dart';
import '../../repositories/note_repository.dart';
import '../../widgets/pane_modal_popup.dart';
import '../../l10n/strings.dart';
import '../../providers/conversation_prefs_providers.dart';
import '../chat/chat_panes.dart' show MenuSwitchTile, NoteButton;
import '../chat/room_viewing_presence.dart';
import '../chat/chat_screen.dart';
import '../chat/chat_name_line.dart';
import '../note/note_pane_view.dart';

/// 寄合一覧・タブに並べたお触れを、ペインの中に出す（2026-12-02）。お触れの購読を持ち、
/// お触れが消えた（削除された・見られなくなった）ら[onGone]を呼ぶ。広場は[group]、一対は
/// [dmId]を渡す（2026-12-07）。
class NoticePaneHost extends ConsumerStatefulWidget {
  const NoticePaneHost({
    required this.noticeId,
    this.group,
    this.dmId,
    required this.currentUser,
    required this.onGone,
    super.key,
  }) : assert((group == null) != (dmId == null));

  final String noticeId;
  final Group? group;
  final String? dmId;
  final AppUser currentUser;
  final VoidCallback onGone;

  @override
  ConsumerState<NoticePaneHost> createState() => _NoticePaneHostState();
}

class _NoticePaneHostState extends ConsumerState<NoticePaneHost> {
  late final Stream<List<Notice>> _notices = ref
      .read(noticeRepositoryProvider)
      .watchNotices(
        isDm: widget.group == null,
        parentId: widget.group?.groupId ?? widget.dmId!,
        userId: widget.currentUser.userId,
      );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Notice>>(
      stream: _notices,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final notice = snapshot.data!
            .where((n) => n.noticeId == widget.noticeId)
            .firstOrNull;
        if (notice == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) widget.onGone();
          });
          return const SizedBox.shrink();
        }
        return NoticePane(
          key: ValueKey(notice.noticeId),
          notice: notice,
          group: widget.group,
          currentUser: widget.currentUser,
        );
      },
    );
  }
}

/// 1つのお触れの中身。投稿できる人（長・`manageNotices`・`postNotices`）だけが書ける。
/// 他のメンバーは読むだけ。管理できる人（長・`manageNotices`）は、見出しのメニューから
/// 名前・見られる人（内お触れ）・削除を操作できる。一対（[group]がnull）は、投稿も管理も、
/// 作った本人だけ（2026-12-07）。
class NoticePane extends ConsumerStatefulWidget {
  const NoticePane({
    required this.notice,
    this.group,
    required this.currentUser,
    super.key,
  });

  final Notice notice;
  final Group? group;
  final AppUser currentUser;

  @override
  ConsumerState<NoticePane> createState() => _NoticePaneState();
}

class _NoticePaneState extends ConsumerState<NoticePane> {
  final _menuKey = GlobalKey();

  bool get _isDm => widget.notice.isDm;
  String get _parentId => widget.notice.parentId;
  bool get _isMine => widget.notice.createdBy == widget.currentUser.userId;

  bool get _canManage {
    final group = widget.group;
    if (group == null) return _isMine;
    return canManageNotices(group: group, userId: widget.currentUser.userId);
  }

  bool get _canPost {
    final group = widget.group;
    if (group == null) return _isMine;
    return canPostNotice(group: group, userId: widget.currentUser.userId);
  }

  // 投稿の購読。古い投稿を読む時は、件数を増やして購読し直す。ChatScreenへ渡す流れ
  // （[_posts]）は固定し、購読し直しても、一覧のスクロール位置をリセットしない。
  int _limit = kMessagePageSize;
  StreamSubscription<List<Message>>? _postsSub;
  List<Message>? _lastPosts;
  bool _hasMore = true;
  bool _loadingOlder = false;
  final _postListeners = <MultiStreamController<List<Message>>>{};

  late final Stream<List<Message>> _posts = Stream.multi((c) {
    _postListeners.add(c);
    final last = _lastPosts;
    if (last != null) c.add(_visiblePosts(last));
    c.onCancel = () => _postListeners.remove(c);
  }, isBroadcast: true);

  void _subscribePosts() {
    _postsSub?.cancel();
    _postsSub = ref
        .read(noticeRepositoryProvider)
        .watchPosts(
          isDm: _isDm,
          parentId: _parentId,
          noticeId: widget.notice.noticeId,
          limit: _limit,
        )
        .listen(
          (posts) {
            _lastPosts = posts;
            // 取れた件数が上限に満たなければ、もう古い投稿は無い。
            final more = posts.length >= _limit;
            if (_loadingOlder || more != _hasMore) {
              if (mounted) {
                setState(() {
                  _hasMore = more;
                  _loadingOlder = false;
                });
              }
            }
            _emitPosts();
          },
          onError: (Object e, StackTrace st) {
            for (final c in List.of(_postListeners)) {
              c.addError(e, st);
            }
          },
        );
  }

  /// 一対は、ブロック中の相手の投稿を出さない（寄合の`DmChatPane`と同じ）。
  List<Message> _visiblePosts(List<Message> posts) {
    if (!_isDm) return posts;
    final userId = widget.currentUser.userId;
    final blocked =
        ref.read(blockedUserIdsProvider(userId)).value ?? const <String>{};
    return [
      for (final p in posts)
        if (!blocked.contains(p.senderId)) p,
    ];
  }

  void _emitPosts() {
    final posts = _lastPosts;
    if (posts == null) return;
    final visible = _visiblePosts(posts);
    for (final c in List.of(_postListeners)) {
      c.add(visible);
    }
  }

  Future<void> _loadOlder() async {
    if (_loadingOlder || !_hasMore) return;
    setState(() {
      _loadingOlder = true;
      _limit += kMessagePageSize;
    });
    _subscribePosts();
  }

  @override
  void initState() {
    super.initState();
    _subscribePosts();
  }

  @override
  void dispose() {
    _postsSub?.cancel();
    super.dispose();
  }

  bool get _isGlass => ref.read(appUiStyleProvider) == AppUiStyle.glass;

  /// 未読・通知のミュート・閲覧中の記録に使う`roomId`（`notice:`＋お触れのid、寄合と同じ仕組みを
  /// 使う為）。
  String get _prefsRoomId => noticeNoteRoomId(widget.notice.noticeId);

  bool _unreadResetPending = false;

  /// このお触れを開いている間は、届いた分をすぐ既読にする（寄合の`_resetUnreadWhileViewing`と
  /// 同じ）。
  void _resetUnreadWhileViewing(int count) {
    // 裏に隠れているだけの画面は、既読にしない（寄合と同じ、2026-12-07）。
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
              conversationId: _parentId,
              roomId: _prefsRoomId,
            );
      } catch (_) {
        // 失敗しても、次の未読数の変化・再構築で、もう一度試す。
      } finally {
        _unreadResetPending = false;
      }
    });
  }

  /// お触れのノートを開く（2026-12-02）。寄合のノートと同じ部品で、保存先だけがお触れの下。
  Future<void> _showNoteDialog(String noteId) {
    final popupWidth = ValueNotifier<double?>(null);
    return showAlbumDetailPopup(
      context,
      wide: true,
      widthOverride: popupWidth,
      builder: (dialogContext) => NotePaneView(
        isDm: _isDm,
        // 一対のノートは、お触れを作った本人だけが書ける。
        canEdit: !_isDm || _isMine,
        conversationId: _parentId,
        roomId: noticeNoteRoomId(widget.notice.noticeId),
        noteId: noteId,
        currentUser: widget.currentUser,
        popupWidth: popupWidth,
        onClose: () => Navigator.of(dialogContext).pop(),
      ),
    );
  }

  Future<void> _openMenu() async {
    final position = computeButtonAnchoredMenuPosition(
      context,
      buttonKey: _menuKey,
    );
    if (position == null) return;
    final s = ref.read(boardStringsProvider);
    final strings = ref.read(appStringsProvider);
    final foreground = popupCardForeground(
      context,
      Theme.of(context).brightness,
      ref.read(appUiStyleProvider),
    );
    final userId = widget.currentUser.userId;
    final canManage = _canManage;
    final prefs = ref.read(conversationPrefsProvider(userId)).value?[_parentId];
    var muted =
        prefs?.roomNotificationOverrides[_prefsRoomId] ??
        prefs?.notificationsMuted ??
        false;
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
          child: StatefulBuilder(
            builder: (context, setMenuState) => HeaderMenuPanel(
              children: [
                // 通知のオン・オフ（お触れごと、全員。2026-12-02）。メニューは開いたまま。
                MenuSwitchTile(
                  title: strings.groupRoomNotificationsLabel,
                  foreground: foreground,
                  value: !muted,
                  enabled: true,
                  onChanged: (_) {
                    setMenuState(() => muted = !muted);
                    ref
                        .read(conversationPrefsRepositoryProvider)
                        .setRoomNotificationsMuted(
                          userId: userId,
                          conversationId: _parentId,
                          roomId: _prefsRoomId,
                          muted: muted,
                        );
                  },
                ),
                if (canManage) ...[
                  HeaderMenuTile<String>(
                    label: s.rename,
                    foreground: foreground,
                    value: 'rename',
                  ),
                  if (widget.notice.isPrivate)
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
              ],
            ),
          ),
        ),
      ],
    );
    if (action == null || !mounted) return;
    try {
      await _handle(action);
    } catch (_) {
      if (mounted) {
        showAutoDismissBanner(context, message: s.noticeFailed);
      }
    }
  }

  Future<void> _handle(String action) async {
    final s = ref.read(boardStringsProvider);
    final repo = ref.read(noticeRepositoryProvider);
    final notice = widget.notice;
    final isDm = _isDm;
    final parentId = _parentId;
    switch (action) {
      case 'rename':
        final name = await promptBoardText(
          context,
          isGlass: _isGlass,
          s: s,
          title: s.rename,
          hint: s.nameHint,
          initial: notice.name,
        );
        if (name == null || name.isEmpty) return;
        await repo.renameNotice(
          isDm: isDm,
          parentId: parentId,
          noticeId: notice.noticeId,
          name: name,
        );
      case 'members':
        // 内お触れは広場だけ。
        final group = widget.group;
        if (group == null) return;
        final selected = Set<String>.of(notice.memberIds);
        final ok = await showBoardDialog<bool>(
          context,
          isGlass: _isGlass,
          title: Text(s.membersTitle),
          content: StatefulBuilder(
            builder: (context, setLocal) => SizedBox(
              width: 360,
              child: ViewerPicker(
                groupId: group.groupId,
                memberIds: group.memberIds,
                selected: selected,
                lockedId: notice.createdBy,
                onChanged: () => setLocal(() {}),
              ),
            ),
          ),
          actions: [
            Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(s.cancel),
              ),
            ),
            Builder(
              builder: (context) => FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(s.save),
              ),
            ),
          ],
        );
        if (ok != true) return;
        await repo.setNoticeMembers(
          isDm: isDm,
          parentId: parentId,
          noticeId: notice.noticeId,
          memberIds: {...selected, notice.createdBy}.toList(),
        );
      case 'delete':
        final ok = await confirmBoardDelete(
          context,
          isGlass: _isGlass,
          s: s,
          message: s.deleteNoticeConfirm(notice.name),
        );
        if (!ok) return;
        await repo.deleteNotice(
          isDm: isDm,
          parentId: parentId,
          noticeId: notice.noticeId,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(boardStringsProvider);
    final repo = ref.read(noticeRepositoryProvider);
    final userId = widget.currentUser.userId;
    if (_isDm) {
      ref.listen(blockedUserIdsProvider(userId), (_, _) => _emitPosts());
    }
    final unread =
        ref
            .watch(conversationPrefsProvider(userId))
            .value?[_parentId]
            ?.unreadByRoom[_prefsRoomId] ??
        0;
    _resetUnreadWhileViewing(unread);
    return RoomViewingPresence(
      userId: userId,
      conversationId: _parentId,
      roomId: _prefsRoomId,
      child: _buildChat(s, repo, userId),
    );
  }

  Widget _buildChat(BoardStrings s, NoticeRepository repo, String userId) {
    final canPost = _canPost;
    final isDm = _isDm;
    final parentId = _parentId;
    final noticeId = widget.notice.noticeId;
    return ChatScreen(
      key: ValueKey('notice-$noticeId'),
      title: widget.notice.name,
      nameLine: ChatNameLineData(
        name: widget.notice.name,
        // 一対は、寄合と同じく人数・アイコンを出さない。
        memberIds: isDm ? const [] : widget.notice.memberIds,
        conversationId: parentId,
        showCount: !isDm,
      ),
      currentUserId: userId,
      isDm: isDm,
      // お触れは、寄合の機能（アルバム・ノート・予定・送信予約・既読）に紐づけない。
      forceShowSenderInfo: true,
      readReceiptsEnabled: false,
      messagesStream: _posts,
      menuAnchorKey: _menuKey,
      extraActions: [
        // ノート。広場はお触れのメンバーなら誰でも作って書ける（2026-12-02）。一対は、作った
        // 本人だけ。
        NoteButton(
          isDm: isDm,
          canEdit: !isDm || _isMine,
          conversationId: parentId,
          roomId: noticeNoteRoomId(noticeId),
          currentUser: widget.currentUser,
          onNoteSelected: _showNoteDialog,
          menuAnchorKey: _menuKey,
        ),
        // 通知のオン・オフは全員、名前・見られる人・削除は管理の権限を持つ人（2026-12-02）。
        KeyedSubtree(
          key: _menuKey,
          child: BoardHeaderIconButton(icon: Icons.menu, onPressed: _openMenu),
        ),
      ],
      onOpenNote: _showNoteDialog,
      banner: canPost
          ? null
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                isDm ? s.noticeReadOnlyDm : s.noticeReadOnly,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
      // 画像・動画・ファイルの添付（2026-12-02）。
      onSendAttachment: !canPost
          ? null
          : (attachment, {onProgress, caption, replyTo, sendAt}) =>
                repo.sendAttachmentPost(
                  isDm: isDm,
                  parentId: parentId,
                  noticeId: noticeId,
                  senderId: userId,
                  senderRhingSeed: widget.currentUser.rhingSeed,
                  bytes: attachment.bytes,
                  fileName: attachment.fileName,
                  contentType: attachment.contentType,
                  quality: attachment.quality,
                  onProgress: onProgress,
                  caption: caption,
                ),
      onSendMultiAttachment: !canPost
          ? null
          : (attachments, {onProgress, caption, replyTo, sendAt}) =>
                repo.sendMultiAttachmentPost(
                  isDm: isDm,
                  parentId: parentId,
                  noticeId: noticeId,
                  senderId: userId,
                  senderRhingSeed: widget.currentUser.rhingSeed,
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
                ),
      // 自分の投稿の編集・取り消し（2026-12-02）。
      onEditMessage: !canPost
          ? null
          : (postId, newContent) => repo.editPost(
              isDm: isDm,
              parentId: parentId,
              noticeId: noticeId,
              postId: postId,
              newContent: newContent,
            ),
      onUnsendMessage: !canPost
          ? null
          : (postId) => repo.unsendPost(
              isDm: isDm,
              parentId: parentId,
              noticeId: noticeId,
              postId: postId,
            ),
      // 絵文字（広場のカスタム絵文字と、標準の絵文字）とぺったんを送れる（2026-12-02）。
      customEmojis: isDm
          ? kStandardEmojiPaths
          : ref.watch(groupEmojiPathsProvider(parentId)),
      onSendSticker: !canPost
          ? null
          : (sticker, {sendAt, replyTo}) => repo.sendStickerPost(
              isDm: isDm,
              parentId: parentId,
              noticeId: noticeId,
              senderId: userId,
              senderRhingSeed: widget.currentUser.rhingSeed,
              stickerId: sticker.stickerId,
              stickerName: sticker.name,
              stickerUrl: sticker.imageUrl,
            ),
      // 古い投稿は、上端に近づくと、50件ずつ読み込む。
      onLoadOlderMessages: _loadOlder,
      isLoadingOlderMessages: _loadingOlder,
      hasMoreHistory: _hasMore,
      // リアクション。読む側も、返せる（2026-12-02）。
      onSetReaction: (postId, emojis) => repo.setPostReaction(
        isDm: isDm,
        parentId: parentId,
        noticeId: noticeId,
        postId: postId,
        userId: userId,
        emojis: emojis,
      ),
      // ピン留め（2026-12-02）。見るのは全員、ピンの付け外しは投稿できる人だけ。
      pinnedMessageIds: widget.notice.pinnedMessageIds,
      onFetchMessage: (id) => repo.getPost(
        isDm: isDm,
        parentId: parentId,
        noticeId: noticeId,
        postId: id,
      ),
      onPinMessage: !canPost
          ? null
          : (id) => repo.pinPost(
              isDm: isDm,
              parentId: parentId,
              noticeId: noticeId,
              postId: id,
            ),
      onUnpinMessage: !canPost
          ? null
          : (id) => repo.unpinPost(
              isDm: isDm,
              parentId: parentId,
              noticeId: noticeId,
              postId: id,
            ),
      onSend: !canPost
          ? null
          : (
              content, {
              silent = false,
              replyTo,
              mentions = MessageMentions.none,
              sendAt,
            }) => repo.sendPost(
              isDm: isDm,
              parentId: parentId,
              noticeId: noticeId,
              senderId: userId,
              senderRhingSeed: widget.currentUser.rhingSeed,
              content: content,
              replyTo: replyTo,
            ),
    );
  }
}
