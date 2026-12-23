import '../../widgets/flat_icon_badge.dart';
import '../../widgets/kinari_surface.dart';
import '../../theme/block/block_theme.dart';
import '../../widgets/kiwami_only_dialog.dart';
import '../../providers/selection_motion_provider.dart';
import '../../providers/kiwami_providers.dart';
import '../guide/tutorial/tutorial_target.dart';
import 'room_member_memory.dart';
import 'room_viewing_presence.dart';
import '../../l10n/tutorial_content.dart';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/strings.dart';
import 'talks_tab.dart' show watchDmListLabel;
import '../../l10n/vocabulary.dart';
import '../../models/standard_emoji.dart';
import '../../models/album.dart';
import '../../models/app_ui_style.dart';
import '../../widgets/pane_modal_popup.dart';
import '../../widgets/pane_visibility.dart';
import 'chat_name_line.dart';
import '../../models/app_user.dart';
import '../../models/conversation_prefs.dart';
import '../../models/direct_message.dart';
import '../../models/dm_room.dart';
import '../../models/group.dart';
import '../../models/group_call.dart' show groupCallScopeId;
import '../../models/group_role.dart';
import '../../models/message.dart';
import '../../utils/attachment_upload.dart';
import '../../providers/direct_message_providers.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/block_providers.dart';
import '../../providers/chat_navigation_providers.dart';
import '../../providers/talks_resume_provider.dart';
import '../../providers/chat_room_message_cache.dart';
import '../../providers/conversation_prefs_providers.dart';
import '../../providers/last_opened_room_provider.dart';
import '../../providers/group_emoji_providers.dart';
import '../../providers/group_providers.dart';
import '../../l10n/public_plaza_strings.dart';
import '../../providers/repository_providers.dart';
import '../../providers/user_providers.dart';
import '../../repositories/group_repository.dart';
import '../../router/app_router.dart';
import '../../services/google_calendar_auth_service.dart';
import '../../services/google_calendar_link_coordinator.dart';
import '../../theme/popup_surface_colors.dart';
import '../../utils/auto_dismiss_banner.dart';
import '../../utils/group_mentions.dart';
import '../../utils/group_permissions.dart';
import '../../utils/platform_info.dart';
import '../../widgets/gekiga/gekiga_icon_badge.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../widgets/glass/glass_icon_badge.dart';
import '../album/album_pane_view.dart';
import '../album/album_popup_content.dart';
import '../../models/board.dart';
import '../board/boards_popup.dart';
import '../../models/notice.dart';
import '../notice/notice_pane.dart';
import '../calendar/calendar_pane_view.dart';
import '../calendar/calendar_event_detail_dialog.dart';
import '../calendar/calendar_popup_content.dart';
import '../call/urgent_call.dart';
import '../call/active_call_session.dart';
import '../call/pinned_call_overlay.dart';
import '../note/note_pane_view.dart';
import '../note/note_popup_content.dart';
import '../poll/poll_detail_dialog.dart';
import '../poll/poll_popup_content.dart';
import 'button_anchored_menu.dart';
import 'chat_screen.dart';
import 'dm_settings_popup.dart';
import 'group_leave_dialog.dart';
import 'group_role_priority_dialog.dart';
import 'group_room_post_override_dialog.dart';
import 'group_settings_popup.dart';
import '../../l10n/board_strings.dart';
import '../../widgets/header_menu_parts.dart';
import 'private_room_dialogs.dart';
import 'room_list_pane.dart' show orderedByIds;
import 'room_tab_bar.dart';
import 'severance_dialog.dart';
import '../../providers/group_call_providers.dart';
import 'call_presence_mark.dart';
import 'group_call_join_banner.dart';
import 'join_request_banner.dart';
import 'proposal_banner.dart';
import 'audio_playback_banner.dart';
import 'task_banner.dart';
import 'user_profile_card_dialog.dart';
import '../../widgets/dialog_keyboard_shortcuts.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/toggles/app_switch.dart';
import '../../widgets/clearable_text_field.dart';

enum _GroupMenuAction {
  openGroupSettings,
  roomRolePriority,
  roomPostOverride,
  renameRoom,
  editRoomMembers,
  deleteRoom,
  toggleMute,
  toggleReadReceipts,
  toggleReadReceiptsCountOnly,
  toggleHistoryVisible,
  leave,
}

enum _DmMenuAction { renameRoom, deleteRoom, openDmSettings }

/// 既読機能をオフにする方向の操作（広場: 長が直接オフにする／DM: オフを
/// 提案する・オフの提案を承認する）から共通で呼ぶ確認ダイアログ。
/// `chat_screen.dart`の`_confirmUnsend`と同じ、キャンセル/エラー色ボタンの形。
Future<bool> confirmDisableReadReceipts(
  BuildContext context,
  Strings strings,
) async {
  final isGlass =
      ProviderScope.containerOf(context).read(appUiStyleProvider) ==
      AppUiStyle.glass;
  final confirmed = await showAppDialog<bool>(
    context: context,
    builder: (context) {
      final title = Text(strings.conversationReadReceiptsDisableConfirmTitle);
      final content = Text(
        strings.conversationReadReceiptsDisableConfirmMessage,
      );
      final actions = [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(strings.cancel),
        ),
        FilledButton(
          // 大事な選択のボタンは「広場を削除」（group_delete_dialog.dart）と
          // 同じ固定の濃い赤にする（CLAUDE.md参照、2026-09-16）。
          style: FilledButton.styleFrom(
            backgroundColor: Colors.red.shade700,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(strings.conversationReadReceiptsDisableConfirmButton),
        ),
      ];
      return isGlass
          ? GlassAlertDialog(title: title, content: content, actions: actions)
          : KeyboardAlertDialog(
              title: title,
              content: content,
              actions: actions,
            );
    },
  );
  return confirmed ?? false;
}

/// 寄合の名前変更ダイアログ。広場・一対どちらのハンバーガーメニューからも
/// 同じ見た目で使う（[RoomListPane]の寄合追加ダイアログと同じ、名前入力
/// フィールド1つのシンプルな構成）。キャンセル・空欄のままの保存はnullを返す。
Future<String?> _showRenameRoomDialog(
  BuildContext context,
  Strings strings,
  Vocabulary vocab,
  String currentName,
) async {
  final controller = TextEditingController(text: currentName);
  final name = await showAppDialog<String>(
    context: context,
    builder: (context) => KeyboardAlertDialog(
      fillWidth: true,
      title: Text(strings.roomRenameLabel(vocab.textChannel)),
      content: ClearableTextField(
        controller: controller,
        autofocus: true,
        onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(controller.text.trim()),
          child: Text(strings.save),
        ),
      ],
    ),
  );
  if (name == null || name.isEmpty) return null;
  return name;
}

