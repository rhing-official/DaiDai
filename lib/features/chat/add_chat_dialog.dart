import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../l10n/strings.dart';
import '../../models/app_ui_style.dart';
import '../../models/app_user.dart';
import '../../models/direct_message.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/repository_providers.dart';
import '../../providers/user_providers.dart';
import '../../utils/open_conversation.dart';
import '../../utils/friend_request_error.dart';
import '../../utils/web_link.dart';
import '../../widgets/gekiga/gekiga_panel_box.dart';
import '../../widgets/gekiga/gekiga_text_field.dart';
import '../../widgets/interactive_swipe_back.dart';
import '../../widgets/profile_card_picker.dart';
import '../../widgets/qr_scan_screen.dart';
import '../profile/enmusubi_page.dart' show parseInviteRhingSeed;
import '../../widgets/clearable_text_field.dart';
import '../../theme/slant/slant_theme.dart';

/// 友達申請の送信ポップアップ（2026-07-29、画面遷移からポップアップ化）。
/// 相手のRhing Seedを検索し、まだ友達でなければ申請を送る。既に友達の場合は
/// そのまま一対を開く（＝IDを使うのは最初の1回だけで、以降はニックネームで
/// 見分けられるようにする方針）。「＋」ボタンのメニューポップアップの上に
/// 重ねて表示される（`TalksTab._showAddMenu`参照）。
class AddChatDialogContent extends ConsumerStatefulWidget {
  const AddChatDialogContent({
    required this.currentUser,
    required this.onClose,
    required this.onCompleted,
    super.key,
  });

  final AppUser currentUser;

  /// 閉じる（×）ボタン。このポップアップ自体だけを閉じ、下に重なっている
  /// 「＋」メニューポップアップは開いたままにする。
  final VoidCallback onClose;

  /// 一対を開いて画面遷移する直前に呼ぶ。このポップアップ・その下に重なって
  /// いる「＋」メニューポップアップの両方を閉じる必要がある為、[onClose]
  /// とは別のコールバックとして分離している。
  final VoidCallback onCompleted;

  @override
  ConsumerState<AddChatDialogContent> createState() =>
      _AddChatDialogContentState();
}

class _AddChatDialogContentState extends ConsumerState<AddChatDialogContent> {
  /// 標準のカードの切り替えなどを即座に反映する為、ログイン時に一度だけ
  /// 取得した`widget.currentUser`ではなく購読中の最新のユーザーを使う
  /// （2026-10-11）。
  AppUser get _liveUser =>
      ref.watch(watchedUserProvider(widget.currentUser.userId)).value ??
      widget.currentUser;

  final _controller = TextEditingController();
  bool _isSearching = false;
  String? _errorMessage;
  String? _successMessage;

  /// 検索で見つかった、まだ友達でない相手。非nullの間、検索フォームの代わりに
  /// プロフィールカード選択を含む確認UIを表示する。
  AppUser? _pendingTarget;
  String? _selectedProfileCardId;

  /// 申請に添える任意メッセージ（技術仕様書8.3レイヤー2、2026-09-07追加）。
  final _messageController = TextEditingController();