/// 寄合の削除確認ダイアログ。広場・一対どちらのハンバーガーメニューからも
/// 同じ見た目で使う（旧: 寄合一覧サイドバーのごみ箱アイコンから同じ文言・
/// 見た目で出していたものを、2026-07-30にハンバーガーメニューへ移設）。
Future<bool> _confirmDeleteRoom(
  BuildContext context,
  Strings strings,
  Vocabulary vocab,
) async {
  final confirmed = await showAppDialog<bool>(
    context: context,
    builder: (context) => KeyboardAlertDialog(
      title: Text(strings.roomListDeleteConfirmTitle(vocab.textChannel)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(strings.cancel),
        ),
        FilledButton(
          // colorScheme.errorはダークテーマ下ではMaterial3の仕様上
          // 明るめのサーモンピンクに近い色になり「濃い赤」に見えなかった
          // ため、固定の濃い赤に変更する（2026-08-12）。
          style: FilledButton.styleFrom(
            backgroundColor: Colors.red.shade700,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(strings.roomListDeleteConfirmButton),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// [ChatScreen.onDisposeScrollAnchor]用。作成時点の[entry]へ位置を保存する
/// コールバックを返す（寄合切替でPaneの`_cacheEntry`が差し替わっても、
/// 旧ChatScreenのdispose時に新しい寄合のentryへ誤って書き込まない）。
ValueChanged<ChatScrollAnchor?> _scrollAnchorSaver(
  ChatRoomMessageCacheEntry entry,
) =>
    (anchor) => entry.lastScrollAnchor = anchor;

/// 一対（DM）のChatScreenを組み立てる。相手のアクティブなニックネームを
/// タイトルに反映するためConsumer化している。go_routerのフルスクリーン遷移と、
/// TalksTabの分割ビュー（一覧の右隣に埋め込み表示）の両方から使う共通部品。
/// メッセージの1日単位ページネーション（2026-08-20追加）の購読・読み込み済み
/// データ自体は、このStateではなく`chatRoomMessageCacheManagerProvider`
/// （`lib/providers/chat_room_message_cache.dart`、2026-09-10追加）がアプリ
/// セッション寿命で保持する。寄合切り替えで`ChatScreen`のKeyが変わり
/// `DmChatPane`ごと破棄・再生成されても、Firestore購読自体は裏で生き続け、
/// 再訪問時に即座にデータへ再アタッチ出来る（以前は寄合を切り替えるたびに
/// 購読も最初からやり直しになり、メッセージが一瞬消えて読み込み直される
/// 体感遅延の原因だった）。
class DmChatPane extends ConsumerStatefulWidget {
  const DmChatPane({
    required this.currentUser,
    required this.dm,
    required this.roomId,
    required this.roomName,
    this.onCallPressed,
    this.onVideoCallPressed,
    this.onUrgentCallPressed,
    this.onUrgentVideoCallPressed,
    this.showRoomTabBar = false,
    super.key,
  });

  final AppUser currentUser;
  final DirectMessage dm;

  /// 現在表示中の寄合。呼び出し側（TalksTab分割表示、又はgo_routerの
  /// フルスクリーン遷移）が選択状態を管理し、渡す。
  final String roomId;
  final String roomName;

  /// 通話ボタン。今開いている寄合のid（通話を始めた寄合として記録する、2026-11-18）を渡す。
  final void Function(String roomId)? onCallPressed;
  final void Function(String roomId)? onVideoCallPressed;

  /// 通話ボタンの長押しで、緊急で発信する（2026-11-25）。
  final void Function(String roomId)? onUrgentCallPressed;
  final void Function(String roomId)? onUrgentVideoCallPressed;

  /// AppBar直下に寄合の横スクロールタブバー（`RoomTabBar`）を表示するか
  /// （2026-08-03追加）。trueでも[DirectMessage.roomsEnabled]がfalseの
  /// 単一モードでは表示しない。TalksTabの分割表示（サイドバー使用中）からは
  /// falseのまま渡す（サイドバーと二重にならないように）。
  final bool showRoomTabBar;

  @override
  ConsumerState<DmChatPane> createState() => _DmChatPaneState();
}

class _DmChatPaneState extends ConsumerState<DmChatPane> {
  /// 開いている寄合の未読数が0より大きくなったら、直ぐ0に戻す（2026-10-31）。
  /// 未読数はサーバー（Cloud Functions）が、メッセージが作られた後に加算する為、
  /// 画面がメッセージを受け取って既読にした（0へ戻した）直後に、遅れて+1されることが
  /// あり、開いたままでも数字が残っていた。未読数の変化を見て、開いている間は戻し直す。
  bool _unreadResetPending = false;

  /// 寄合へ切り替えたら、その寄合の未読数をすぐ0に戻す（2026-11-03）。構築のたびの
  /// [_resetUnreadWhileViewing]が間に合わず、切り替え先のバッジが残ることがあった為、
  /// 切り替えた時点でも直接書く。
  void _markRoomRead(String roomId) {
    ref
        .read(conversationPrefsRepositoryProvider)
        .setLastRead(
          userId: widget.currentUser.userId,
          conversationId: widget.dm.dmId,
          roomId: roomId,
        )
        .catchError((_) {});
  }

  void _resetUnreadWhileViewing(
    String conversationId,
    String roomId,
    int count,
  ) {
    // 裏に隠れているだけの画面は、既読にしない（2026-12-07）。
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
              conversationId: conversationId,
              roomId: roomId,
            );
      } catch (_) {
        // 失敗しても次の未読数の変化・再構築で、もう一度試す。
      } finally {
        _unreadResetPending = false;
      }
    });
  }

  /// ハンバーガーメニューボタンの位置を、AppBarの他のポップアップボタン
  /// （ピン留め・アルバム・ノート・投票）が狭い画面でのポップアップ位置の
  /// 基準にする為の共有キー（2026-09-12追加、`button_anchored_menu.dart`
  /// の`computeButtonAnchoredMenuPosition`参照）。
  final _menuAnchorKey = GlobalKey();

  /// `ChatScreen.messagesStream`へ渡すstream本体（2026-08-20追加）。
  /// `Stream.value(...)`をbuild()のたびに新規生成すると、streamの
  /// identityが変わるたびに`ChatScreen`側の`StreamBuilder`が再購読して
  /// `ConnectionState.waiting`に戻り、メッセージ一覧の`ListView`（＝
  /// スクロール位置）ごと一瞬破棄・再構築されてしまう（1日単位
  /// ページネーションのスクロール読み込みが、読み込み直後の再構築で
  /// スクロール位置を最新側へ戻されてしまい機能しなかった不具合の原因）。
  /// `initState`で一度だけ生成し、値の更新は`.add()`で流し込むことで
  /// stream自体のidentityを固定し、`ListView`のScrollableを再構築させない。
  final _messagesController = StreamController<List<Message>>.broadcast();

  /// 現在表示中の寄合（2026-09-11変更、以前は`widget.roomId`固定だった）。
  /// 狭い画面の`RoomTabBar`から`_switchRoom`で切り替えられる。
  late String _currentRoomId = widget.roomId;
  late String _currentRoomName = widget.roomName;

  /// 寄合タブバーに並べた談論のうち、開いているもの（2026-12-02）。非nullの間は、メッセージ画面の
  /// 代わりに談論を出す（タブバーは出したまま）。寄合のタブを選ぶと外す。
  String? _boardId;

  /// 寄合タブバーに並べたお触れのうち、開いているもの（広場側の`_noticeId`と同じ）。
  String? _noticeId;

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

  /// この寄合のメッセージ購読・読み込み済みリスト（`ChatRoomMessageCacheEntry`
  /// のdocコメント参照）。[initState]/[_switchRoom]でアタッチし、
  /// [dispose]/[_switchRoom]でデタッチする。
  late ChatRoomCacheKey _cacheKey = ChatRoomCacheKey(
    isDm: true,
    conversationId: widget.dm.dmId,
    roomId: _currentRoomId,
  );
  late ChatRoomMessageCacheEntry _cacheEntry;

  /// `dispose`で`ref`を使うのは安全でない為、先に取っておく（2026-10-17）。
  late final _cacheManager = ref.read(chatRoomMessageCacheManagerProvider);

  /// 開いている会話の記録（[openChatProvider]）。`dispose`では`ref`を使えない為、先に取る。
  late final _openChat = ref.read(openChatProvider.notifier);

  @override
  void initState() {
    super.initState();
    // 構築中のプロバイダ変更を避ける為、次のマイクロタスクで記録する。
    Future.microtask(() => _openChat.open(_openChatSnapshot(), owner: this));
    _cacheEntry = _cacheManager.attach(_cacheKey);
    _cacheEntry.addListener(_onCacheEntryChanged);
    _cacheEntry.ensureSubscribed(
      () => ref
          .read(directMessageRepositoryProvider)
          .watchMessages(widget.dm.dmId, _currentRoomId),
    );
    _scheduleGuaranteedMessagesEmit();
    // この一対で最後に開いていた寄合として記憶する（2026-09-26追加）。
    // 広い分割表示・アイコン＋寄合一覧レイアウトはどちらも寄合idを含む
    // `ValueKey`でこのStateを寄合毎に作り直すため、`initState`だけで
    // それらの経路を網羅出来る（同一State内での切り替えは`_switchRoom`側）。
    ref
        .read(lastOpenedRoomProvider.notifier)
        .setLastRoom(ViewedDm(widget.dm.dmId), _currentRoomId);
  }

  /// 開き直し用の記録（[openChatProvider]）の中身。今の寄合を含める。
  OpenChat _openChatSnapshot() => OpenChat.dm(
    widget.dm,
    roomId: _currentRoomId,
    roomName: _currentRoomName,
    showRoomTabBar: widget.showRoomTabBar,
  );

  void _onCacheEntryChanged() {
    if (mounted) setState(() {});
  }

  /// [_cacheEntry]をアタッチした直後（[initState]/[_switchRoom]）に呼ぶ。
  /// 新しくマウントされる（[_currentRoomId]の変化で`key`が変わる）
  /// `ChatScreen`内部の`StreamBuilder`は、呼び出し元と同じbuild()内で行う
  /// `_messagesController.add()`を、購読開始のタイミングが後になるため
  /// 必ず一度取りこぼす（broadcastストリームは購読前のイベントを再送しない）。
  /// キャッシュ済み寄合への再訪問時、これを放置すると新しいFirestore更新が
  /// 来るまで永久にローディング表示のままになる（2026-09-11発覚）。1フレーム
  /// 後に空のsetStateで`_buildChatScreen`をもう一度走らせ、その時点では
  /// 新しいStreamBuilderは購読済みなので正しく受け取れる。
  void _scheduleGuaranteedMessagesEmit() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  /// 狭い画面の`RoomTabBar`から呼ばれる、寄合の切り替え（2026-09-11追加）。
  /// 以前は`pushReplacement`で画面ごと作り直していたが、220msのページ遷移
  /// アニメーションの分だけ切り替えが遅れて見えるうえ、広い画面の
  /// `RoomListPane`（`talks_tab.dart`）と挙動が揃っていなかった。ここでは
  /// `RoomListPane`と同じくローカルstateの変更のみで切り替える一方、
  /// `ChatScreen`自身の`key`は引き続き寄合毎に変わる為、下書き・返信先・
  /// スクロール位置等の「寄合毎にまっさらな状態へ戻す」という既存の挙動は
  /// 変わらない。
  void _switchRoom(String roomId, String roomName) {
    if (roomId == _currentRoomId) return;
    _markRoomRead(roomId);
    final oldKey = _cacheKey;
    final oldEntry = _cacheEntry;
    final newKey = ChatRoomCacheKey(
      isDm: true,
      conversationId: widget.dm.dmId,
      roomId: roomId,
    );
    final newEntry = ref
        .read(chatRoomMessageCacheManagerProvider)
        .attach(newKey);
    newEntry.addListener(_onCacheEntryChanged);
    newEntry.ensureSubscribed(
      () => ref
          .read(directMessageRepositoryProvider)
          .watchMessages(widget.dm.dmId, roomId),
    );
    setState(() {
      _currentRoomId = roomId;
      _currentRoomName = roomName;
      _cacheKey = newKey;
      _cacheEntry = newEntry;
    });
    oldEntry.removeListener(_onCacheEntryChanged);
    ref.read(chatRoomMessageCacheManagerProvider).detach(oldKey, oldEntry);
    _scheduleGuaranteedMessagesEmit();
    Future.microtask(() {
      if (mounted) _openChat.open(_openChatSnapshot(), owner: this);
    });
    ref
        .read(lastOpenedRoomProvider.notifier)
        .setLastRoom(ViewedDm(widget.dm.dmId), roomId);
  }

  Future<void> _loadOlderMessages() {
    return _cacheEntry.loadOlder(
      (before) => ref
          .read(directMessageRepositoryProvider)
          .loadOlderMessages(
            dmId: widget.dm.dmId,
            roomId: _currentRoomId,
            before: before,
          ),
    );
  }

  /// 編集・リアクション・既読・削除等のメッセージ変更操作を実行した後、
  /// 対象が過去日（`ChatRoomMessageCacheEntry.olderMessages`、静的
  /// スナップショット）に含まれていれば最新状態を取り直してローカルに
  /// 反映する（2026-08-21追加、ロジック本体は`_cacheEntry.afterMutation`
  /// 参照）。当日分はFirestoreのライブ購読で自動反映されるため何もしない。
  /// 過去分は`loadOlderMessages`が1回だけの取得の為、これをしないと
  /// 書き込み自体は成功していても画面には一切反映されず「リアクション・
  /// 編集が効かない」ように見えてしまう。
  Future<void> _afterMutation(
    Future<void> Function() action, {
    required List<String> messageIds,
    required Future<Message?> Function(String messageId) fetchMessage,
  }) {
    return _cacheEntry.afterMutation(
      action,
      messageIds: messageIds,
      fetchMessage: fetchMessage,
    );
  }

  @override
  void dispose() {
    Future.microtask(() => _openChat.close(this));
    _cacheEntry.removeListener(_onCacheEntryChanged);
    _cacheManager.detach(_cacheKey, _cacheEntry);
    _messagesController.close();
    super.dispose();
  }

  /// メッセージの送信者アイコン・呼び名をタップした時に、相手のプロフィール
  /// カードを開く（広場側の`GroupChatPane._openProfileCard`と同じ導線）。
  Future<void> _openProfileCard(BuildContext context, String userId) async {
    final user = await ref.read(userRepositoryProvider).getUser(userId);
    if (user == null || !context.mounted) return;
    UserProfileCardDialog.show(
      context,
      currentUser: widget.currentUser,
      user: user,
      conversationId: widget.dm.dmId,
    );
  }

  @override
  Widget build(BuildContext context) => _buildBody(context);

  Widget _buildBody(BuildContext context) {
    // 通話画面はメッセージ表示を差し替えず、画面の上に重ねる（2026-10-23、
    // `CallOverlay`参照）。
    final chatBody = Builder(
      builder: (context) {
        // 横スクロールタブバー表示の有無に関わらず、ピン留め済みメッセージ
        // （`DmRoom.pinnedMessageIds`）を取得するため常に寄合一覧を購読する
        // （2026-08-30変更、以前は横スクロールタブバーが必要な場合のみ
        // 購読していた）。
        return StreamBuilder<List<DmRoom>>(
          stream: ref
              .read(directMessageRepositoryProvider)
              .watchRooms(
                dmId: widget.dm.dmId,
                userId: widget.currentUser.userId,
              ),
          builder: (context, snapshot) =>
              _buildChatScreen(context, snapshot.data),
        );
      },
    );
    // ノートはメッセージ画面を置き換えず、その上に右からスライドインで重ねる
    // （2026-10-07、ユーザー指示）。右スワイプで戻る時に指追従で流れた後ろへ
    // メッセージ画面が見えるようにする為。メッセージ画面は`SlideDrilldown`の
    // masterとして常に同じ位置にマウントし続ける（ノートの開閉で作り直さない）。
    // カレンダー・アルバムもノートと同じく重ねて表示する（2026-10-13、置き換えると
    // 戻るたびにメッセージ画面が作り直され、スクロール位置の復元で一覧が一度上に
    // 上がって落ちる動きが出ていた）。
    // ノート・アルバムは画面全体に重なるダイアログで出す（2026-11-05、
    // `_showNoteDialog`・`_showAlbumDialog`）ので、ここはメッセージ画面だけ。
    return chatBody;
  }

  /// ノート（マークダウン・ドロー）を、画面全体に重なるダイアログで出す（2026-11-05、
  /// アルバムと同じ`showAppDialog`。以前は右からスライドインでペインに重ねていた）。
  Future<void> _showNoteDialog(String noteId) {
    // ポップアップの幅は、本文の幅（半角77字）に合わせて、ノートが開いた後に決める。
    final popupWidth = ValueNotifier<double?>(null);
    return showAlbumDetailPopup(
      context,
      wide: true,
      widthOverride: popupWidth,
      builder: (dialogContext) => NotePaneView(
        isDm: true,
        conversationId: widget.dm.dmId,
        roomId: _currentRoomId,
        noteId: noteId,
        currentUser: widget.currentUser,
        popupWidth: popupWidth,
        onClose: () => Navigator.of(dialogContext).pop(),
      ),
    );
  }

  /// アルバムの詳細を、画面全体に重なるダイアログで出す（2026-11-05、カレンダーの月表示と
  /// 同じ`showAppDialog`。以前はペイン内に重ねていたが、開閉の動きがうまく揃わなかった）。
  Future<void> _showAlbumDialog(Album album) => showAlbumDetailPopup(
    context,
    builder: (dialogContext) => AlbumPaneView(
      isDm: true,
      conversationId: widget.dm.dmId,
      roomId: _currentRoomId,
      album: album,
      currentUserId: widget.currentUser.userId,
      onClose: () => Navigator.of(dialogContext).pop(),
    ),
  );

  Widget _buildChatScreen(BuildContext context, List<DmRoom>? rooms) {
    final strings = ref.watch(appStringsProvider);
    final dmRepository = ref.watch(directMessageRepositoryProvider);
    // 親から渡される`widget.dm`は一時点のスナップショットで、絶縁・既読の提案
    // バナー（`severanceRequestedBy`等）が再読込まで出なかった。ライブの値を
    // 直接watchして、提案・拒否・取り消しの瞬間に反映する（2026-10-13、
    // `DmSettingsPopup`と同じ`watchedDmProvider`）。
    final dm = ref.watch(watchedDmProvider(widget.dm.dmId)).value ?? widget.dm;
    final currentUser = widget.currentUser;
    final roomId = _currentRoomId;
    // 名前の変更を再読込なしで反映する（2026-11-11）。購読中の寄合一覧の値を優先。
    final roomName =
        rooms?.firstWhereOrNull((r) => r.roomId == roomId)?.name ??
        _currentRoomName;
    final otherUserId = dm.otherUserId(currentUser.userId);
    // `@`メンションの候補（一対は相手のみ、2026-10-11追加）。
    final mentionCandidates = buildDmMentionCandidates(
      otherUser: ref.watch(watchedUserProvider(otherUserId)).value,
      conversationId: dm.dmId,
    );
    // 横スクロールタブバーは、単一モード・広い画面のサイドバー使用中は
    // 表示しない（`rooms`自体はピン留め機能のため常に購読しているが、タブ
    // バーの表示可否とは独立に判定する）。
    final showRoomTabBar = widget.showRoomTabBar && dm.roomsEnabled;
    final currentRoom = rooms?.firstWhereOrNull((r) => r.roomId == roomId);
    final blockedIds =
        ref.watch(blockedUserIdsProvider(currentUser.userId)).value ?? const {};
    final isBlocked = blockedIds.contains(otherUserId);
    // ブロック中は相手からのメッセージを表示しない（自分が送った過去分は
    // 引き続き見える）。サーバー側の送信拒否ではなく、クライアント側の
    // 表示抑制で実現する（`BlockRepository`のコメント参照）。
    // hiddenForに自分のuserIdが含まれるメッセージ（範囲選択削除で自分が
    // 削除したもの）も、相手には見えたままここでは表示しないだけにする。
    // liveTailMessages（最新の件数窓）・olderMessages（それより古い蓄積分）は
    // いずれもFirestoreクエリ側で既にsentAt降順（watchMessages/
    // loadOlderMessages参照）。olderMessagesは常にlive窓より古く重複しない
    // よう`ChatRoomMessageCacheEntry`が保つ設計の為、単純結合するだけで全体が
    // 降順ソート済みになる。以前はここで毎回O(n log n)の再ソートを
    // 行っていたが、遡るたびにolderMessagesが際限なく増えるため
    // 遡るほどコストが増大し、スクロールバックのたびにカクつく原因の
    // 一つになっていた（2026-09-07修正）。
    final combined = <Message>[
      ..._cacheEntry.liveTailMessages,
      ..._cacheEntry.olderMessages,
    ];
    final filteredMessages = combined
        .where((m) => !m.hiddenFor.contains(currentUser.userId))
        .where((m) => !isBlocked || m.senderId != otherUserId)
        .toList();
    // messagesStreamに渡すstream自体のidentityを固定する為、値は
    // `_messagesController`へ流し込む（`_messagesController`のdocコメント
    // 参照）。
    // 受信前の空の一覧は流さない。流すと「まだメッセージはありません」が出る（2026-12-08）。
    if (_cacheEntry.hasReceivedLive || combined.isNotEmpty) {
      _messagesController.add(filteredMessages);
    }
    // 寄合タブバーは`ChatScreen`の外（`ChatScreen`のkeyがroomId込みで
    // 部屋切替のたびに作り直されるのに対し、この`_buildChatScreen`自体は
    // 生き続ける）に配置する（2026-09-14変更、詳細は下の`return`直前の
    // コメント参照）。
    final convPrefs = ref
        .watch(conversationPrefsProvider(currentUser.userId))
        .value?[dm.dmId];
    final unreadByRoom = convPrefs?.unreadByRoom ?? const <String, int>{};
    // 開いている寄合の未読に加え、一覧に出る会話全体の未読数（`unreadCount`）も、
    // 他の寄合に未読が残っていなければ戻す。寄合毎の数と会話全体の数がずれて
    // 全体の数だけ残ると、別の語らいへ移るまで消えなかった（2026-11-02）。
    final otherRoomsUnread = unreadByRoom.entries
        .where((e) => e.key != roomId)
        .fold<int>(0, (sum, e) => sum + e.value);
    final totalUnread = convPrefs?.unreadCount ?? 0;
    _resetUnreadWhileViewing(
      dm.dmId,
      roomId,
      (unreadByRoom[roomId] ?? 0) + (otherRoomsUnread == 0 ? totalUnread : 0),
    );
    final RoomTabBar Function(
      List<Board> boards,
      String? activeBoardId,
      List<Notice> notices,
      String? activeNoticeId,
    )?
    roomTabBarBuilder = (!showRoomTabBar || rooms == null)
        ? null
        : (boards, activeBoardId, notices, activeNoticeId) => RoomTabBar(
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
                  unreadCount: boardUnreadTotal(unreadByRoom, b.boardId),
                ),
            ],
            selectedBoardId: activeBoardId,
            itemOrder: dm.itemOrder,
            onSelectBoard: (b) {
              if (b.boardId == _boardId) return;
              leaveBoardWithCollapse(ref, _boardId, () {
                if (!mounted) return;
                setState(() {
                  _noticeId = null;
                  _boardId = b.boardId;
                });
              });
            },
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
                      : (unreadByRoom['notice:${n.noticeId}'] ?? 0),
                ),
            ],
            selectedNoticeId: activeNoticeId,
            onSelectNotice: (n) {
              leaveBoardWithCollapse(ref, _boardId, () {
                if (!mounted) return;
                setState(() {
                  _boardId = null;
                  _noticeId = n.noticeId;
                });
              });
            },
            rooms: [
              for (final r in rooms)
                (
                  roomId: r.roomId,
                  name: r.name,
                  unreadCount: r.roomId == roomId
                      ? 0
                      : (unreadByRoom[r.roomId] ?? 0),
                ),
            ],
            selectedRoomId: roomId,
            maxWidth:
                MediaQuery.sizeOf(context).width -
                MediaQuery.paddingOf(context).horizontal,
            textScaler: MediaQuery.textScalerOf(context),
            isGekiga: ref.watch(gekigaBoxedListProvider),
            onSelectRoom: (room) {
              leaveBoardWithCollapse(ref, _boardId, () {
                if (!mounted) return;
                if (_boardId != null || _noticeId != null) {
                  setState(() {
                    _boardId = null;
                    _noticeId = null;
                  });
                }
                _switchRoom(room.roomId, room.name);
              });
            },
            conversationId: dm.dmId,
            onCreateRoom: (name) =>
                dmRepository.createRoom(dmId: dm.dmId, name: name),
            onPromptCreateNotice: () async {
              final id = await promptAndCreateNotice(
                context,
                ref,
                dm: dm,
                creatorId: currentUser.userId,
              );
              if (id == null || !mounted) return;
              setState(() {
                _boardId = null;
                _noticeId = id;
              });
            },
            onCreateBoard: () => createBoardAndOpen(
              context,
              ref,
              isDm: true,
              parentId: dm.dmId,
              currentUser: currentUser,
              canManage: true,
              allMemberIds: dm.participants,
              onCreated: (id) => setState(() {
                _noticeId = null;
                _boardId = id;
              }),
            ),
          );
    final chatScreenCore = ChatScreen(
      key: ValueKey('dm-${dm.dmId}-$roomId'),
      title: roomName,
      // 一対は、寄合がオンの時だけ、寄合の名前を出す。人数・アイコンは出さない（2026-12-07）。
      nameLine: dm.roomsEnabled
          ? ChatNameLineData(
              name: roomName,
              memberIds: const [],
              conversationId: dm.dmId,
              showCount: false,
            )
          : null,
      currentUserId: currentUser.userId,
      isDm: true,
      conversationId: dm.dmId,
      roomId: roomId,
      customEmojis: kStandardEmojiPaths,
      mentionCandidates: mentionCandidates,
      onSenderTap: (userId) => _openProfileCard(context, userId),
      onOpenNote: _showNoteDialog,
      initialScrollAnchor: _cacheEntry.lastScrollAnchor,
      // 旧寄合のChatScreenのdispose時に新寄合のentryへ書き込まないよう、
      // 作成時点のentryを束縛しておく。
      onDisposeScrollAnchor: _scrollAnchorSaver(_cacheEntry),
      messagesStream: _messagesController.stream,
      scheduledSendEnabled: true,
      onLoadOlderMessages: _loadOlderMessages,
      isLoadingOlderMessages: _cacheEntry.isLoadingOlder,
      hasMoreHistory: _cacheEntry.hasMoreHistory,
      onSend:
          (
            content, {
            silent = false,
            replyTo,
            mentions = MessageMentions.none,
            sendAt,
          }) async {
            if (isBlocked) {
              showAutoDismissBanner(
                context,
                message: strings.conversationBlockedCannotSend,
              );
              return;
            }
            await dmRepository.sendTextMessage(
              dmId: dm.dmId,
              roomId: roomId,
              senderId: currentUser.userId,
              senderRhingSeed: currentUser.rhingSeed,
              content: content,
              silent: silent,
              replyTo: replyTo,
              mentions: mentions,
              sendAt: sendAt,
            );
          },
      onSendAttachment:
          (attachment, {onProgress, caption, replyTo, sendAt}) async {
            if (isBlocked) {
              showAutoDismissBanner(
                context,
                message: strings.conversationBlockedCannotSend,
              );
              return;
            }
            await dmRepository.sendAttachmentMessage(
              dmId: dm.dmId,
              roomId: roomId,
              senderId: currentUser.userId,
              senderRhingSeed: currentUser.rhingSeed,
              bytes: attachment.bytes,
              fileName: attachment.fileName,
              contentType: attachment.contentType,
              quality: attachment.quality,
              onProgress: onProgress,
              caption: caption,
              replyTo: replyTo,
              sendAt: sendAt,
            );
          },
      onSendMultiAttachment:
          (attachments, {onProgress, caption, replyTo, sendAt}) async {
            if (isBlocked) {
              showAutoDismissBanner(
                context,
                message: strings.conversationBlockedCannotSend,
              );
              return;
            }
            await dmRepository.sendMultiAttachmentMessage(
              dmId: dm.dmId,
              roomId: roomId,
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
              sendAt: sendAt,
            );
          },
      onSendSticker: (sticker, {sendAt, replyTo}) async {
        if (isBlocked) {
          showAutoDismissBanner(
            context,
            message: strings.conversationBlockedCannotSend,
          );
          return;
        }
        await dmRepository.sendStickerMessage(
          dmId: dm.dmId,
          roomId: roomId,
          senderId: currentUser.userId,
          senderRhingSeed: currentUser.rhingSeed,
          stickerId: sticker.stickerId,
          stickerName: sticker.name,
          stickerUrl: sticker.imageUrl,
          sendAt: sendAt,
          replyTo: replyTo,
        );
      },
      onCallPressed: widget.onCallPressed == null
          ? null
          : () => widget.onCallPressed!(roomId),
      onVideoCallPressed: widget.onVideoCallPressed == null
          ? null
          : () => widget.onVideoCallPressed!(roomId),
      onUrgentCallPressed: widget.onUrgentCallPressed == null
          ? null
          : () => widget.onUrgentCallPressed!(roomId),
      onUrgentVideoCallPressed: widget.onUrgentVideoCallPressed == null
          ? null
          : () => widget.onUrgentVideoCallPressed!(roomId),
      // 既読の無効化は、会話に極みの人がいる間だけ効く（2026-10-17）。
      readReceiptsEnabled:
          dm.readReceiptsEnabled ||
          !ref.watch(
            conversationHasKiwamiProvider(
              ([...dm.participants]..sort()).join(','),
            ),
          ),
      onViewed: () => ref
          .read(conversationPrefsRepositoryProvider)
          .setLastRead(
            userId: currentUser.userId,
            conversationId: dm.dmId,
            roomId: roomId,
          ),
      onMarkRead: (messageIds) => _afterMutation(
        () async {
          await Future.wait([
            dmRepository.markMessagesRead(
              dmId: dm.dmId,
              roomId: roomId,
              userId: currentUser.userId,
              messageIds: messageIds,
            ),
            // 語らい一覧の「未読優先」並べ替え用に、この語らいを既読にした
            // 時刻を記録する（2026-09-02追加）。
            ref
                .read(conversationPrefsRepositoryProvider)
                .setLastRead(
                  userId: currentUser.userId,
                  conversationId: dm.dmId,
                  roomId: roomId,
                ),
          ]);
        },
        messageIds: messageIds,
        fetchMessage: (id) => dmRepository.getMessage(
          dmId: dm.dmId,
          roomId: roomId,
          messageId: id,
        ),
      ),
      onHideMessages: (messageIds) => _afterMutation(
        () => dmRepository.hideMessagesForMe(
          dmId: dm.dmId,
          roomId: roomId,
          userId: currentUser.userId,
          messageIds: messageIds,
        ),
        messageIds: messageIds,
        fetchMessage: (id) => dmRepository.getMessage(
          dmId: dm.dmId,
          roomId: roomId,
          messageId: id,
        ),
      ),
      onEditMessage: (messageId, newContent) => _afterMutation(
        () => dmRepository.editMessage(
          dmId: dm.dmId,
          roomId: roomId,
          messageId: messageId,
          newContent: newContent,
        ),
        messageIds: [messageId],
        fetchMessage: (id) => dmRepository.getMessage(
          dmId: dm.dmId,
          roomId: roomId,
          messageId: id,
        ),
      ),
      onUnsendMessage: (messageId) => _afterMutation(
        () => dmRepository.unsendMessage(
          dmId: dm.dmId,
          roomId: roomId,
          messageId: messageId,
          userId: widget.currentUser.userId,
        ),
        messageIds: [messageId],
        fetchMessage: (id) => dmRepository.getMessage(
          dmId: dm.dmId,
          roomId: roomId,
          messageId: id,
        ),
      ),
      onSetReaction: (messageId, emojis) => _afterMutation(
        () => dmRepository.setReaction(
          dmId: dm.dmId,
          roomId: roomId,
          messageId: messageId,
          userId: currentUser.userId,
          emojis: emojis,
        ),
        messageIds: [messageId],
        fetchMessage: (id) => dmRepository.getMessage(
          dmId: dm.dmId,
          roomId: roomId,
          messageId: id,
        ),
      ),
      onDeclineAccountDeletionNotice: (messageId) => _afterMutation(
        () => dmRepository.declineAccountDeletionNotice(
          dmId: dm.dmId,
          roomId: roomId,
          messageId: messageId,
        ),
        messageIds: [messageId],
        fetchMessage: (id) => dmRepository.getMessage(
          dmId: dm.dmId,
          roomId: roomId,
          messageId: id,
        ),
      ),
      onDeleteAfterAccountDeletion: () => dmRepository
          .deleteDmAfterAccountDeletion(dm.dmId, userId: currentUser.userId),
      onFetchMessagesAround: (messageId) => dmRepository.getMessagesAround(
        dmId: dm.dmId,
        roomId: roomId,
        messageId: messageId,
      ),
      pinnedMessageIds: currentRoom?.pinnedMessageIds ?? const [],
      onFetchMessage: (messageId) => dmRepository.getMessage(
        dmId: dm.dmId,
        roomId: roomId,
        messageId: messageId,
      ),
      onPinMessage: (messageId) => dmRepository.pinMessage(
        dmId: dm.dmId,
        roomId: roomId,
        messageId: messageId,
      ),
      onUnpinMessage: (messageId) => dmRepository.unpinMessage(
        dmId: dm.dmId,
        roomId: roomId,
        messageId: messageId,
      ),
      menuAnchorKey: _menuAnchorKey,
      extraActions: [
        TutorialTarget(
          id: TutorialTargetIds.chatAlbumButton,
          child: _AlbumButton(
            isDm: true,
            conversationId: dm.dmId,
            roomId: roomId,
            currentUserId: currentUser.userId,
            onOpenAlbum: _showAlbumDialog,
            menuAnchorKey: _menuAnchorKey,
          ),
        ),
        TutorialTarget(
          id: TutorialTargetIds.chatNoteButton,
          child: NoteButton(
            isDm: true,
            conversationId: dm.dmId,
            roomId: roomId,
            currentUser: currentUser,
            onNoteSelected: _showNoteDialog,
            menuAnchorKey: _menuAnchorKey,
          ),
        ),
        _PollButton(
          isDm: true,
          conversationId: dm.dmId,
          roomId: roomId,
          currentUser: currentUser,
          menuAnchorKey: _menuAnchorKey,
        ),
        TutorialTarget(
          id: TutorialTargetIds.chatCalendarButton,
          child: _CalendarButton(
            isDm: true,
            conversationId: dm.dmId,
            roomId: roomId,
            currentUser: currentUser,
            menuAnchorKey: _menuAnchorKey,
          ),
        ),
        _DmMenuButton(
          currentUser: currentUser,
          dm: dm,
          otherUserId: otherUserId,
          roomId: roomId,
          roomName: roomName,
          showRoomTabBar: widget.showRoomTabBar,
          menuAnchorKey: _menuAnchorKey,
        ),
      ],
      banner: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dm.severanceDeclinedBy != null &&
              dm.severanceDeclinedBy != currentUser.userId)
            _SeveranceDeclinedBanner(dmId: dm.dmId),
          if (dm.severanceRequestedBy != null)
            _SeveranceBanner(
              currentUserId: currentUser.userId,
              dm: dm,
              otherUserId: otherUserId,
            ),
          if (dm.readReceiptsProposalBy != null)
            _ReadReceiptsProposalBanner(
              currentUserId: currentUser.userId,
              dm: dm,
            ),
          ChatTaskBanner(
            isDm: true,
            conversationId: dm.dmId,
            roomId: roomId,
            currentUserId: currentUser.userId,
          ),
          // 音声を再生している間だけ出る（予定などのバナーのさらに下）。
          const AudioPlaybackBanner(),
        ],
      ),
    );
    // 開いている間は「いま見ている」ことを記録し、通知を止める（2026-11-13）。
    final chatScreen = RoomViewingPresence(
      userId: currentUser.userId,
      conversationId: dm.dmId,
      roomId: roomId,
      child: chatScreenCore,
    );
    if (roomTabBarBuilder == null) return chatScreen;
    // 談論・お触れ（寄合タブバーに並べたもの）を開いている間は、メッセージ画面の代わりに
    // それを出す（2026-12-02、お触れは2026-12-07）。タブバーは出したまま。
    return StreamBuilder<List<Notice>>(
      stream: _noticesStream,
      builder: (context, noticeSnapshot) {
        final notices = noticeSnapshot.data ?? const <Notice>[];
        // 通知のタップで開くお触れ。見つけたら選んで、印を消す。
        final pendingNoticeId = ref.watch(pendingNoticeIdProvider);
        if (pendingNoticeId != null &&
            notices.any((n) => n.noticeId == pendingNoticeId)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            ref.read(pendingNoticeIdProvider.notifier).set(null);
            setState(() {
              _boardId = null;
              _noticeId = pendingNoticeId;
            });
          });
        }
        final activeNoticeId =
            (_noticeId != null && notices.any((n) => n.noticeId == _noticeId))
            ? _noticeId
            : null;
        return StreamBuilder<List<Board>>(
          stream: _boardsStream,
          builder: (context, boardSnapshot) {
            final boards = boardSnapshot.data ?? const <Board>[];
            final activeBoardId =
                (_boardId != null && boards.any((b) => b.boardId == _boardId))
                ? _boardId
                : null;
            return Column(
              children: [
                roomTabBarBuilder(
                  boards,
                  activeBoardId,
                  notices,
                  activeNoticeId,
                ),
                CallPresenceBar(
                  conversationId: dm.dmId,
                  roomIds: {for (final r in rooms ?? const []) r.roomId},
                ),
                Expanded(
                  child: activeNoticeId != null
                      ? NoticePaneHost(
                          key: ValueKey('tabbar-notice-$activeNoticeId'),
                          noticeId: activeNoticeId,
                          dmId: dm.dmId,
                          currentUser: currentUser,
                          onGone: () => setState(() => _noticeId = null),
                        )
                      : activeBoardId != null
                      ? BoardPaneHost(
                          key: ValueKey('tabbar-board-$activeBoardId'),
                          boardId: activeBoardId,
                          isDm: true,
                          parentId: dm.dmId,
                          currentUser: currentUser,
                          canManage: true,
                          allMemberIds: dm.participants,
                          onGone: () => setState(() => _boardId = null),
                        )
                      : MediaQuery.removePadding(
                          context: context,
                          removeTop: true,
                          child: chatScreen,
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// 絶縁の提案・同意待ちを常時表示するバナー（DmChatPaneの[ChatScreen.banner]に
/// 渡す）。提案した本人には「取り消す」、相手には「同意する／今は同意しない」
/// を出す。
class _SeveranceBanner extends ConsumerWidget {
  const _SeveranceBanner({
    required this.currentUserId,
    required this.dm,
    required this.otherUserId,
  });

  final String currentUserId;
  final DirectMessage dm;
  final String otherUserId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final isProposedByMe = dm.severanceRequestedBy == currentUserId;

    return ProposalBannerLayout(
      message: Text(
        isProposedByMe
            ? strings.severanceBannerWaitingForOther
            : strings.severanceBannerProposedByOther,
      ),
      actions: [
        if (isProposedByMe)
          TextButton(
            onPressed: () => ref
                .read(directMessageRepositoryProvider)
                .cancelSeverance(dm.dmId),
            child: Text(strings.severanceBannerCancelButton),
          )
        else ...[
          TextButton(
            onPressed: () => ref
                .read(directMessageRepositoryProvider)
                .declineSeverance(dmId: dm.dmId, userId: currentUserId),
            child: Text(strings.severanceBannerDeclineButton),
          ),
          FilledButton(
            style: proposalAcceptButtonStyle(),
            onPressed: () => SeveranceDialog.show(
              context,
              mode: SeveranceDialogMode.accept,
              dmId: dm.dmId,
              currentUserId: currentUserId,
              otherUserId: otherUserId,
            ),
            child: Text(strings.severanceBannerAcceptButton),
          ),
        ],
      ],
    );
  }
}

/// 絶縁の提案を相手に拒否された提案者に出すバナー（2026-10-11追加）。
/// 「OK」で確認済みにして閉じる（[DirectMessage.severanceDeclinedBy]をクリア）。
/// 表示するかどうか（拒否したのが自分でない時だけ）は呼び出し側で判定する。
class _SeveranceDeclinedBanner extends ConsumerWidget {
  const _SeveranceDeclinedBanner({required this.dmId});

  final String dmId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    return ProposalBannerLayout(
      message: Text(strings.severanceBannerDeclinedByOther),
      actions: [
        TextButton(
          onPressed: () => ref
              .read(directMessageRepositoryProvider)
              .dismissSeveranceDeclined(dmId),
          child: Text(strings.severanceBannerDeclinedOkButton),
        ),
      ],
    );
  }
}

/// 既読オン/オフの変更提案・承認待ちを常時表示するバナー（[_SeveranceBanner]
/// と同じ構造）。提案は常に現在の[DirectMessage.readReceiptsEnabled]を
/// 反転させることを意味する為、方向（オン/オフどちらへの提案か）は
/// `!dm.readReceiptsEnabled`から導出する。オフへの提案を承認する場合のみ、
/// 確定前に既読履歴が消える旨の確認ダイアログを挟む。
class _ReadReceiptsProposalBanner extends ConsumerWidget {
  const _ReadReceiptsProposalBanner({
    required this.currentUserId,
    required this.dm,
  });

  final String currentUserId;
  final DirectMessage dm;

  Future<void> _accept(
    BuildContext context,
    WidgetRef ref,
    Strings strings,
    bool turningOn,
  ) async {
    if (!turningOn) {
      final confirmed = await confirmDisableReadReceipts(context, strings);
      if (!confirmed) return;
    }
    await ref
        .read(directMessageRepositoryProvider)
        .acceptReadReceiptsToggle(dmId: dm.dmId, currentUserId: currentUserId);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final isProposedByMe = dm.readReceiptsProposalBy == currentUserId;
    final turningOn = !dm.readReceiptsEnabled;
    // 一覧と同じ決め方（呼び名優先、2026-12-10）。空なら、最後の手段としてSeed。
    final listed = watchDmListLabel(ref, dm, currentUserId);
    final otherLabel = listed.isEmpty
        ? '@${dm.otherRhingSeed(currentUserId)}'
        : listed;

    return ProposalBannerLayout(
      message: Text(
        isProposedByMe
            ? (turningOn
                  ? strings.conversationReadReceiptsBannerWaitingOn
                  : strings.conversationReadReceiptsBannerWaitingOff)
            : (turningOn
                  ? strings.conversationReadReceiptsBannerProposedOn(otherLabel)
                  : strings.conversationReadReceiptsBannerProposedOff(
                      otherLabel,
                    )),
      ),
      actions: [
        if (isProposedByMe)
          TextButton(
            onPressed: () => ref
                .read(directMessageRepositoryProvider)
                .cancelReadReceiptsToggleProposal(dm.dmId),
            child: Text(strings.conversationReadReceiptsBannerCancelButton),
          )
        else ...[
          TextButton(
            onPressed: () => ref
                .read(directMessageRepositoryProvider)
                .cancelReadReceiptsToggleProposal(dm.dmId),
            child: Text(strings.conversationReadReceiptsBannerDeclineButton),
          ),
          FilledButton(
            onPressed: () => _accept(context, ref, strings, turningOn),
            child: Text(strings.conversationReadReceiptsBannerAcceptButton),
          ),
        ],
      ],
    );
  }
}

/// 寄合単位の共有アルバムを開くボタン（2026-08-30追加）。一対・広場どちらの
/// 寄合でも使う共通ウィジェット（ハンバーガーメニューの項目ではなくAppBarの
/// 専用アイコンにする方針、ユーザー確定）。
class _AlbumButton extends ConsumerStatefulWidget {
  const _AlbumButton({
    required this.isDm,
    required this.conversationId,
    required this.roomId,
    required this.currentUserId,
    required this.onOpenAlbum,
    this.menuAnchorKey,
  });

  final bool isDm;
  final String conversationId;
  final String roomId;
  final String currentUserId;

  /// アルバムをこの語らいの表示領域内に開く（2026-09-07変更。当初は
  /// `Navigator.push`で全画面ルートとして開いていたが、ノート・カレンダーと
  /// 同様ワイド画面でフレンド/寄合一覧のサイドバーまで覆ってしまう不具合が
  /// あった為、`DmChatPane`/`GroupChatPane`自身の表示領域内で
  /// `_openAlbum`（ローカルなオブジェクト切り替え）を差し替える方式に変更した）。
  final ValueChanged<Album> onOpenAlbum;

  /// ハンバーガーメニューボタンの位置（2026-09-12追加、狭い画面での
  /// ポップアップ位置統一に使う。`button_anchored_menu.dart`参照）。
  final GlobalKey? menuAnchorKey;

  @override
  ConsumerState<_AlbumButton> createState() => _AlbumButtonState();
}

class _AlbumButtonState extends ConsumerState<_AlbumButton> {
  // ボタンの真下にポップアップを開くための位置計算に使う
  // （`chat_screen.dart`の`_pinButtonKey`/`_openPinnedMessagesPopup`と同じ
  // パターン、2026-08-30変更: フルスクリーン遷移だったAlbumListScreenを
  // ピン留めと同様のポップアップに置き換えた、ユーザー指示）。
  final _buttonKey = GlobalKey();

  VoidCallback? _unregisterTrigger;

  @override
  void initState() {
    super.initState();
    // ドロップダウンを開いたまま、このボタンを押して直接切り替えられるように
    // 登録する（2026-10-10追加、`HeaderMenuSwitcher`参照）。
    _unregisterTrigger = registerHeaderMenuTrigger(
      context,
      _buttonKey,
      _openAlbumPopup,
    );
  }

  @override
  void dispose() {
    _unregisterTrigger?.call();
    super.dispose();
  }

  Future<void> _openAlbumPopup() async {
    final position = computeButtonAnchoredMenuPosition(
      context,
      buttonKey: _buttonKey,
      narrowAnchorKey: widget.menuAnchorKey,
    );
    if (position == null) return;

    final selected = await showAlbumPopup(
      context,
      position: position,
      anchorKey: _buttonKey,
      isDm: widget.isDm,
      conversationId: widget.conversationId,
      roomId: widget.roomId,
      currentUserId: widget.currentUserId,
    );
    if (selected == null || !mounted) return;
    widget.onOpenAlbum(selected);
  }

  @override
  Widget build(BuildContext context) {
    final uiStyle = ref.watch(appUiStyleProvider);
    return IconButton(
      key: _buttonKey,
      tooltip: '',
      icon: switch (uiStyle) {
        AppUiStyle.gekiga => const GekigaIconBadge(
          icon: Icons.photo_library_outlined,
          size: 32,
          seed: gekigaToolbarIconSeed,
        ),
        AppUiStyle.glass => const GlassIconBadge(
          icon: Icons.photo_library_outlined,
          size: 32,
          opaque: true,
        ),
        AppUiStyle.block || AppUiStyle.chalk => const BlockIconBadge(
          icon: Icons.photo_library_outlined,
        ),
        AppUiStyle.flat ||
        AppUiStyle.slant => FlatIconBadge(icon: Icons.photo_library_outlined),
        AppUiStyle.kinari => KinariIconBadge(
          icon: Icons.photo_library_outlined,
        ),
      },
      onPressed: _openAlbumPopup,
    );
  }
}

/// 寄合単位の共有カレンダーを開くボタン（2026-09-01追加）。[_AlbumButton]と
/// 同じ構成。そのアカウントで初めて開いた時（[AppUser.
/// googleCalendarSyncEnabled]が未確認＝null）だけ、Googleカレンダー同期の
/// 許可を確認するダイアログを挟む（ユーザー確定仕様）。
class _CalendarButton extends ConsumerStatefulWidget {
  const _CalendarButton({
    required this.isDm,
    required this.conversationId,
    required this.roomId,
    required this.currentUser,
    this.menuAnchorKey,
  });

  final bool isDm;
  final String conversationId;
  final String roomId;
  final AppUser currentUser;

  /// 狭い画面でポップアップの位置をそろえる基準のキー（[_AlbumButton]と同じ）。
  final GlobalKey? menuAnchorKey;

  @override
  ConsumerState<_CalendarButton> createState() => _CalendarButtonState();
}

class _CalendarButtonState extends ConsumerState<_CalendarButton> {
  final _linkCoordinator = GoogleCalendarLinkCoordinator();
  final _buttonKey = GlobalKey();

  VoidCallback? _unregisterTrigger;

  @override
  void initState() {
    super.initState();
    // ドロップダウンを開いたまま、このボタンを押して直接切り替えられるように
    // 登録する（2026-10-10追加、`HeaderMenuSwitcher`参照）。
    _unregisterTrigger = registerHeaderMenuTrigger(
      context,
      _buttonKey,
      _openCalendarPopup,
    );
  }

  @override
  void dispose() {
    _unregisterTrigger?.call();
    super.dispose();
  }

  /// [widget.currentUser]はログイン時に一度だけ取得されたスナップショットが
  /// props経由でここまで伝播しているだけで、Firestore書き込み後も自動的には
  /// 更新されない（`AuthGate`〜`HomeScreen`間、2026-09-01発覚）。そのため
  /// `googleCalendarSyncEnabled`の最新値は`watchedUserProvider`（`profile_tab.dart`
  /// が同種のバグ修正に使ったのと同じ既存パターン）で別途購読する。`build()`で
  /// `ref.watch`して購読を維持しておき（下記）、イベントハンドラ側では
  /// `ref.read`で最新値を読む（ストリームが未取得の間だけpropsの値に
  /// フォールバック）。
  bool? get _googleCalendarSyncEnabled {
    final liveUser = ref.read(watchedUserProvider(widget.currentUser.userId));
    return liveUser.asData?.value?.googleCalendarSyncEnabled ??
        widget.currentUser.googleCalendarSyncEnabled;
  }

  /// 専用カレンダーのid（[AppUser.googleCalendarId]参照）。
  /// `_googleCalendarSyncEnabled == true`なのにこれがnullなのは、
  /// `calendar.events`スコープでprimaryカレンダーに直書きしていた旧方式の
  /// 時代に連携済みだったユーザー（2026-09-23の専用カレンダー方式への
  /// 移行前）。旧スコープの同意は新スコープ`calendar.app.created`を
  /// 自動的にはカバーしない為、このままでは`CalendarSyncBootstrap`が
  /// 永久に同期をスキップし続ける「壊れた」状態になる（下記
  /// `_maybeShowSyncOptInDialog`参照）。
  String? get _googleCalendarId {
    final liveUser = ref.read(watchedUserProvider(widget.currentUser.userId));
    return liveUser.asData?.value?.googleCalendarId ??
        widget.currentUser.googleCalendarId;
  }

  Future<void> _maybeShowSyncOptInDialog() async {
    final syncEnabled = _googleCalendarSyncEnabled;
    if (syncEnabled == false) return;
    if (syncEnabled == true && _googleCalendarId != null) return;

    if (syncEnabled == true) {
      // 旧スコープ時代に連携済みだったが専用カレンダーが未作成の壊れた状態
      // （[_googleCalendarId]のドキュメントコメント参照）。既に一度同意して
      // いる為、DaiDai独自の確認ダイアログは出さず直接再連携する
      // （Google側の同意画面自体は新スコープ未カバーのため結果的に表示される）。
      await _connect();
      return;
    }

    final strings = ref.read(appStringsProvider);
    final isGlass =
        ProviderScope.containerOf(context).read(appUiStyleProvider) ==
        AppUiStyle.glass;
    final accepted = await showAppDialog<bool>(
      context: context,
      builder: (context) {
        final title = Text(strings.calendarSyncOptInDialogTitle);
        final content = Text(strings.calendarSyncOptInDialogMessage);
        final actions = [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.calendarSyncOptInDeclineButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.calendarSyncOptInAcceptButton),
          ),
        ];
        return isGlass
            ? GlassAlertDialog(title: title, content: content, actions: actions)
            : KeyboardAlertDialog(
                title: title,
                content: content,
                actions: actions,
              );
      },
    );
    if (!mounted) return;

    if (accepted == false) {
      await ref
          .read(userRepositoryProvider)
          .setGoogleCalendarSyncEnabled(widget.currentUser.userId, false);
      return;
    }
    if (accepted != true) return;

    await _connect();
  }

  Future<void> _connect() async {
    final strings = ref.read(appStringsProvider);
    try {
      final calendarId = await _linkCoordinator.connect();
      // キャンセルされた場合(calendarId == null)はnullのまま据え置き、
      // 次回このボタンを開いた時に再度確認する。
      if (calendarId != null) {
        await ref
            .read(userRepositoryProvider)
            .setGoogleCalendarSyncEnabled(
              widget.currentUser.userId,
              true,
              calendarId: calendarId,
            );
      }
    } on GoogleCalendarNotConfiguredException {
      // Web版のOAuthクライアントID未設定（Phase 0未完了）。同期は使えないが
      // カレンダー機能自体はブロックしない。初回の期待外れに気づけるよう
      // ここだけは無言にせずバナーで知らせる。
      if (mounted) {
        showAutoDismissBanner(
          context,
          message: strings.calendarSyncSetupIncompleteError,
        );
      }
    } catch (e) {
      // それ以外の失敗（ネットワークエラー・Google Calendar API呼び出しの
      // 失敗等）。`connect()`はユーザーがキャンセルした場合は例外を投げず
      // nullを返す設計の為、ここに来るのは実際の失敗のみ。無言にすると
      // 「連携したのに何も起きない」という原因不明の不具合に見えてしまうため、
      // カレンダー機能自体はブロックしないままバナーで知らせる。
      if (mounted) {
        showAutoDismissBanner(context, message: '$e');
      }
    }
  }

  /// カレンダーボタン: 真下のドロップダウンに今後の予定を一覧し（アルバム・投票・
  /// ノートと同じ形式、2026-10-30変更）、予定を選ぶと詳細ダイアログ、月表示ボタンで
  /// 月表示のポップアップを開く。初めて開く時だけ、Googleカレンダー同期の確認を挟む。
  Future<void> _openCalendarPopup() async {
    await _maybeShowSyncOptInDialog();
    if (!mounted) return;
    final position = computeButtonAnchoredMenuPosition(
      context,
      buttonKey: _buttonKey,
      narrowAnchorKey: widget.menuAnchorKey,
    );
    if (position == null) return;

    final result = await showCalendarPopup(
      context,
      position: position,
      anchorKey: _buttonKey,
      isDm: widget.isDm,
      conversationId: widget.conversationId,
      roomId: widget.roomId,
      currentUser: widget.currentUser,
    );
    if (result == null || !mounted) return;
    switch (result) {
      case CalendarPopupEvent(:final event):
        await showCalendarEventDetailDialog(
          context,
          isDm: widget.isDm,
          conversationId: widget.conversationId,
          roomId: widget.roomId,
          event: event,
          currentUser: widget.currentUser,
        );
      case CalendarPopupOpenMonth():
        await showCalendarMonthDialog(
          context,
          isDm: widget.isDm,
          conversationId: widget.conversationId,
          roomId: widget.roomId,
          currentUser: widget.currentUser,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final uiStyle = ref.watch(appUiStyleProvider);
    // 購読を維持するためだけにwatchする（値自体はイベントハンドラ側で
    // `_googleCalendarSyncEnabled`経由のref.readから読む）。
    ref.watch(watchedUserProvider(widget.currentUser.userId));
    return IconButton(
      key: _buttonKey,
      tooltip: '',
      icon: switch (uiStyle) {
        AppUiStyle.gekiga => const GekigaIconBadge(
          icon: Icons.event_outlined,
          size: 32,
          seed: gekigaToolbarIconSeed,
        ),
        AppUiStyle.glass => const GlassIconBadge(
          icon: Icons.event_outlined,
          size: 32,
          opaque: true,
        ),
        AppUiStyle.block ||
        AppUiStyle.chalk => const BlockIconBadge(icon: Icons.event_outlined),
        AppUiStyle.flat ||
        AppUiStyle.slant => FlatIconBadge(icon: Icons.event_outlined),
        AppUiStyle.kinari => KinariIconBadge(icon: Icons.event_outlined),
      },
      onPressed: _openCalendarPopup,
    );
  }
}

/// 寄合単位の投票一覧を開くボタン（2026-09-06追加）。[_AlbumButton]と同じ
/// 「ボタン真下にポップアップ」方式（`showPollPopup`、
/// `poll_popup_content.dart`参照）で、選ばれた投票を`PollDetailDialog`で開く。
class _PollButton extends ConsumerStatefulWidget {
  const _PollButton({
    required this.isDm,
    required this.conversationId,
    required this.roomId,
    required this.currentUser,
    this.menuAnchorKey,
  });

  final bool isDm;
  final String conversationId;
  final String roomId;
  final AppUser currentUser;

  /// ハンバーガーメニューボタンの位置（2026-09-12追加、狭い画面での
  /// ポップアップ位置統一に使う。`button_anchored_menu.dart`参照）。
  final GlobalKey? menuAnchorKey;

  @override
  ConsumerState<_PollButton> createState() => _PollButtonState();
}

class _PollButtonState extends ConsumerState<_PollButton> {
  final _buttonKey = GlobalKey();

  VoidCallback? _unregisterTrigger;

  @override
  void initState() {
    super.initState();
    // ドロップダウンを開いたまま、このボタンを押して直接切り替えられるように
    // 登録する（2026-10-10追加、`HeaderMenuSwitcher`参照）。
    _unregisterTrigger = registerHeaderMenuTrigger(
      context,
      _buttonKey,
      _openPollPopup,
    );
  }

  @override
  void dispose() {
    _unregisterTrigger?.call();
    super.dispose();
  }

  Future<void> _openPollPopup() async {
    final position = computeButtonAnchoredMenuPosition(
      context,
      buttonKey: _buttonKey,
      narrowAnchorKey: widget.menuAnchorKey,
    );
    if (position == null) return;

    final selected = await showPollPopup(
      context,
      position: position,
      anchorKey: _buttonKey,
      isDm: widget.isDm,
      conversationId: widget.conversationId,
      roomId: widget.roomId,
      currentUser: widget.currentUser,
    );
    if (selected == null || !mounted) return;
    showPollDetailDialog(
      context,
      isDm: widget.isDm,
      conversationId: widget.conversationId,
      roomId: widget.roomId,
      poll: selected,
      currentUser: widget.currentUser,
    );
  }

  @override
  Widget build(BuildContext context) {
    final uiStyle = ref.watch(appUiStyleProvider);
    return IconButton(
      key: _buttonKey,
      tooltip: '',
      icon: switch (uiStyle) {
        AppUiStyle.gekiga => const GekigaIconBadge(
          icon: Icons.how_to_vote_outlined,
          size: 32,
          seed: gekigaToolbarIconSeed,
        ),
        AppUiStyle.glass => const GlassIconBadge(
          icon: Icons.how_to_vote_outlined,
          size: 32,
          opaque: true,
        ),
        AppUiStyle.block || AppUiStyle.chalk => const BlockIconBadge(
          icon: Icons.how_to_vote_outlined,
        ),
        AppUiStyle.flat ||
        AppUiStyle.slant => FlatIconBadge(icon: Icons.how_to_vote_outlined),
        AppUiStyle.kinari => KinariIconBadge(icon: Icons.how_to_vote_outlined),
      },
      onPressed: _openPollPopup,
    );
  }
}

/// 共有ノート機能のアイコンボタン（2026-09-06追加）。`_PollButton`と同じ
/// 「アイコンタップ→真下にポップアップ（一覧＋「＋」で新規作成）」構成だが、
/// 選ばれた（又は新規作成された）ノートは小さなダイアログではなく、
/// カレンダーと同様に語らいの表示領域全体を覆う全画面エディタ
/// （[NotePaneView]）で開くため、[onNoteSelected]で対象のnoteIdを親
/// （`DmChatPane`/`GroupChatPane`の`_openNoteId`）へ伝える。
class NoteButton extends ConsumerStatefulWidget {
  const NoteButton({
    required this.isDm,
    required this.conversationId,
    required this.roomId,
    required this.currentUser,
    required this.onNoteSelected,
    this.menuAnchorKey,
    this.canEdit = true,
  });

  /// falseなら、一覧を見るだけで、ノートを作れない。
  final bool canEdit;
  final bool isDm;
  final String conversationId;
  final String roomId;
  final AppUser currentUser;
  final ValueChanged<String> onNoteSelected;

  /// ハンバーガーメニューボタンの位置（2026-09-12追加、狭い画面での
  /// ポップアップ位置統一に使う。`button_anchored_menu.dart`参照）。
  final GlobalKey? menuAnchorKey;

  @override
  ConsumerState<NoteButton> createState() => _NoteButtonState();
}

class _NoteButtonState extends ConsumerState<NoteButton> {
  final _buttonKey = GlobalKey();

  VoidCallback? _unregisterTrigger;

  @override
  void initState() {
    super.initState();
    // ドロップダウンを開いたまま、このボタンを押して直接切り替えられるように
    // 登録する（2026-10-10追加、`HeaderMenuSwitcher`参照）。
    _unregisterTrigger = registerHeaderMenuTrigger(
      context,
      _buttonKey,
      _openNotePopup,
    );
  }

  @override
  void dispose() {
    _unregisterTrigger?.call();
    super.dispose();
  }

  Future<void> _openNotePopup() async {
    final position = computeButtonAnchoredMenuPosition(
      context,
      buttonKey: _buttonKey,
      narrowAnchorKey: widget.menuAnchorKey,
    );
    if (position == null) return;

    final selected = await showNotePopup(
      context,
      position: position,
      anchorKey: _buttonKey,
      canCreate: widget.canEdit,
      isDm: widget.isDm,
      conversationId: widget.conversationId,
      roomId: widget.roomId,
      currentUser: widget.currentUser,
    );
    if (selected == null || !mounted) return;
    widget.onNoteSelected(selected.noteId);
  }

  @override
  Widget build(BuildContext context) {
    final uiStyle = ref.watch(appUiStyleProvider);
    return IconButton(
      key: _buttonKey,
      tooltip: '',
      icon: switch (uiStyle) {
        AppUiStyle.gekiga => const GekigaIconBadge(
          icon: Icons.note_alt_outlined,
          size: 32,
          seed: gekigaToolbarIconSeed,
        ),
        AppUiStyle.glass => const GlassIconBadge(
          icon: Icons.note_alt_outlined,
          size: 32,
          opaque: true,
        ),
        AppUiStyle.block ||
        AppUiStyle.chalk => const BlockIconBadge(icon: Icons.note_alt_outlined),
        AppUiStyle.flat ||
        AppUiStyle.slant => FlatIconBadge(icon: Icons.note_alt_outlined),
        AppUiStyle.kinari => KinariIconBadge(icon: Icons.note_alt_outlined),
      },
      onPressed: _openNotePopup,
    );
  }
}

/// [HeaderMenuTile]の区切り線版。
class _MenuDivider extends StatelessWidget {
  const _MenuDivider({required this.foreground});
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Divider(color: foreground.withValues(alpha: 0.15), height: 1);
  }
}

/// [HeaderMenuTile]のスイッチ付き版。タップでメニューを閉じず、その場で
/// [onChanged]を呼ぶ（広場ハンバーガーメニューの「この寄合独自の設定」と
/// 同じ、値が変わってもメニュー自体は開いたままにする既存の挙動を維持）。
class MenuSwitchTile extends StatelessWidget {
  const MenuSwitchTile({
    required this.title,
    required this.foreground,
    required this.value,
    required this.enabled,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Color foreground;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: TextStyle(color: foreground)),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: TextStyle(
                        color: foreground.withValues(alpha: 0.7),
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
            AppSwitch(value: value, onChanged: enabled ? onChanged : null),
          ],
        ),
      ),
    );
  }
}

/// 一対の「通知オフ・ブロック」をまとめたハンバーガーメニュー（2026-07-25追加）。
/// 見た目は広場のハンバーガーメニュー（[_GroupMenuButton]）から転用し、
/// ボタン真下に角丸で開く。一対にはメンバー一覧・プロフィールカードのような
/// サブ画面が無い為、[_GroupMenuButton]と違い単純な構成で足りる。
/// `PopupMenuButton`標準の見た目のままではUIスタイル（フラット/劇画/ガラス）に
/// 対応できなかった為、`showMenu`＋透明パネル＋[HeaderMenuPanel]/[HeaderMenuTile]方式に
/// 作り直した（2026-08-31、`album_popup_content.dart`と同じ構成に統一）。
class _DmMenuButton extends ConsumerStatefulWidget {
  const _DmMenuButton({
    required this.currentUser,
    required this.dm,
    required this.otherUserId,
    required this.roomId,
    required this.roomName,
    required this.showRoomTabBar,
    required this.menuAnchorKey,
  });

  final AppUser currentUser;
  final DirectMessage dm;
  final String otherUserId;

  /// この画面が寄合タブバーを表示しているか。寄合の削除後に先頭の寄合を
  /// 開き直す際、元の画面と同じ表示（アイコン＋寄合一覧モードから来た
  /// 場合はタブバー無し）にする為に引き継ぐ（2026-10-11追加）。
  final bool showRoomTabBar;