  /// [viaInvite]は招待リンク・QRコードから来た検索。Rhing Seedの入力検索に出ない設定
  /// （[AppUser.seedSearchable]がfalse）の相手も、こちらからは申請出来る。
  Future<void> _search({bool viaInvite = false}) async {
    final strings = ref.read(appStringsProvider);
    final rhingSeed = _controller.text.trim().toLowerCase().replaceFirst(
      RegExp(r'^@+'),
      '',
    );
    if (rhingSeed.isEmpty) return;

    setState(() {
      _isSearching = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final userRepository = ref.read(userRepositoryProvider);
      final other = await userRepository.findByRhingSeed(rhingSeed);
      if (other == null ||
          (!viaInvite &&
              !other.isSeedSearchable &&
              other.userId != widget.currentUser.userId)) {
        setState(() => _errorMessage = strings.friendSearchNotFound);
        return;
      }
      if (other.userId == widget.currentUser.userId) {
        setState(() => _errorMessage = strings.friendSearchSelf);
        return;
      }

      final friendRepository = ref.read(friendRepositoryProvider);
      final alreadyFriends = await friendRepository.isFriend(
        userId: widget.currentUser.userId,
        otherUserId: other.userId,
      );

      if (alreadyFriends) {
        final dmRepository = ref.read(directMessageRepositoryProvider);
        final dm = await dmRepository.getOrCreateDirectMessage(
          widget.currentUser,
          other,
        );
        // この一対で最も古い（`createdAt`が最小の）寄合を開く（2026-09-14
        // 変更、以前は`defaultRoomId`を直接参照していた）。
        final rooms = await dmRepository
            .watchRooms(dmId: dm.dmId, userId: widget.currentUser.userId)
            .first;
        if (!mounted || rooms.isEmpty) return;
        widget.onCompleted();
        // 設定した語らいレイアウトどおりに開く（2026-10-11変更）。
        await openDmInTalks(ref, dm, roomId: rooms.first.roomId);
        return;
      }

      // まだ友達でない場合は即送信せず、カード選択を含む確認UIへ切り替える。
      setState(() => _pendingTarget = other);
    } catch (e) {
      setState(
        () => _errorMessage = ref
            .read(appStringsProvider)
            .genericErrorTemplate(e),
      );
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  /// QRコードリーダーを開き、読み取った招待リンクをこのポップアップ自身の
  /// 検索ロジック（[_search]）にそのまま乗せる（2026-09-14追加）。縁結び
  /// ページ（`enmusubi_page.dart`の`_openScanner`）と違い、`/invite/:rhingSeed`
  /// （`InviteScreen`）へは遷移せず、この一対作成ポップアップ内で完結させる
  /// （既に友達ならそのまま一対を開き、未だ友達でなければこのポップアップの
  /// 確認ステップへ切り替わる）。
  Future<void> _openScanner(BuildContext context) async {
    final strings = ref.read(appStringsProvider);
    final scanned = await Navigator.of(context).push<String>(
      slideBackRoute(
        builder: (context) =>
            QrScanScreen(title: strings.enmusubiScanScreenTitle),
      ),
    );
    if (scanned == null || !mounted) return;
    final rhingSeed = parseInviteRhingSeed(scanned);
    if (rhingSeed == null) {
      setState(() => _errorMessage = strings.friendSearchNotFound);
      return;
    }
    _controller.text = '@$rhingSeed';
    await _search(viaInvite: true);
  }

  void _cancelPending() {
    _messageController.clear();
    setState(() {
      _pendingTarget = null;
      _selectedProfileCardId = null;
    });
  }

  Future<void> _confirmSend() async {
    final strings = ref.read(appStringsProvider);
    final other = _pendingTarget;
    if (other == null) return;

    setState(() {
      _isSearching = true;
      _errorMessage = null;
    });
    try {
      final friendRepository = ref.read(friendRepositoryProvider);
      final message = _messageController.text.trim();
      await friendRepository.sendRequest(
        from: widget.currentUser,
        to: other,
        message: message.isEmpty ? null : message,
      );
      final selectedProfileCardId = _selectedProfileCardId;
      if (selectedProfileCardId != null) {
        await ref
            .read(userRepositoryProvider)
            .setConversationProfileCard(
              userId: widget.currentUser.userId,
              conversationId: DirectMessage.idFor(
                widget.currentUser.userId,
                other.userId,
              ),
              profileCardId: selectedProfileCardId,
            );
      }
      if (!mounted) return;
      setState(() {
        _successMessage = strings.friendRequestSent;
        _pendingTarget = null;
        _selectedProfileCardId = null;
      });
      _controller.clear();
      _messageController.clear();
    } catch (e) {
      setState(() => _errorMessage = friendRequestErrorMessage(e, strings));
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final pendingTarget = _pendingTarget;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  strings.friendSearchTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: widget.onClose,
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: pendingTarget != null
                  ? _buildConfirmStep(context, strings, pendingTarget)
                  : _buildSearchStep(context, strings),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildSearchStep(BuildContext context, Strings strings) {
    final isGekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    return [
      Text(strings.friendSearchHint),
      const SizedBox(height: 16),
      isGekiga
          ? GekigaTextField(
              controller: _controller,
              autofocus: true,
              labelText: strings.friendSearchLabel,
              prefixText: '@',
              onSubmitted: (_) => _search(),
            )
          : ClearableTextField(
              controller: _controller,
              autofocus: true,
              decoration: InputDecoration(
                labelText: strings.friendSearchLabel,
                prefixText: '@',
                border: appOutlineInputBorder(context),
              ),
              onSubmitted: (_) => _search(),
            ),
      if (_errorMessage != null) ...[
        const SizedBox(height: 8),
        Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
      ],
      if (_successMessage != null) ...[
        const SizedBox(height: 8),
        Text(
          _successMessage!,
          style: TextStyle(color: Theme.of(context).colorScheme.primary),
        ),
      ],
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _isSearching ? null : _search,
          child: _isSearching
              ? const SizedBox.shrink()
              : Text(strings.friendSearchSearchButton),
        ),
      ),
      const SizedBox(height: 24),
      const Divider(),
      const SizedBox(height: 8),
      Text(strings.enmusubiQrDescription),
      const SizedBox(height: 12),
      Center(
        child: isGekiga
            ? GekigaJointedTileList(
                seeds: [widget.currentUser.rhingSeed.hashCode],
                selectedFlags: const [true],
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: QrImageView(
                      data: buildWebLink(
                        '/invite/${widget.currentUser.rhingSeed}',
                      ),
                      size: 160,
                    ),
                  ),
                ],
              )
            : Container(
                padding: const EdgeInsets.all(12),
                decoration: appBoxDecoration(
                  context,
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                child: QrImageView(
                  data: buildWebLink('/invite/${widget.currentUser.rhingSeed}'),
                  size: 160,
                ),
              ),
      ),
      const SizedBox(height: 16),
      Center(
        child: isGekiga
            ? GekigaJointedTileList(
                seeds: [strings.enmusubiScanButton.hashCode],
                selectedFlags: const [true],
                children: [
                  GekigaButton(
                    label: strings.enmusubiScanButton,
                    icon: Icons.qr_code_scanner,
                    onPressed: () => _openScanner(context),
                  ),
                ],
              )
            : OutlinedButton.icon(
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(strings.enmusubiScanButton),
                onPressed: () => _openScanner(context),
              ),
      ),
    ];
  }

  List<Widget> _buildConfirmStep(
    BuildContext context,
    Strings strings,
    AppUser target,
  ) {
    return [
      Text('@${target.rhingSeed}'),
      if (_errorMessage != null) ...[
        const SizedBox(height: 8),
        Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
      ],
      const SizedBox(height: 24),
      Text(
        strings.profileCardPickerLabel,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 8),
      ProfileCardPicker(
        strings: strings,
        cards: _liveUser.usableProfileCards,
        selectedCardId: _selectedProfileCardId,
        activeCard: _liveUser.activeProfileCard,
        onSelected: (id) => setState(() => _selectedProfileCardId = id),
      ),
      const SizedBox(height: 16),
      ClearableTextField(
        controller: _messageController,
        enabled: !_isSearching,
        maxLength: 100,
        decoration: InputDecoration(
          labelText: strings.friendRequestMessageLabel,
          border: appOutlineInputBorder(context),
        ),
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          TextButton(
            onPressed: _isSearching ? null : _cancelPending,
            child: Text(strings.cancel),
          ),
          const SizedBox(width: 8),
          // テーマの`ElevatedButtonThemeData.minimumSize`が横幅
          // `double.infinity`の為、`Row`直下に裸で置くと横幅の制約が
          // 衝突してレイアウトが破綻する（ボタンが見えなくなる不具合の
          // 原因、2026-08-14修正）。`Expanded`で有限の幅に収める。
          Expanded(
            child: ElevatedButton(
              onPressed: _isSearching ? null : _confirmSend,
              child: _isSearching
                  ? const SizedBox.shrink()
                  : Text(strings.friendSearchButton),
            ),
          ),
        ],
      ),
    ];
  }
}