  /// 現在表示中の寄合（名前変更の対象）。
  final String roomId;
  final String roomName;

  /// このボタン自身の位置（2026-09-12追加）。狭い画面ではAppBarの他の
  /// ポップアップボタン（ピン留め・アルバム・ノート・投票）がこのキーを
  /// 基準にポップアップ位置を揃える（`button_anchored_menu.dart`参照）。
  final GlobalKey menuAnchorKey;

  @override
  ConsumerState<_DmMenuButton> createState() => _DmMenuButtonState();
}

class _DmMenuButtonState extends ConsumerState<_DmMenuButton> {
  VoidCallback? _unregisterTrigger;

  @override
  void initState() {
    super.initState();
    // ドロップダウンを開いたまま、このボタンを押して直接切り替えられるように
    // 登録する（2026-10-10追加、`HeaderMenuSwitcher`参照）。
    _unregisterTrigger = registerHeaderMenuTrigger(
      context,
      widget.menuAnchorKey,
      _openMenu,
    );
  }

  @override
  void dispose() {
    _unregisterTrigger?.call();
    super.dispose();
  }

  Future<void> _openMenu() async {
    // 寄合機能オフ（単一モード）の間は、寄合の名前変更・削除など寄合関連の
    // 項目を出す意味が無い為、ハンバーガーメニュー自体を飛ばして一対の
    // 設定ポップアップを直接開く（2026-09-25追加）。
    if (!widget.dm.roomsEnabled) {
      showDmSettingsDialog(
        context,
        currentUser: widget.currentUser,
        dm: widget.dm,
        otherUserId: widget.otherUserId,
        isGlass: ref.read(appUiStyleProvider) == AppUiStyle.glass,
      );
      return;
    }

    final position = computeButtonAnchoredMenuPosition(
      context,
      buttonKey: widget.menuAnchorKey,
    );
    if (position == null) return;

    final strings = ref.read(appStringsProvider);
    final vocabulary = ref.read(vocabularyProvider);
    final brightness = Theme.of(context).brightness;
    final foreground = popupCardForeground(
      context,
      brightness,
      ref.read(appUiStyleProvider),
    );

    final action = await showAnchoredMenu<_DmMenuAction>(
      context: context,
      position: position,
      anchorKey: widget.menuAnchorKey,
      color: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      items: [
        PopupMenuItem<_DmMenuAction>(
          enabled: false,
          padding: EdgeInsets.zero,
          child: HeaderMenuPanel(
            children: [
              HeaderMenuTile(
                label: strings.roomRenameLabel(vocabulary.textChannel),
                foreground: foreground,
                value: _DmMenuAction.renameRoom,
              ),
              HeaderMenuTile(
                label: strings.roomMenuDeleteLabel(vocabulary.textChannel),
                foreground: foreground,
                destructive: true,
                centered: true,
                value: _DmMenuAction.deleteRoom,
              ),
              HeaderMenuTile(
                label: strings.dmMenuOpenSettings,
                foreground: foreground,
                value: _DmMenuAction.openDmSettings,
              ),
            ],
          ),
        ),
      ],
    );
    if (action == null || !mounted) return;
    await _handleAction(action, strings: strings, vocabulary: vocabulary);
  }

  Future<void> _handleAction(
    _DmMenuAction action, {
    required Strings strings,
    required Vocabulary vocabulary,
  }) async {
    final currentUser = widget.currentUser;
    final dm = widget.dm;
    final roomId = widget.roomId;
    final roomName = widget.roomName;
    switch (action) {
      case _DmMenuAction.renameRoom:
        final name = await _showRenameRoomDialog(
          context,
          strings,
          vocabulary,
          roomName,
        );
        if (name == null) return;
        await ref
            .read(directMessageRepositoryProvider)
            .renameRoom(dmId: dm.dmId, roomId: roomId, name: name);
      case _DmMenuAction.openDmSettings:
        showDmSettingsDialog(
          context,
          currentUser: currentUser,
          dm: dm,
          otherUserId: widget.otherUserId,
          isGlass: ref.read(appUiStyleProvider) == AppUiStyle.glass,
        );
      case _DmMenuAction.deleteRoom:
        final confirmed = await _confirmDeleteRoom(
          context,
          strings,
          vocabulary,
        );
        if (!confirmed) return;
        try {
          await ref
              .read(directMessageRepositoryProvider)
              .deleteRoom(
                dmId: dm.dmId,
                roomId: roomId,
                requestedBy: currentUser.userId,
              );
        } on StateError {
          if (context.mounted) {
            showAutoDismissBanner(
              context,
              message: strings.roomDeleteLastRoomError,
            );
          }
          return;
        }
        if (!context.mounted) return;
        if (Navigator.of(context).canPop()) {
          // 狭い画面（フルスクリーンpush）: 語らい一覧へ戻すのではなく、
          // 一番上（最古）の寄合を開き直す。最後の1つの寄合は削除
          // 出来ない仕様の為、削除後リストが空になることは無い
          // （2026-08-13追加）。
          final remainingRooms = await ref
              .read(directMessageRepositoryProvider)
              .watchRooms(dmId: dm.dmId, userId: currentUser.userId)
              .first;
          if (!context.mounted) return;
          if (remainingRooms.isNotEmpty) {
            final topRoom = remainingRooms.first;
            ref
                .read(goRouterProvider)
                .pushReplacement(
                  '/chat/dm',
                  extra: DmChatArgs(
                    currentUser: currentUser,
                    dm: dm,
                    roomId: topRoom.roomId,
                    roomName: topRoom.name,
                    showRoomTabBar: widget.showRoomTabBar,
                  ),
                );
          } else {
            Navigator.of(context).pop();
          }
        }
      // 広い画面（埋め込みペイン）はcanPop()==falseで元々no-op。
      // TalksTab側の既存フォールバック（rooms.first）が自動的に
      // 一番上の寄合を選択する為、追加対応不要。
    }
  }

  @override
  Widget build(BuildContext context) {
    final uiStyle = ref.watch(appUiStyleProvider);
    return IconButton(
      key: widget.menuAnchorKey,
      tooltip: '',
      icon: switch (uiStyle) {
        AppUiStyle.gekiga => const GekigaIconBadge(
          icon: Icons.menu,
          size: 32,
          seed: gekigaToolbarIconSeed,
        ),
        AppUiStyle.glass => const GlassIconBadge(
          icon: Icons.menu,
          size: 32,
          opaque: true,
        ),
        AppUiStyle.block ||
        AppUiStyle.chalk => const BlockIconBadge(icon: Icons.menu),
        AppUiStyle.flat || AppUiStyle.slant => FlatIconBadge(icon: Icons.menu),
        AppUiStyle.kinari => KinariIconBadge(icon: Icons.menu),
      },
      onPressed: _openMenu,
    );
  }
}

/// 広場（グループ）のChatScreenを組み立てる。DmChatPaneと同じ理由で共通部品化。
/// メッセージの1日単位ページネーション（2026-08-20追加）の状態を自分自身の
/// Stateで保持するため`ConsumerStatefulWidget`にしている（`DmChatPane`と
/// 同じ理由、コメント参照）。
class GroupChatPane extends ConsumerStatefulWidget {
  const GroupChatPane({
    required this.currentUser,
    required this.group,
    required this.roomId,
    required this.roomName,
    this.showRoomTabBar = false,
    super.key,
  });

  final AppUser currentUser;
  final Group group;

  /// 現在表示中の寄合。呼び出し側（TalksTab分割表示、又はgo_routerの
  /// フルスクリーン遷移）が選択状態を管理し、渡す。
  final String roomId;
  final String roomName;

  /// AppBar直下に寄合の横スクロールタブバー（`RoomTabBar`）を表示するか
  /// （2026-08-03追加）。trueでも[Group.roomsEnabled]がfalseの単一モードでは
  /// 表示しない。TalksTabの分割表示（サイドバー使用中）からはfalseのまま渡す
  /// （サイドバーと二重にならないように）。
  final bool showRoomTabBar;

  @override
  ConsumerState<GroupChatPane> createState() => _GroupChatPaneState();
}

class _GroupChatPaneState extends ConsumerState<GroupChatPane> {
  /// 開いている寄合の未読数が0より大きくなったら、直ぐ0に戻す（2026-10-31）。
  /// 未読数はサーバー（Cloud Functions）が、メッセージが作られた後に加算する為、
  /// 画面がメッセージを受け取って既読にした（0へ戻した）直後に、遅れて+1されることが
  /// あり、開いたままでも数字が残っていた。未読数の変化を見て、開いている間は戻し直す。
  bool _unreadResetPending = false;

  /// 寄合へ切り替えたら、その寄合の未読数をすぐ0に戻す（2026-11-03）。構築のたびの
  /// [_resetUnreadWhileViewing]が間に合わず、切り替え先のバッジが残ることがあった為、
  /// 切り替えた時点でも直接書く。
  void _markRoomRead(String roomId) {
    ref
        .read(conversationPrefsRepositoryProvider)
        .setLastRead(
          userId: widget.currentUser.userId,
          conversationId: widget.group.groupId,
          roomId: roomId,
        )
        .catchError((_) {});
  }

  void _resetUnreadWhileViewing(
    String conversationId,
    String roomId,
    int count,
  ) {
    // 裏に隠れているだけの画面は、既読にしない（2026-12-07）。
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
              conversationId: conversationId,
              roomId: roomId,
            );
      } catch (_) {
        // 失敗しても次の未読数の変化・再構築で、もう一度試す。
      } finally {
        _unreadResetPending = false;
      }
    });
  }

  /// ハンバーガーメニューボタンの位置を、AppBarの他のポップアップボタン
  /// （ピン留め・アルバム・ノート・投票）が狭い画面でのポップアップ位置の
  /// 基準にする為の共有キー（2026-09-12追加、`button_anchored_menu.dart`
  /// の`computeButtonAnchoredMenuPosition`参照）。
  final _menuAnchorKey = GlobalKey();

  /// `ChatScreen.messagesStream`へ渡すstream本体（2026-08-20追加）。
  /// `DmChatPane`の同名フィールドと同じ理由（`_DmChatPaneState
  /// ._messagesController`のdocコメント参照）で、stream自体のidentityを
  /// `initState`から`dispose`まで固定する為に使う。
  final _messagesController = StreamController<List<Message>>.broadcast();

  /// 現在表示中の寄合（2026-09-11変更、以前は`widget.roomId`固定だった）。
  /// 狭い画面の`RoomTabBar`から`_switchRoom`で切り替えられる。
  late String _currentRoomId = widget.roomId;
  late String _currentRoomName = widget.roomName;

  /// 寄合タブバーに並べた談論のうち、開いているもの（2026-12-02）。非nullの間は、メッセージ画面の
  /// 代わりに談論を出す（タブバーは出したまま）。寄合のタブを選ぶと外す。
  String? _boardId;

  /// 寄合タブバーに並べたお触れのうち、開いているもの（2026-12-02）。非nullの間は、メッセージ
  /// 画面の代わりにお触れを出す（タブバーは出したまま）。寄合・談論のタブを選ぶと外す。
  String? _noticeId;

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

  /// この寄合のメッセージ購読・読み込み済みリスト（`ChatRoomMessageCacheEntry`
  /// のdocコメント参照）。[initState]/[_switchRoom]でアタッチし、
  /// [dispose]/[_switchRoom]でデタッチする。
  /// この寄合で自分が閲覧出来るメッセージの最古時刻（新規加入者に加入前の
  /// メッセージを見せない設定、`messageVisibleFrom`参照、2026-10-08追加）。
  /// nullなら制限なし。寄合毎の上書きは寄合一覧の購読（[_buildChatScreen]）が
  /// 届いてから分かる為、最初は広場全体の設定だけで決め、届いた後に差があれば
  /// [_syncVisibleFrom]で購読し直す。
  late Timestamp? _visibleFrom = messageVisibleFrom(
    group: widget.group,
    room: null,
    userId: widget.currentUser.userId,
  );

  late ChatRoomCacheKey _cacheKey = ChatRoomCacheKey(
    isDm: false,
    conversationId: widget.group.groupId,
    roomId: _currentRoomId,
    visibleFromMicros: _visibleFrom?.microsecondsSinceEpoch,
  );
  late ChatRoomMessageCacheEntry _cacheEntry;

  /// `dispose`で`ref`を使うのは安全でない為、先に取っておく（2026-10-17）。
  late final _cacheManager = ref.read(chatRoomMessageCacheManagerProvider);

  /// 開いている会話の記録（[openChatProvider]）。`dispose`では`ref`を使えない為、先に取る。
  late final _openChat = ref.read(openChatProvider.notifier);

  @override
  void initState() {
    super.initState();
    // 構築中のプロバイダ変更を避ける為、次のマイクロタスクで記録する。
    Future.microtask(() => _openChat.open(_openChatSnapshot(), owner: this));
    _cacheEntry = _cacheManager.attach(_cacheKey);
    _cacheEntry.addListener(_onCacheEntryChanged);
    _cacheEntry.ensureSubscribed(
      () => ref
          .read(groupRepositoryProvider)
          .watchRoomMessages(
            widget.group.groupId,
            _currentRoomId,
            visibleFrom: _visibleFrom,
          ),
    );
    _scheduleGuaranteedMessagesEmit();
    // `_DmChatPaneState.initState`と同じ理由（2026-09-26追加）。
    ref
        .read(lastOpenedRoomProvider.notifier)
        .setLastRoom(ViewedGroup(widget.group.groupId), _currentRoomId);
  }

  /// 寄合一覧の購読から分かった寄合毎の上書きを反映した閲覧開始時刻
  /// （[messageVisibleFrom]）が[_visibleFrom]と異なっていたら、別のキャッシュ
  /// エントリで購読し直す（2026-10-08追加）。`build`中に呼ばれる為、実際の
  /// 切り替えは次フレームへ遅らせる。
  void _syncVisibleFrom(Room? currentRoom) {
    final next = messageVisibleFrom(
      group: widget.group,
      room: currentRoom,
      userId: widget.currentUser.userId,
    );
    if (next?.microsecondsSinceEpoch == _visibleFrom?.microsecondsSinceEpoch) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final oldKey = _cacheKey;
      final oldEntry = _cacheEntry;
      final newKey = ChatRoomCacheKey(
        isDm: false,
        conversationId: widget.group.groupId,
        roomId: _currentRoomId,
        visibleFromMicros: next?.microsecondsSinceEpoch,
      );
      final newEntry = ref
          .read(chatRoomMessageCacheManagerProvider)
          .attach(newKey);
      newEntry.addListener(_onCacheEntryChanged);
      newEntry.ensureSubscribed(
        () => ref
            .read(groupRepositoryProvider)
            .watchRoomMessages(
              widget.group.groupId,
              _currentRoomId,
              visibleFrom: next,
            ),
      );
      setState(() {
        _visibleFrom = next;
        _cacheKey = newKey;
        _cacheEntry = newEntry;
      });
      oldEntry.removeListener(_onCacheEntryChanged);
      ref.read(chatRoomMessageCacheManagerProvider).detach(oldKey, oldEntry);
      _scheduleGuaranteedMessagesEmit();
    });
  }

  /// 開き直し用の記録（[openChatProvider]）の中身。今の寄合を含める。
  OpenChat _openChatSnapshot() => OpenChat.group(
    widget.group,
    roomId: _currentRoomId,
    roomName: _currentRoomName,
    showRoomTabBar: widget.showRoomTabBar,
  );

  void _onCacheEntryChanged() {
    if (mounted) setState(() {});
  }

  /// [_cacheEntry]をアタッチした直後（[initState]/[_switchRoom]）に呼ぶ。
  /// `_DmChatPaneState._scheduleGuaranteedMessagesEmit`と同じ理由・同じ実装
  /// （キャッシュ済み寄合への再訪問時、新しくマウントされる`ChatScreen`の
  /// `StreamBuilder`が1回目の`_messagesController.add()`を取りこぼし、
  /// ローディング表示のまま止まってしまう問題への対策）。
  void _scheduleGuaranteedMessagesEmit() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  /// 狭い画面の`RoomTabBar`から呼ばれる、寄合の切り替え（2026-09-11追加、
  /// `_DmChatPaneState._switchRoom`と同じ設計）。
  void _switchRoom(String roomId, String roomName) {
    if (roomId == _currentRoomId) return;
    _markRoomRead(roomId);
    final oldKey = _cacheKey;
    final oldEntry = _cacheEntry;
    // 切り替え先の寄合毎の上書きは、その寄合の一覧が届くまで分からない
    // ため、いったん広場全体の設定だけで決める（[_syncVisibleFrom]が補正）。
    final nextVisibleFrom = messageVisibleFrom(
      group: widget.group,
      room: null,
      userId: widget.currentUser.userId,
    );
    final newKey = ChatRoomCacheKey(
      isDm: false,
      conversationId: widget.group.groupId,
      roomId: roomId,
      visibleFromMicros: nextVisibleFrom?.microsecondsSinceEpoch,
    );
    final newEntry = ref
        .read(chatRoomMessageCacheManagerProvider)
        .attach(newKey);
    newEntry.addListener(_onCacheEntryChanged);
    newEntry.ensureSubscribed(
      () => ref
          .read(groupRepositoryProvider)
          .watchRoomMessages(
            widget.group.groupId,
            roomId,
            visibleFrom: nextVisibleFrom,
          ),
    );
    setState(() {
      _visibleFrom = nextVisibleFrom;
      _currentRoomId = roomId;
      _currentRoomName = roomName;
      _cacheKey = newKey;
      _cacheEntry = newEntry;
    });
    Future.microtask(() {
      if (mounted) _openChat.open(_openChatSnapshot(), owner: this);
    });
    oldEntry.removeListener(_onCacheEntryChanged);
    ref.read(chatRoomMessageCacheManagerProvider).detach(oldKey, oldEntry);
    _scheduleGuaranteedMessagesEmit();
    ref
        .read(lastOpenedRoomProvider.notifier)
        .setLastRoom(ViewedGroup(widget.group.groupId), roomId);
  }

  Future<void> _loadOlderMessages() {
    return _cacheEntry.loadOlder(
      (before) => ref
          .read(groupRepositoryProvider)
          .loadOlderRoomMessages(
            groupId: widget.group.groupId,
            roomId: _currentRoomId,
            before: before,
            visibleFrom: _visibleFrom,
          ),
    );
  }

  /// 編集・リアクション・既読・削除等のメッセージ変更操作を実行した後、
  /// 対象が過去日（`ChatRoomMessageCacheEntry.olderMessages`、静的
  /// スナップショット）に含まれていれば最新状態を取り直してローカルに
  /// 反映する（2026-08-21追加、`_DmChatPaneState._afterMutation`と同じ設計。
  /// ロジック本体は`_cacheEntry.afterMutation`参照）。当日分はFirestoreの
  /// ライブ購読で自動反映されるため何もしない。
  Future<void> _afterMutation(
    Future<void> Function() action, {
    required List<String> messageIds,
    required Future<Message?> Function(String messageId) fetchMessage,
  }) {
    return _cacheEntry.afterMutation(
      action,
      messageIds: messageIds,
      fetchMessage: fetchMessage,
    );
  }

  @override
  void dispose() {
    Future.microtask(() => _openChat.close(this));
    _timeoutTimer?.cancel();
    _cacheEntry.removeListener(_onCacheEntryChanged);
    _cacheManager.detach(_cacheKey, _cacheEntry);
    _messagesController.close();
    super.dispose();
  }

  /// タイムアウトの期限が来た時に、送信欄を戻す為に作り直すタイマー（2026-12-22）。
  Timer? _timeoutTimer;
  DateTime? _timeoutTimerUntil;

  /// [until]に合わせて、期限の少し後に再描画するタイマーを張る。同じ期限では張り直さない。
  void _scheduleTimeoutExpiry(DateTime? until) {
    if (until == _timeoutTimerUntil) return;
    _timeoutTimer?.cancel();
    _timeoutTimerUntil = until;
    if (until == null) return;
    final wait = until.difference(DateTime.now());
    if (wait <= Duration.zero) return;
    _timeoutTimer = Timer(wait + const Duration(seconds: 1), () {
      if (mounted) setState(() {});
    });
  }

  /// メッセージの送信者アイコン・呼び名をタップした時に、相手のプロフィール
  /// カードを開く。一対と違い広場のメンバーは非友達の場合がある為、
  /// ここから友達申請出来るようにする（メンバー一覧からも同じダイアログを開く、
  /// group_member_list_screen.dart参照）。
  Future<void> _openProfileCard(BuildContext context, String userId) async {
    final user = await ref.read(userRepositoryProvider).getUser(userId);
    if (user == null || !context.mounted) return;
    UserProfileCardDialog.show(
      context,
      currentUser: widget.currentUser,
      user: user,
      conversationId: widget.group.groupId,
    );
  }

  Future<void> _handleCallPressed(
    BuildContext context, {
    required bool isVideo,
    bool urgent = false,
  }) async {
    // 通話は寄合ごとに別々で、同時に入れるのは1つだけ（2026-12-06）。この寄合の通話に既に
    // 入っているなら、新しい通話は始めず、ミニ表示をタップした時と同じく通話画面を開き直す。
    // 別の通話に入っているなら、切り替える確認を出す（黙って切らない）。
    final ongoing = ref.read(activeCallSessionProvider);
    final thisRoomCall = ref
        .read(
          activeGroupCallProvider(
            groupCallScopeId(widget.group.groupId, _currentRoomId),
          ),
        )
        .value;
    final hasOngoing = ongoing != null && !ongoing.hasEnded;
    if (hasOngoing &&
        ongoing is GroupCallSession &&
        thisRoomCall != null &&
        ongoing.groupCallId == thisRoomCall.groupCallId) {
      reopenActiveCall(ref.read, ongoing);
      return;
    }
    if (hasOngoing) {
      if (!await confirmSwitchCall(context, ref.read(appStringsProvider))) {
        return;
      }
      await ref.read(activeCallSessionProvider.notifier).endForSwitch(ongoing);
      if (!context.mounted) return;
    }
    // 緊急の発信（長押し）は、初めて使う時に確認する（2026-11-25）。
    if (urgent &&
        !await confirmUrgentCall(context, ref.read(appStringsProvider)))
      return;
    if (!context.mounted) return;
    final group = widget.group;
    final currentUser = widget.currentUser;
    final groupCallRepository = ref.read(groupCallRepositoryProvider);

    // 「進行中の通話を確認してから、無ければ新規作成する」という
    // 手順を2回のリクエストに分けてクライアント側で行うと、複数の
    // メンバーがほぼ同時に通話開始ボタンを押した場合にそれぞれが
    // 「進行中の通話は無い」と判定してしまい、別々の通話を作成して
    // 参加者がバラバラの通話に分かれてしまう不具合があった。
    // getOrCreateActiveGroupCallはFirestoreのトランザクションで
    // 「無ければ作る」を原子的に行うため、この競合が起きない。
    // 通話に入れるのは、その寄合のメンバーだけ（2026-12-06）。
    final rooms = await ref
        .read(groupRepositoryProvider)
        .watchRooms(groupId: group.groupId, userId: currentUser.userId)
        .first;
    final room = rooms.firstWhereOrNull((r) => r.roomId == _currentRoomId);
    final call = await groupCallRepository.getOrCreateActiveGroupCall(
      group: group,
      initiator: currentUser,
      isVideo: isVideo,
      roomId: _currentRoomId,
      urgent: urgent,
      memberIds: room?.memberIds,
    );

    final participants = await groupCallRepository
        .watchParticipants(call.groupCallId)
        .first;
    if (participants.length >= call.maxParticipants) {
      if (context.mounted) {
        showAutoDismissBanner(
          context,
          message: ref
              .read(appStringsProvider)
              .callFullMessageTemplate(call.maxParticipants),
        );
      }
      return;
    }

    if (!context.mounted) return;
    // セッションは先に作っておく（2026-11-23、画面遷移の前。モバイルで
    // `/group-call`をpushした直後の`GroupCallScreen.initState`内で作ると、
    // ウィジェット構築中の書き込みになりRiverpodの「ビルド中にプロバイダーを
    // 変更しようとした」というエラーで落ちる。`startGroup`は同じ通話になら
    // 冪等なので、ここで作っておけば`initState`側は既存のセッションを
    // 読むだけになり安全）。
    ref
        .read(activeCallSessionProvider.notifier)
        .startGroup(
          groupCallId: call.groupCallId,
          groupId: group.groupId,
          currentUser: currentUser,
          isVideo: call.isVideo,
          groupCallRepository: groupCallRepository,
        );
    // モバイルのみ全画面の/group-callへpushする。PCでは全画面ルートを
    // 使わず、通話セッションを直接開始するだけにする（2026-08-19変更）。
    // 発信者は既にこの広場のメッセージ画面を見ている為、以後は
    // 以後は`CallOverlay`が今の画面の上に通話画面を重ねて表示する。
    if (isMobileCallPlatform) {
      ref
          .read(goRouterProvider)
          .push(
            '/group-call',
            extra: GroupCallArgs(
              groupCallId: call.groupCallId,
              groupId: group.groupId,
              currentUser: currentUser,
              isVideo: call.isVideo,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) => _buildBody(context);

  Widget _buildBody(BuildContext context) {
    final group = widget.group;
    final currentUser = widget.currentUser;
    final roomId = _currentRoomId;
    final groupRepository = ref.watch(groupRepositoryProvider);
    // 通話画面はメッセージ表示を差し替えず、画面の上に重ねる（2026-10-23、
    // `CallOverlay`参照）。
    final chatBody = Builder(
      builder: (context) {
        // カスタムロール（見た目専用の呼び名フォントカラー）は広場全体の
        // 優先順位・寄合毎の上書きを両方見る必要がある為、ロール
        // 一覧・寄合一覧をここでwatchして呼び名の色を解決する
        // （`resolveSenderColor`/`_SenderName`参照）。更新頻度が低いため
        // ネストしたStreamBuilderのコストは無視出来る。
        return StreamBuilder<List<GroupRole>>(
          stream: groupRepository.watchRoles(group.groupId),
          builder: (context, rolesSnapshot) {
            final roles = rolesSnapshot.data ?? const <GroupRole>[];
            return StreamBuilder<List<Room>>(
              stream: groupRepository.watchRooms(
                groupId: group.groupId,
                userId: currentUser.userId,
              ),
              builder: (context, roomsSnapshot) {
                final rooms = roomsSnapshot.data ?? const <Room>[];
                final currentRoom = rooms.firstWhereOrNull(
                  (r) => r.roomId == roomId,
                );
                // 次に切り替えた時の名前の行の為に、全ての寄合のメンバーを覚える。
                final memory = ref.read(roomMemberMemoryProvider);
                for (final r in rooms) {
                  memory.remember(group.groupId, r.roomId, r.memberIds);
                }
                Color? senderNameColorFor(String userId) => resolveSenderColor(
                  group: group,
                  currentRoom: currentRoom,
                  roles: roles,
                  userId: userId,
                );

                return _buildChatScreen(
                  context,
                  groupRepository,
                  rooms,
                  currentRoom,
                  roles,
                  senderNameColorFor,
                );
              },
            );
          },
        );
      },
    );
    // ノートはメッセージ画面を置き換えず、その上に右からスライドインで重ねる
    // （2026-10-07、ユーザー指示）。右スワイプで戻る時に指追従で流れた後ろへ
    // メッセージ画面が見えるようにする為。メッセージ画面は`SlideDrilldown`の
    // masterとして常に同じ位置にマウントし続ける（ノートの開閉で作り直さない）。
    // カレンダー・アルバムもノートと同じく重ねて表示する（2026-10-13、置き換えると
    // 戻るたびにメッセージ画面が作り直され、スクロール位置の復元で一覧が一度上に
    // 上がって落ちる動きが出ていた）。
    // ノート・アルバムは画面全体に重なるダイアログで出す（2026-11-05、
    // `_showNoteDialog`・`_showAlbumDialog`）ので、ここはメッセージ画面だけ。
    return chatBody;
  }

  /// ノート（マークダウン・ドロー）を、画面全体に重なるダイアログで出す（2026-11-05、
  /// アルバムと同じ`showAppDialog`。以前は右からスライドインでペインに重ねていた）。
  Future<void> _showNoteDialog(String noteId) {
    // ポップアップの幅は、本文の幅（半角77字）に合わせて、ノートが開いた後に決める。
    final popupWidth = ValueNotifier<double?>(null);
    return showAlbumDetailPopup(
      context,
      wide: true,
      widthOverride: popupWidth,
      builder: (dialogContext) => NotePaneView(
        isDm: false,
        conversationId: widget.group.groupId,
        roomId: _currentRoomId,
        noteId: noteId,
        currentUser: widget.currentUser,
        popupWidth: popupWidth,
        onClose: () => Navigator.of(dialogContext).pop(),
      ),
    );
  }

  /// アルバムの詳細を、画面全体に重なるダイアログで出す（2026-11-05、カレンダーの月表示と
  /// 同じ`showAppDialog`。以前はペイン内に重ねていたが、開閉の動きがうまく揃わなかった）。
  Future<void> _showAlbumDialog(Album album) => showAlbumDetailPopup(
    context,
    builder: (dialogContext) => AlbumPaneView(
      isDm: false,
      conversationId: widget.group.groupId,
      roomId: _currentRoomId,
      album: album,
      currentUserId: widget.currentUser.userId,
      onClose: () => Navigator.of(dialogContext).pop(),
    ),
  );

  Widget _buildChatScreen(
    BuildContext context,
    GroupRepository groupRepository,
    List<Room> rooms,
    Room? currentRoom,
    List<GroupRole> roles,
    Color? Function(String userId) senderNameColorFor,
  ) {
    final group = widget.group;
    final currentUser = widget.currentUser;
    final roomId = _currentRoomId;
    // 名前の変更を再読込なしで反映する（2026-11-11）。購読中の寄合の値を優先。
    final roomName = currentRoom?.name ?? _currentRoomName;
    // 寄合毎の上書きが分かった時点で、閲覧開始時刻が変わっていれば購読し直す
    // （2026-10-08追加）。
    _syncVisibleFrom(currentRoom);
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
    // hiddenForに自分のuserIdが含まれるメッセージ（範囲選択削除で自分が
    // 削除したもの）は、他のメンバーには見えたままここでは表示しない。
    // liveTailMessages（最新の件数窓）・olderMessages（それより古い蓄積分）は
    // いずれもFirestoreクエリ側で既にsentAt降順（watchMessages/
    // loadOlderMessages参照）。olderMessagesは常にlive窓より古く重複しない
    // よう`ChatRoomMessageCacheEntry`が保つ設計の為、単純結合するだけで全体が
    // 降順ソート済みになる。以前はここで毎回O(n log n)の再ソートを
    // 行っていたが、遡るたびにolderMessagesが際限なく増えるため
    // 遡るほどコストが増大し、スクロールバックのたびにカクつく原因の
    // 一つになっていた（2026-09-07修正）。
    final combined = <Message>[
      ..._cacheEntry.liveTailMessages,
      ..._cacheEntry.olderMessages,
    ];
    final filteredMessages = combined
        .where((m) => !m.hiddenFor.contains(currentUser.userId))
        .toList();
    // messagesStreamに渡すstream自体のidentityを固定する為、値は
    // `_messagesController`へ流し込む（`_messagesController`のdocコメント
    // 参照）。
    // 受信前の空の一覧は流さない。流すと「まだメッセージはありません」が出る（2026-12-08）。
    if (_cacheEntry.hasReceivedLive || combined.isNotEmpty) {
      _messagesController.add(filteredMessages);
    }
    // 寄合タブバーは`ChatScreen`の外へ配置する（DM側の`_buildChatScreen`と
    // 同じ理由、2026-09-14変更。詳細は下の`return`直前のコメント参照）。
    final convPrefs = ref
        .watch(conversationPrefsProvider(currentUser.userId))
        .value?[group.groupId];
    final unreadByRoom = convPrefs?.unreadByRoom ?? const <String, int>{};
    // 開いている寄合の未読に加え、一覧に出る会話全体の未読数（`unreadCount`）も、
    // 他の寄合に未読が残っていなければ戻す。寄合毎の数と会話全体の数がずれて
    // 全体の数だけ残ると、別の語らいへ移るまで消えなかった（2026-11-02）。
    final otherRoomsUnread = unreadByRoom.entries
        .where((e) => e.key != roomId)
        .fold<int>(0, (sum, e) => sum + e.value);
    final totalUnread = convPrefs?.unreadCount ?? 0;
    _resetUnreadWhileViewing(
      group.groupId,
      roomId,
      (unreadByRoom[roomId] ?? 0) + (otherRoomsUnread == 0 ? totalUnread : 0),
    );
    final RoomTabBar Function(
      List<Board> boards,
      String? activeBoardId,
      List<Notice> notices,
      String? activeNoticeId,
    )?
    roomTabBarBuilder = !widget.showRoomTabBar || !group.roomsEnabled
        ? null
        : (boards, activeBoardId, notices, activeNoticeId) => RoomTabBar(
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
                  unreadCount: boardUnreadTotal(unreadByRoom, b.boardId),
                ),
            ],
            selectedBoardId: activeBoardId,
            itemOrder: group.itemOrder,
            onSelectBoard: (b) {
              if (b.boardId == _boardId) return;
              leaveBoardWithCollapse(
                ref,
                _boardId,
                () {
                  if (!mounted) return;
                  setState(() {
                    _noticeId = null;
                    _boardId = b.boardId;
                  });
                },
                nextMemberIds: boards
                    .firstWhereOrNull((x) => x.boardId == b.boardId)
                    ?.memberIds,
              );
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
                  unreadCount: n.noticeId == activeNoticeId
                      ? 0
                      : (unreadByRoom['notice:${n.noticeId}'] ?? 0),
                ),
            ],
            selectedNoticeId: activeNoticeId,
            onSelectNotice: (n) {
              leaveBoardWithCollapse(
                ref,
                _boardId,
                () {
                  if (!mounted) return;
                  setState(() {
                    _boardId = null;
                    _noticeId = n.noticeId;
                  });
                },
                nextMemberIds: notices
                    .firstWhereOrNull((x) => x.noticeId == n.noticeId)
                    ?.memberIds,
              );
            },
            privateRoomIds: {
              for (final r in rooms)
                if (r.isPrivate) r.roomId,
            },
            rooms: [
              for (final r in rooms)
                (
                  roomId: r.roomId,
                  name: r.name,
                  unreadCount: r.roomId == roomId
                      ? 0
                      : (unreadByRoom[r.roomId] ?? 0),
                ),
            ],
            selectedRoomId: roomId,
            maxWidth:
                MediaQuery.sizeOf(context).width -
                MediaQuery.paddingOf(context).horizontal,
            textScaler: MediaQuery.textScalerOf(context),
            isGekiga: ref.watch(gekigaBoxedListProvider),
            onSelectRoom: (room) {
              leaveBoardWithCollapse(
                ref,
                _boardId,
                () {
                  if (!mounted) return;
                  if (_boardId != null || _noticeId != null) {
                    setState(() {
                      _boardId = null;
                      _noticeId = null;
                    });
                  }
                  _switchRoom(room.roomId, room.name);
                },
                nextMemberIds: rooms
                    .firstWhereOrNull((x) => x.roomId == room.roomId)
                    ?.memberIds,
              );
            },
            conversationId: group.groupId,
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
                    setState(() {
                      _boardId = null;
                      _noticeId = id;
                    });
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
                    onCreated: (id) => setState(() {
                      _noticeId = null;
                      _boardId = id;
                    }),
                  )
                : null,
          );
    final activeGroupCall = ref
        .watch(activeGroupCallProvider(groupCallScopeId(group.groupId, roomId)))
        .value;
    final sortedMemberIds = ([...group.memberIds]..sort()).join(',');
    final lineMembers = nameLineMembers(
      roomsEnabled: group.roomsEnabled,
      groupMemberIds: group.memberIds,
      loaded: currentRoom?.memberIds,
      remembered: ref
          .read(roomMemberMemoryProvider)
          .recall(group.groupId, roomId),
    );
    // 寄合ごとの投稿の上書き（2026-12-22）。禁止されている人は、送信欄の代わりに案内を出す。
    // メンバーのタイムアウト（2026-12-22）。期限まで、広場の全寄合で送信できない。
    final timeoutUntil = ref
        .watch(
          memberTimeoutProvider((
            groupId: group.groupId,
            userId: currentUser.userId,
          )),
        )
        .value;
    _scheduleTimeoutExpiry(timeoutUntil);
    final timedOut = isTimedOut(timeoutUntil, DateTime.now());
    final canPost =
        !timedOut &&
        canPostInRoom(
          group: group,
          room: currentRoom,
          userId: currentUser.userId,
        );
    final chatScreenCore = ChatScreen(
      key: ValueKey('group-${group.groupId}-$roomId'),
      title: roomName,
      nameLine: ChatNameLineData(
        name: group.roomsEnabled ? roomName : group.name,
        memberIds: lineMembers.memberIds,
        conversationId: group.groupId,
        // 寄合のメンバーが分からない間は、数字を出さず、アイコンは直前の並びを保つ。
        pending: lineMembers.pending,
      ),
      currentUserId: currentUser.userId,
      isDm: false,
      conversationId: group.groupId,
      roomId: roomId,
      senderNameColorResolver: senderNameColorFor,
      customEmojis: ref.watch(groupEmojiPathsProvider(group.groupId)),
      mentionCandidates: buildGroupMentionCandidates(
        group: group,
        currentUserId: currentUser.userId,
        members:
            ref.watch(usersByIdsProvider(sortedMemberIds)).value ?? const [],
        roles: roles,
      ),
      mentionRoleColors: {
        for (final role in roles)
          if (!role.isEveryone)
            '@${role.name}': role.color == null
                ? null
                : Color(0xFF000000 | role.color!),
      },
      onOpenNote: _showNoteDialog,
      initialScrollAnchor: _cacheEntry.lastScrollAnchor,
      // 旧寄合のChatScreenのdispose時に新寄合のentryへ書き込まないよう、
      // 作成時点のentryを束縛しておく。
      onDisposeScrollAnchor: _scrollAnchorSaver(_cacheEntry),
      banner: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GroupCallJoinBanner(
            groupId: group.groupId,
            roomId: roomId,
            onJoin: (isVideo) => _handleCallPressed(context, isVideo: isVideo),
          ),
          JoinRequestBanner(group: group, currentUser: currentUser),
          if (!canPost)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                timedOut
                    ? ref
                          .watch(publicPlazaStringsProvider)
                          .timedOutUntil(timeoutUntil!)
                    : ref.watch(appStringsProvider).groupRoomPostDenied,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ChatTaskBanner(
            isDm: false,
            conversationId: group.groupId,
            roomId: roomId,
            currentUserId: currentUser.userId,
          ),
          // 音声を再生している間だけ出る（予定などのバナーのさらに下）。
          const AudioPlaybackBanner(),
        ],
      ),
      messagesStream: _messagesController.stream,
      scheduledSendEnabled: true,
      onLoadOlderMessages: _loadOlderMessages,
      isLoadingOlderMessages: _cacheEntry.isLoadingOlder,
      hasMoreHistory: _cacheEntry.hasMoreHistory,
      onSend: !canPost
          ? null
          : (
              content, {
              silent = false,
              replyTo,
              mentions = MessageMentions.none,
              sendAt,
            }) => groupRepository.sendRoomMessage(
              groupId: group.groupId,
              roomId: roomId,
              senderId: currentUser.userId,
              senderRhingSeed: currentUser.rhingSeed,
              content: content,
              silent: silent,
              replyTo: replyTo,
              mentions: mentions,
              sendAt: sendAt,
            ),
      onSendAttachment: !canPost
          ? null
          : (attachment, {onProgress, caption, replyTo, sendAt}) =>
                groupRepository.sendAttachmentMessage(
                  groupId: group.groupId,
                  roomId: roomId,
                  senderId: currentUser.userId,
                  senderRhingSeed: currentUser.rhingSeed,
                  bytes: attachment.bytes,
                  fileName: attachment.fileName,
                  contentType: attachment.contentType,
                  quality: attachment.quality,
                  onProgress: onProgress,
                  caption: caption,
                  replyTo: replyTo,
                  sendAt: sendAt,
                ),
      onSendMultiAttachment: !canPost
          ? null
          : (attachments, {onProgress, caption, replyTo, sendAt}) =>
                groupRepository.sendMultiAttachmentMessage(
                  groupId: group.groupId,
                  roomId: roomId,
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
                  sendAt: sendAt,
                ),
      onSendSticker: !canPost
          ? null
          : (sticker, {sendAt, replyTo}) => groupRepository.sendStickerMessage(
              groupId: group.groupId,
              roomId: roomId,
              senderId: currentUser.userId,
              senderRhingSeed: currentUser.rhingSeed,
              stickerId: sticker.stickerId,
              stickerName: sticker.name,
              stickerUrl: sticker.imageUrl,
              sendAt: sendAt,
              replyTo: replyTo,
            ),
      // 進行中の通話がある間は、音声・ビデオの2つのボタンを「参加」の1つにまとめ、
      // 参加人数を出す（2026-10-21）。映像のオン・オフは参加者毎に独立で、通話の
      // 種別を選ぶ意味が無く、人数をどちらに出すか迷うため。通話が無い時は、
      // 従来どおり2つ（映像で始める人の手間を増やさない）。
      onCallPressed: () => _handleCallPressed(
        context,
        isVideo: activeGroupCall?.isVideo ?? false,
      ),
      onVideoCallPressed: activeGroupCall != null
          ? null
          : () => _handleCallPressed(context, isVideo: true),
      // 長押しの緊急の発信は、新しく通話を始める時だけ（進行中の通話への参加には使わない）。
      onUrgentCallPressed: activeGroupCall != null
          ? null
          : () => _handleCallPressed(context, isVideo: false, urgent: true),
      onUrgentVideoCallPressed: activeGroupCall != null
          ? null
          : () => _handleCallPressed(context, isVideo: true, urgent: true),
      callParticipantCount: activeGroupCall == null
          ? null
          : ref
                .watch(
                  groupCallParticipantCountProvider(
                    activeGroupCall.groupCallId,
                  ),
                )
                .value,
      // 既読の無効化は、広場に極みの人がいる間だけ効く（2026-10-17）。
      readReceiptsEnabled:
          effectiveReadReceiptsEnabled(group: group, room: currentRoom) ||
          !ref.watch(
            conversationHasKiwamiProvider(
              ([...group.memberIds]..sort()).join(','),
            ),
          ),
      readReceiptsCountOnly: effectiveReadReceiptsCountOnly(
        group: group,
        room: currentRoom,
      ),
      onViewed: () => ref
          .read(conversationPrefsRepositoryProvider)
          .setLastRead(
            userId: currentUser.userId,
            conversationId: group.groupId,
            roomId: roomId,
          ),
      onMarkRead: (messageIds) => _afterMutation(
        () async {
          await Future.wait([
            groupRepository.markRoomMessagesRead(
              groupId: group.groupId,
              roomId: roomId,
              userId: currentUser.userId,
              messageIds: messageIds,
            ),
            // 語らい一覧の「未読優先」並べ替え用に、この語らいを既読にした
            // 時刻を記録する（2026-09-02追加）。
            ref
                .read(conversationPrefsRepositoryProvider)
                .setLastRead(
                  userId: currentUser.userId,
                  conversationId: group.groupId,
                  roomId: roomId,
                ),
          ]);
        },
        messageIds: messageIds,
        fetchMessage: (id) => groupRepository.getRoomMessage(
          groupId: group.groupId,
          roomId: roomId,
          messageId: id,
        ),
      ),
      onHideMessages: (messageIds) => _afterMutation(
        () => groupRepository.hideRoomMessagesForMe(
          groupId: group.groupId,
          roomId: roomId,
          userId: currentUser.userId,
          messageIds: messageIds,
        ),
        messageIds: messageIds,
        fetchMessage: (id) => groupRepository.getRoomMessage(
          groupId: group.groupId,
          roomId: roomId,
          messageId: id,
        ),
      ),
      onEditMessage: (messageId, newContent) => _afterMutation(
        () => groupRepository.editRoomMessage(
          groupId: group.groupId,
          roomId: roomId,
          messageId: messageId,
          newContent: newContent,
        ),
        messageIds: [messageId],
        fetchMessage: (id) => groupRepository.getRoomMessage(
          groupId: group.groupId,
          roomId: roomId,
          messageId: id,
        ),
      ),
      onUnsendMessage: (messageId) => _afterMutation(
        () => groupRepository.unsendRoomMessage(
          groupId: group.groupId,
          roomId: roomId,
          messageId: messageId,
          userId: widget.currentUser.userId,
        ),
        messageIds: [messageId],
        fetchMessage: (id) => groupRepository.getRoomMessage(
          groupId: group.groupId,
          roomId: roomId,
          messageId: id,
        ),
      ),
      onSetReaction: (messageId, emojis) => _afterMutation(
        () => groupRepository.setRoomMessageReaction(
          groupId: group.groupId,
          roomId: roomId,
          messageId: messageId,
          userId: currentUser.userId,
          emojis: emojis,
        ),
        messageIds: [messageId],
        fetchMessage: (id) => groupRepository.getRoomMessage(
          groupId: group.groupId,
          roomId: roomId,
          messageId: id,
        ),
      ),
      onFetchMessagesAround: (messageId) =>
          groupRepository.getRoomMessagesAround(
            groupId: group.groupId,
            roomId: roomId,
            messageId: messageId,
            visibleFrom: _visibleFrom,
          ),
      pinnedMessageIds: currentRoom?.pinnedMessageIds ?? const [],
      onFetchMessage: (messageId) => groupRepository.getRoomMessage(
        groupId: group.groupId,
        roomId: roomId,
        messageId: messageId,
      ),
      onPinMessage: (messageId) => groupRepository.pinMessage(
        groupId: group.groupId,
        roomId: roomId,
        messageId: messageId,
      ),
      onUnpinMessage: (messageId) => groupRepository.unpinMessage(
        groupId: group.groupId,
        roomId: roomId,
        messageId: messageId,
      ),
      menuAnchorKey: _menuAnchorKey,
      extraActions: [
        TutorialTarget(
          id: TutorialTargetIds.chatAlbumButton,
          child: _AlbumButton(
            isDm: false,
            conversationId: group.groupId,
            roomId: roomId,
            currentUserId: currentUser.userId,
            onOpenAlbum: _showAlbumDialog,
            menuAnchorKey: _menuAnchorKey,
          ),
        ),
        TutorialTarget(
          id: TutorialTargetIds.chatNoteButton,
          child: NoteButton(
            isDm: false,
            conversationId: group.groupId,
            roomId: roomId,
            currentUser: currentUser,
            onNoteSelected: _showNoteDialog,
            menuAnchorKey: _menuAnchorKey,
          ),
        ),
        _PollButton(
          isDm: false,
          conversationId: group.groupId,
          roomId: roomId,
          currentUser: currentUser,
          menuAnchorKey: _menuAnchorKey,
        ),
        TutorialTarget(
          id: TutorialTargetIds.chatCalendarButton,
          child: _CalendarButton(
            isDm: false,
            conversationId: group.groupId,
            roomId: roomId,
            currentUser: currentUser,
            menuAnchorKey: _menuAnchorKey,
          ),
        ),
        _GroupMenuButton(
          currentUser: currentUser,
          group: group,
          roomId: roomId,
          roomName: roomName,
          currentRoom: currentRoom,
          roles: roles,
          showRoomTabBar: widget.showRoomTabBar,
          menuAnchorKey: _menuAnchorKey,
        ),
      ],
      onSenderTap: (userId) => _openProfileCard(context, userId),
    );
    // 開いている間は「いま見ている」ことを記録し、通知を止める（2026-11-13）。
    final chatScreen = RoomViewingPresence(
      userId: currentUser.userId,
      conversationId: group.groupId,
      roomId: roomId,
      child: chatScreenCore,
    );
    if (roomTabBarBuilder == null) return chatScreen;
    // 談論（寄合タブバーに並べたもの）を開いている間は、メッセージ画面の代わりに談論を出す
    // （2026-12-02）。タブバーは出したまま。
    return StreamBuilder<List<Notice>>(
      stream: _noticesStream,
      builder: (context, noticeSnapshot) {
        final notices = noticeSnapshot.data ?? const <Notice>[];
        // 通知のタップで開くお触れ（2026-12-02）。見つけたら選んで、印を消す。
        final pendingNoticeId = ref.watch(pendingNoticeIdProvider);
        if (pendingNoticeId != null &&
            notices.any((n) => n.noticeId == pendingNoticeId)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            ref.read(pendingNoticeIdProvider.notifier).set(null);
            setState(() {
              _boardId = null;
              _noticeId = pendingNoticeId;
            });
          });
        }
        final activeNoticeId =
            (_noticeId != null && notices.any((n) => n.noticeId == _noticeId))
            ? _noticeId
            : null;
        return StreamBuilder<List<Board>>(
          stream: _boardsStream,
          builder: (context, boardSnapshot) {
            final boards = boardSnapshot.data ?? const <Board>[];
            // 通知のタップで開く談論（2026-12-04）。お触れと同じく、見つけたら選んで、印を消す。
            final pendingBoardId = ref.watch(pendingBoardIdProvider);
            if (pendingBoardId != null &&
                boards.any((b) => b.boardId == pendingBoardId)) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                ref.read(pendingBoardIdProvider.notifier).set(null);
                setState(() {
                  _noticeId = null;
                  _boardId = pendingBoardId;
                });
              });
            }
            final activeBoardId =
                (_boardId != null && boards.any((b) => b.boardId == _boardId))
                ? _boardId
                : null;
            return Column(
              children: [
                roomTabBarBuilder(
                  boards,
                  activeBoardId,
                  notices,
                  activeNoticeId,
                ),
                CallPresenceBar(
                  conversationId: group.groupId,
                  roomIds: {for (final r in rooms) r.roomId},
                ),
                Expanded(
                  child: activeNoticeId != null
                      ? NoticePaneHost(
                          key: ValueKey('tabbar-notice-$activeNoticeId'),
                          noticeId: activeNoticeId,
                          group: group,
                          currentUser: currentUser,
                          onGone: () => setState(() => _noticeId = null),
                        )
                      : activeBoardId != null
                      ? BoardPaneHost(
                          key: ValueKey('tabbar-board-$activeBoardId'),
                          boardId: activeBoardId,
                          isDm: false,
                          parentId: group.groupId,
                          currentUser: currentUser,
                          canManage: canManageBoards,
                          allMemberIds: group.memberIds,
                          onGone: () => setState(() => _boardId = null),
                        )
                      : MediaQuery.removePadding(
                          context: context,
                          removeTop: true,
                          child: chatScreen,
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// 広場の寄合（現在開いている寄合）固有の操作をまとめたハンバーガーメニュー
/// （2026-07-24追加、広場のカスタマイズ機能）。プロフィールカード・
/// メンバー一覧・招待リンク作成・ロール管理・広場削除・寄合モード選択は
/// `GroupSettingsPopup`（`openGroupSettings`項目から開く）に集約済み
/// （2026-09-13、単一モードでもこのメニューから同じ設定画面へ到達出来る
/// ようにした為、フラット化した重複表示をやめた）。メニュー自体はボタンの
/// 真下に開く（`PopupMenuPosition.under`）。
class _GroupMenuButton extends ConsumerStatefulWidget {
  const _GroupMenuButton({
    required this.currentUser,
    required this.group,
    required this.roomId,
    required this.roomName,
    required this.currentRoom,
    required this.roles,
    required this.showRoomTabBar,
    required this.menuAnchorKey,
  });

  final AppUser currentUser;
  final Group group;

  /// 現在表示中の寄合。
  final String roomId;
  final String roomName;

  /// [roomId]が指す寄合のドキュメント本体（`rolePriorityOverride`の現在値の
  /// 表示・編集に使う）。ロード中でまだ取得できていない場合はnull。
  final Room? currentRoom;

  /// この広場のカスタムロール一覧（優先順位並べ替えダイアログに渡す）。
  final List<GroupRole> roles;

  /// [_DmMenuButton.showRoomTabBar]と同じ理由（2026-10-11追加）。
  final bool showRoomTabBar;

  /// このボタン自身の位置（2026-09-12追加）。狭い画面ではAppBarの他の
  /// ポップアップボタン（ピン留め・アルバム・ノート・投票）がこのキーを
  /// 基準にポップアップ位置を揃える（`button_anchored_menu.dart`参照）。
  final GlobalKey menuAnchorKey;

  @override
  ConsumerState<_GroupMenuButton> createState() => _GroupMenuButtonState();
}

class _GroupMenuButtonState extends ConsumerState<_GroupMenuButton> {
  VoidCallback? _unregisterTrigger;

  @override
  void initState() {
    super.initState();
    // ドロップダウンを開いたまま、このボタンを押して直接切り替えられるように
    // 登録する（2026-10-10追加、`HeaderMenuSwitcher`参照）。
    _unregisterTrigger = registerHeaderMenuTrigger(
      context,
      widget.menuAnchorKey,
      _openMenu,
    );
  }

  @override
  void dispose() {
    _unregisterTrigger?.call();
    super.dispose();
  }

  Rect _buttonRect() {
    final box =
        widget.menuAnchorKey.currentContext!.findRenderObject()! as RenderBox;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _openMenu() async {
    // 寄合機能オフ（単一モード）の間は、寄合の名前変更・削除・退会など
    // 寄合関連の項目を出す意味が無い為、ハンバーガーメニュー自体を
    // 飛ばして広場の設定ポップアップを直接開く（2026-09-25追加）。
    // 退会は多寄合モードのメニューにのみ残る項目の為、単一モードでも
    // 退会出来るよう`GroupSettingsPopup`側に退会ボタンを追加している。
    if (!widget.group.roomsEnabled) {
      showGroupSettingsDialog(
        context,
        currentUser: widget.currentUser,
        group: widget.group,
        isGlass: ref.read(appUiStyleProvider) == AppUiStyle.glass,
      );
      return;
    }

    final buttonRect = _buttonRect();
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        Offset(buttonRect.left, buttonRect.bottom),
        Offset(buttonRect.right, buttonRect.bottom),
      ),
      Offset.zero & overlay.size,
    );

    final strings = ref.read(appStringsProvider);
    final vocabulary = ref.read(vocabularyProvider);
    final userId = widget.currentUser.userId;
    final isOwner = widget.group.ownerId == userId;
    final canManageRoles = hasGroupPermission(
      group: widget.group,
      userId: userId,
      permission: GroupPermission.manageRoles,
    );
    final canManagePermissions = hasGroupPermission(
      group: widget.group,
      userId: userId,
      permission: GroupPermission.managePermissions,
    );
    final canManageReadReceipts = hasGroupPermission(
      group: widget.group,
      userId: userId,
      permission: GroupPermission.manageReadReceipts,
    );
    final canManageRooms = hasGroupPermission(
      group: widget.group,
      userId: userId,
      permission: GroupPermission.manageRooms,
    );
    final prefs =
        ref.read(conversationPrefsProvider(widget.currentUser.userId)).value ??
        const <String, ConversationPrefs>{};
    final readReceiptsEnabled = widget.group.readReceiptsEnabled;
    // 「この寄合独自の設定」がオンの間だけ、通知・既読はこの寄合専用の値を
    // 使う（広場全体の値より優先、2026-07-29追加）。単一モードにはこの
    // 概念自体が無い（常に広場全体の値を直接編集する）。
    var customSettingsEnabled =
        widget.currentRoom?.customSettingsEnabled ?? false;
    var roomMuted =
        prefs[widget.group.groupId]?.roomNotificationOverrides[widget.roomId] ??
        false;
    var roomReadReceiptsEnabled =
        widget.currentRoom?.readReceiptsEnabledOverride ?? readReceiptsEnabled;
    var roomReadReceiptsCountOnly =
        widget.currentRoom?.readReceiptsCountOnlyOverride ??
        widget.group.readReceiptsCountOnly;
    // 「加入前のメッセージを新規メンバーに見せる」の現在の有効値（この寄合独自の
    // 設定がオンならその上書き、なければ広場全体の値、2026-10-08追加）。
    var roomHistoryVisible =
        widget.currentRoom?.historyVisibleOverride ??
        widget.group.historyVisibleToNewMembers;
    final foreground = popupCardForeground(
      context,
      Theme.of(context).brightness,
      ref.read(appUiStyleProvider),
    );

    // 既読の切り替えが実際に保存へ進んだか（確認・案内で止まった時はfalse）。
    var readReceiptsApplied = false;

    Future<void> handle(_GroupMenuAction action) async {
      switch (action) {
        case _GroupMenuAction.renameRoom:
          if (!canManageRooms) return;
          final name = await _showRenameRoomDialog(
            context,
            strings,
            vocabulary,
            widget.roomName,
          );
          if (name == null) return;
          await ref
              .read(groupRepositoryProvider)
              .renameRoom(
                groupId: widget.group.groupId,
                roomId: widget.roomId,
                name: name,
              );
        case _GroupMenuAction.editRoomMembers:
          final room = widget.currentRoom;
          if (!canManageRooms || room == null || !room.isPrivate) return;
          await editPrivateRoomMembers(
            context,
            ref,
            group: widget.group,
            room: room,
            currentUserId: widget.currentUser.userId,
          );
        case _GroupMenuAction.deleteRoom:
          if (!canManageRooms) return;
          final confirmed = await _confirmDeleteRoom(
            context,
            strings,
            vocabulary,
          );
          if (!confirmed) return;
          try {
            await ref
                .read(groupRepositoryProvider)
                .deleteRoom(
                  groupId: widget.group.groupId,
                  roomId: widget.roomId,
                  requestedBy: widget.currentUser.userId,
                );
          } on StateError {
            if (context.mounted) {
              showAutoDismissBanner(
                context,
                message: strings.roomDeleteLastRoomError,
              );
            }
            return;
          }
          if (!context.mounted) return;
          if (Navigator.of(context).canPop()) {
            // 狭い画面（フルスクリーンpush）: 語らい一覧へ戻すのではなく、
            // 一番上（最古）の寄合を開き直す。最後の1つの寄合は削除
            // 出来ない仕様の為、削除後リストが空になることは無い
            // （2026-08-13追加）。
            final remainingRooms = await ref
                .read(groupRepositoryProvider)
                .watchRooms(
                  groupId: widget.group.groupId,
                  userId: widget.currentUser.userId,
                )
                .first;
            if (!context.mounted) return;
            if (remainingRooms.isNotEmpty) {
              final topRoom = remainingRooms.first;
              ref
                  .read(goRouterProvider)
                  .pushReplacement(
                    '/chat/group',
                    extra: GroupChatArgs(
                      currentUser: widget.currentUser,
                      group: widget.group,
                      roomId: topRoom.roomId,
                      roomName: topRoom.name,
                      showRoomTabBar: widget.showRoomTabBar,
                    ),
                  );
            } else {
              Navigator.of(context).pop();
            }
          }
        // 広い画面（埋め込みペイン）はcanPop()==falseで元々no-op。
        // TalksTab側の既存フォールバック（rooms.first）が自動的に
        // 一番上の寄合を選択する為、追加対応不要。
        case _GroupMenuAction.roomRolePriority:
          if (!canManageRoles) return;
          final regularRoles = widget.roles
              .where((r) => !r.isEveryone)
              .toList();
          final order =
              widget.currentRoom?.rolePriorityOverride ??
              widget.group.rolePriority;
          final orderedRoles = [
            for (final roleId in order)
              ...regularRoles.where((r) => r.roleId == roleId),
            for (final role in regularRoles)
              if (!order.contains(role.roleId)) role,
          ];
          GroupRolePriorityDialog.show(
            context,
            orderedRoles: orderedRoles,
            onSave: (roleIds) => ref
                .read(groupRepositoryProvider)
                .setRoomRolePriorityOverride(
                  groupId: widget.group.groupId,
                  roomId: widget.roomId,
                  roleIds: roleIds,
                ),
            onReset: widget.currentRoom?.rolePriorityOverride == null
                ? null
                : () => ref
                      .read(groupRepositoryProvider)
                      .setRoomRolePriorityOverride(
                        groupId: widget.group.groupId,
                        roomId: widget.roomId,
                        roleIds: null,
                      ),
          );
        case _GroupMenuAction.roomPostOverride:
          if (!canManagePermissions) return;
          final everyone = widget.roles.where((r) => r.isEveryone);
          final regular = widget.roles.where((r) => !r.isEveryone).toList();
          final order = widget.group.rolePriority;
          final ordered = [
            ...everyone,
            for (final roleId in order)
              ...regular.where((r) => r.roleId == roleId),
            for (final role in regular)
              if (!order.contains(role.roleId)) role,
          ];
          final room = widget.currentRoom;
          final hasOverride =
              (room?.postDenyRoleIds.isNotEmpty ?? false) ||
              (room?.postAllowRoleIds.isNotEmpty ?? false);
          GroupRoomPostOverrideDialog.show(
            context,
            roles: ordered,
            denyRoleIds: room?.postDenyRoleIds ?? const [],
            allowRoleIds: room?.postAllowRoleIds ?? const [],
            onSave: (deny, allow) => ref
                .read(groupRepositoryProvider)
                .setRoomPostOverrides(
                  groupId: widget.group.groupId,
                  roomId: widget.roomId,
                  denyRoleIds: deny,
                  allowRoleIds: allow,
                ),
            onReset: !hasOverride
                ? null
                : () => ref
                      .read(groupRepositoryProvider)
                      .setRoomPostOverrides(
                        groupId: widget.group.groupId,
                        roomId: widget.roomId,
                        denyRoleIds: const [],
                        allowRoleIds: const [],
                      ),
          );
        case _GroupMenuAction.toggleMute:
          // 「この寄合独自の設定」がオンの間だけこの項目が表示され、この
          // 寄合専用の値を切り替える（広場全体の既定値は`GroupSettingsPopup`
          // から編集する、2026-07-29変更）。
          ref
              .read(conversationPrefsRepositoryProvider)
              .setRoomNotificationsMuted(
                userId: widget.currentUser.userId,
                conversationId: widget.group.groupId,
                roomId: widget.roomId,
                // スイッチを押した時点で`roomMuted`は反転済み（二重に反転しない）。
                muted: roomMuted,
              );
        case _GroupMenuAction.toggleReadReceipts:
          // 既読機能のオン/オフはmanageReadReceipts権限を持つメンバーのみ
          // 操作可能（firestore.rulesで強制、メニュー項目自体もそれ以外は
          // enabled: falseにしている）。オフにする場合のみ、確定前に
          // 既読履歴が消える旨を警告する。「この寄合独自の設定」がオンの間
          // だけこの項目が表示され、この寄合専用の値を切り替える
          // （広場全体の既定値は`GroupSettingsPopup`から編集する、
          // 2026-07-29変更）。
          if (!canManageReadReceipts) return;
          if (roomReadReceiptsEnabled) {
            // 既読を隠す（オフにする）のは極みの人だけ（2026-10-17）。
            if (!ref.read(isKiwamiProvider(widget.currentUser.userId))) {
              showKiwamiOnlyDialog(
                context,
                strings,
                body: strings.kiwamiOnlyReadReceiptsBody,
              );
              return;
            }
            final confirmed = await confirmDisableReadReceipts(
              context,
              strings,
            );
            if (!confirmed) return;
          }
          readReceiptsApplied = true;
          ref
              .read(groupRepositoryProvider)
              .setRoomReadReceiptsEnabledOverride(
                groupId: widget.group.groupId,
                roomId: widget.roomId,
                enabled: !roomReadReceiptsEnabled,
              );
        case _GroupMenuAction.toggleReadReceiptsCountOnly:
          if (!canManageReadReceipts) return;
          ref
              .read(groupRepositoryProvider)
              .setRoomReadReceiptsCountOnlyOverride(
                groupId: widget.group.groupId,
                roomId: widget.roomId,
                // スイッチを押した時点で反転済み（二重に反転しない）。
                countOnly: roomReadReceiptsCountOnly,
              );
        case _GroupMenuAction.toggleHistoryVisible:
          // manageRooms権限を持つメンバーのみ（firestore.rulesで強制、メニュー
          // 項目自体もそれ以外はenabled: false、2026-10-08追加）。
          if (!canManageRooms) return;
          ref
              .read(groupRepositoryProvider)
              .setRoomHistoryVisibleOverride(
                groupId: widget.group.groupId,
                roomId: widget.roomId,
                // スイッチを押した時点で反転済み（二重に反転しない）。
                enabled: roomHistoryVisible,
              );
        case _GroupMenuAction.leave:
          GroupLeaveDialog.show(
            context,
            groupId: widget.group.groupId,
            userId: widget.currentUser.userId,
          );
        case _GroupMenuAction.openGroupSettings:
          // 広場の設定一式（プロフィールカード・メンバー一覧・招待リンク・
          // ロール管理・広場削除・寄合モード選択）はモード問わず
          // `GroupSettingsPopup`に集約している。広い画面ではサイドバーの
          // 歯車アイコンからも開けるが、単一モード（サイドバー自体が無い）
          // や狭い画面（RoomTabBar使用）にはその手段が無い為、
          // ハンバーガーメニューからも同じダイアログを開けるようにする
          // （2026-09-02追加、2026-09-13に常時表示化）。
          showGroupSettingsDialog(
            context,
            currentUser: widget.currentUser,
            group: widget.group,
            isGlass: ref.read(appUiStyleProvider) == AppUiStyle.glass,
          );
      }
    }

    final action = await showAnchoredMenu<_GroupMenuAction>(
      context: context,
      position: position,
      anchorKey: widget.menuAnchorKey,
      color: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      items: [
        PopupMenuItem<_GroupMenuAction>(
          enabled: false,
          padding: EdgeInsets.zero,
          // 「この寄合独自の設定」スイッチはタップしてもポップアップ全体を
          // 閉じない仕様のため（`MenuSwitchTile`参照）、`StatefulBuilder`で
          // ローカルな再描画経路を用意し、スイッチの見た目とそれに連動する
          // 3項目の表示/非表示をタップと同時に反映させる（2026-09-15追加。
          // 他の`HeaderMenuTile`はタップと同時にポップアップごと閉じるため
          // 対象外）。
          child: StatefulBuilder(
            builder: (context, setMenuState) => HeaderMenuPanel(
              children: [
                HeaderMenuTile(
                  label: strings.roomRenameLabel(vocabulary.textChannel),
                  foreground: foreground,
                  enabled: canManageRooms,
                  value: _GroupMenuAction.renameRoom,
                ),
                // 内寄合の、見られる人を変える（2026-12-02）。
                if (widget.currentRoom?.isPrivate == true)
                  HeaderMenuTile(
                    label: ref.read(boardStringsProvider).membersEdit,
                    foreground: foreground,
                    enabled: canManageRooms,
                    value: _GroupMenuAction.editRoomMembers,
                  ),
                // 寄合一覧サイドバーのごみ箱アイコンの代わり
                // （2026-07-30変更）。最後の1つの寄合は選べても実際には
                // 削除出来ず、リポジトリがStateErrorを投げてバナーで
                // 案内する（`handle`参照）。
                HeaderMenuTile(
                  label: strings.roomMenuDeleteLabel(vocabulary.textChannel),
                  foreground: foreground,
                  destructive: true,
                  centered: true,
                  enabled: canManageRooms,
                  value: _GroupMenuAction.deleteRoom,
                ),
                HeaderMenuTile(
                  label: strings.groupMenuLeave,
                  foreground: foreground,
                  enabled: !isOwner,
                  value: _GroupMenuAction.leave,
                ),
                // プロフィールカード・メンバー一覧・招待リンク・ロール管理・
                // 広場削除・寄合モード選択（単一/複数/寄合機能なし）は全て
                // `GroupSettingsPopup`に集約している（モードを問わず常時表示、
                // 2026-09-13変更。以前は単一モードだけこのメニューへ直接
                // フラット化していたが、単一モードでもこの項目から同じ設定
                // 画面へ到達出来るようになったため重複表示をやめた）。広い
                // 画面ではサイドバーの歯車アイコンとも重複するが実害は無い。
                HeaderMenuTile(
                  label: strings.groupMenuOpenSettings,
                  foreground: foreground,
                  value: _GroupMenuAction.openGroupSettings,
                ),
                if (widget.group.roomsEnabled) ...[
                  // 通知・既読・ロール優先順位の寄合固有設定は「この寄合独自の
                  // 設定」がオンの間だけ表示する（2026-07-29変更、広場全体の
                  // 既定値は`GroupSettingsPopup`から編集する）。単一モードには
                  // 寄合固有設定という概念自体が無い。
                  if (customSettingsEnabled) ...[
                    HeaderMenuTile(
                      label: strings.groupRoomRolePriorityMenuItem,
                      foreground: foreground,
                      enabled: canManageRoles,
                      value: _GroupMenuAction.roomRolePriority,
                    ),
                    HeaderMenuTile(
                      label: strings.groupRoomPostOverrideMenuItem,
                      foreground: foreground,
                      enabled: canManagePermissions,
                      value: _GroupMenuAction.roomPostOverride,
                    ),
                    // 通知・既読・既読の人数だけ・加入前のメッセージは、切り替えをスイッチにする
                    // （2026-11-15）。押した値はメニュー内で即座に反映し、保存は従来の処理
                    // （`handle`）に任せる。
                    MenuSwitchTile(
                      title: strings.groupRoomNotificationsLabel,
                      foreground: foreground,
                      value: !roomMuted,
                      enabled: true,
                      onChanged: (_) {
                        setMenuState(() => roomMuted = !roomMuted);
                        handle(_GroupMenuAction.toggleMute);
                      },
                    ),
                    MenuSwitchTile(
                      title: strings.groupRoomReadReceiptsLabel,
                      foreground: foreground,
                      value: roomReadReceiptsEnabled,
                      enabled: canManageReadReceipts,
                      onChanged: (_) async {
                        // 確認・極みの案内で止まることがあるため、保存の結果が出てから反映する。
                        readReceiptsApplied = false;
                        await handle(_GroupMenuAction.toggleReadReceipts);
                        if (readReceiptsApplied) {
                          setMenuState(
                            () => roomReadReceiptsEnabled =
                                !roomReadReceiptsEnabled,
                          );
                        }
                      },
                    ),
                    if (roomReadReceiptsEnabled)
                      MenuSwitchTile(
                        title: strings.groupRoomReadReceiptsCountOnly,
                        foreground: foreground,
                        value: roomReadReceiptsCountOnly,
                        enabled: canManageReadReceipts,
                        onChanged: (_) {
                          setMenuState(
                            () => roomReadReceiptsCountOnly =
                                !roomReadReceiptsCountOnly,
                          );
                          handle(_GroupMenuAction.toggleReadReceiptsCountOnly);
                        },
                      ),
                    MenuSwitchTile(
                      title: strings.groupRoomHistoryVisibleShow,
                      foreground: foreground,
                      value: roomHistoryVisible,
                      enabled: canManageRooms,
                      onChanged: (_) {
                        setMenuState(
                          () => roomHistoryVisible = !roomHistoryVisible,
                        );
                        handle(_GroupMenuAction.toggleHistoryVisible);
                      },
                    ),
                  ],
                  _MenuDivider(foreground: foreground),
                  MenuSwitchTile(
                    title: strings.groupRoomCustomSettingsLabel,
                    subtitle: strings.groupRoomCustomSettingsHint,
                    foreground: foreground,
                    value: customSettingsEnabled,
                    enabled: canManageRooms,
                    onChanged: (value) {
                      setMenuState(() => customSettingsEnabled = value);
                      ref
                          .read(groupRepositoryProvider)
                          .setRoomCustomSettingsEnabled(
                            groupId: widget.group.groupId,
                            roomId: widget.roomId,
                            enabled: value,
                          );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
    if (action == null || !mounted) return;
    await handle(action);
  }

  @override
  Widget build(BuildContext context) {
    final uiStyle = ref.watch(appUiStyleProvider);
    return IconButton(
      key: widget.menuAnchorKey,
      tooltip: '',
      icon: switch (uiStyle) {
        AppUiStyle.gekiga => const GekigaIconBadge(
          icon: Icons.menu,
          size: 32,
          seed: gekigaToolbarIconSeed,
        ),
        AppUiStyle.glass => const GlassIconBadge(
          icon: Icons.menu,
          size: 32,
          opaque: true,
        ),
        AppUiStyle.block ||
        AppUiStyle.chalk => const BlockIconBadge(icon: Icons.menu),
        AppUiStyle.flat || AppUiStyle.slant => FlatIconBadge(icon: Icons.menu),
        AppUiStyle.kinari => KinariIconBadge(icon: Icons.menu),
      },
      onPressed: _openMenu,
    );
  }
}
