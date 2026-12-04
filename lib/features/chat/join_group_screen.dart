import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/strings.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../models/app_ui_style.dart';
import '../../l10n/vocabulary.dart';
import '../../models/app_user.dart';
import '../../l10n/invite_link_strings.dart';
import '../../models/group_invite_link.dart';
import '../../models/group_invite_preview.dart';
import '../../models/group_join_request.dart';
import '../../models/group_profile_card.dart';
import '../../providers/repository_providers.dart';
import '../../providers/user_providers.dart';
import '../../utils/open_conversation.dart';
import '../../widgets/group_profile_card_view.dart';
import '../../widgets/profile_card_picker.dart';
import '../auth/auth_gate.dart';

/// 招待リンク（`/g/:token`）・QRコード読み取りの両方から開かれる、
/// 広場への参加リクエスト確認画面。ログイン前に開かれた場合は[AuthGate]が
/// 先ずログイン・Rhing Seed登録を済ませてから、この画面本体を表示する。
class JoinGroupScreen extends StatelessWidget {
  const JoinGroupScreen({
    this.groupId,
    this.token,
    this.legacyLink = false,
    this.asDialog = false,
    this.currentUser,
    super.key,
  });

  /// 広場のid。公開の広場とコミュニティの導線から開く時だけ渡す。
  /// 非公開の広場は、招待リンクの[token]が要る（2026-12-04）。
  final String? groupId;

  /// 招待リンクのtoken（`/g/:token`）。有効性を確かめてから、対象の広場を決める。
  final String? token;

  /// 廃止した固定の招待リンクから開かれた時。使えなくなった旨だけを出す。
  final bool legacyLink;

  /// ポップアップで開く側が既に持っているログイン中のユーザー。渡すと、ユーザー情報の
  /// 購読（`watchedUserProvider`）が取れるまで待たずに、すぐ表示を始める（2026-11-12）。
  /// 新規登録の直後に、購読が失敗してポップアップがぐるぐるのまま進まなくなった為。
  /// 渡さない場合は、従来どおり購読を待つ。
  final AppUser? currentUser;

  /// trueなら、画面ではなくポップアップとして描く（[InviteScreen.asDialog]と同じ）。
  final bool asDialog;

  @override
  Widget build(BuildContext context) {
    // ポップアップでは`AuthGate`を通さない（[InviteScreen]と同じ理由）。
    if (asDialog) {
      return Consumer(
        builder: (context, ref, _) {
          final uid = ref.watch(authStateProvider).value?.uid;
          final user =
              currentUser ??
              (uid == null ? null : ref.watch(watchedUserProvider(uid)).value);
          if (user == null) {
            return const Dialog(
              child: SizedBox(
                width: 96,
                height: 96,
                child: Center(child: CircularProgressIndicator()),
              ),
            );
          }
          return _JoinGroupView(
            currentUser: user,
            groupId: groupId,
            token: token,
            legacyLink: legacyLink,
            asDialog: true,
          );
        },
      );
    }
    return AuthGate(
      builder: (context, currentUser) => _JoinGroupView(
        currentUser: currentUser,
        groupId: groupId,
        token: token,
        legacyLink: legacyLink,
        asDialog: asDialog,
      ),
    );
  }
}

enum _JoinStatus {
  loading,
  invalid,
  alreadyMember,
  pending,
  ready,
  sent,
  error,
}

class _JoinGroupView extends ConsumerStatefulWidget {
  const _JoinGroupView({
    required this.currentUser,
    required this.groupId,
    required this.token,
    required this.legacyLink,
    this.asDialog = false,
  });

  final AppUser currentUser;
  final String? groupId;
  final String? token;
  final bool legacyLink;
  final bool asDialog;

  @override
  ConsumerState<_JoinGroupView> createState() => _JoinGroupViewState();
}

class _JoinGroupViewState extends ConsumerState<_JoinGroupView> {
  /// 標準のカードの切り替えなどを即座に反映する為、ログイン時に一度だけ
  /// 取得した`widget.currentUser`ではなく購読中の最新のユーザーを使う
  /// （2026-10-11）。
  AppUser get _liveUser =>
      ref.watch(watchedUserProvider(widget.currentUser.userId)).value ??
      widget.currentUser;

  _JoinStatus _status = _JoinStatus.loading;
  GroupInvitePreview? _preview;

  /// 参加先の広場のid。[token]から開いた時は、リンクを確かめて決まる。
  String _groupId = '';

  /// リンクが使えない理由。無効のまま、理由に合う文言を出す。
  GroupInviteLinkStatus? _linkProblem;
  bool _isSending = false;
  String? _errorMessage;

  /// この広場で使うプロフィールカード（省略時は標準が適用される、
  /// 2026-07-29追加）。
  String? _selectedProfileCardId;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    // 以前はここでの例外がどこにも捕捉されておらず、何らかの理由（一時的な
    // 通信エラー等）で失敗すると`_status`が`loading`のまま止まり、画面が
    // スピナーが回り続けるだけで「新しいタブが開いても何も起きない」ように
    // 見える不具合になっていた。失敗時は再試行出来るエラー画面を出す。
    setState(() => _status = _JoinStatus.loading);
    try {
      final groupRepository = ref.read(groupRepositoryProvider);

      if (widget.legacyLink) {
        setState(() => _status = _JoinStatus.invalid);
        return;
      }
      final token = widget.token;
      if (token != null) {
        final link = await groupRepository.getInviteLink(token);
        if (!mounted) return;
        final problem = link?.statusAt(DateTime.now());
        if (link == null || problem != GroupInviteLinkStatus.active) {
          setState(() {
            _linkProblem = problem;
            _status = _JoinStatus.invalid;
          });
          return;
        }
        _groupId = link.groupId;
      } else {
        _groupId = widget.groupId ?? '';
      }

      final existingGroup = await groupRepository.getGroup(_groupId);
      if (!mounted) return;
      if (existingGroup != null) {
        setState(() => _status = _JoinStatus.alreadyMember);
        return;
      }

      final preview = await groupRepository.getInvitePreview(_groupId);
      if (!mounted) return;
      if (preview == null) {
        setState(() => _status = _JoinStatus.invalid);
        return;
      }

      final existingRequest = await groupRepository.getJoinRequest(
        groupId: _groupId,
        requesterId: widget.currentUser.userId,
      );
      if (!mounted) return;
      if (existingRequest?.status == GroupJoinRequestStatus.pending) {
        setState(() {
          _preview = preview;
          _status = _JoinStatus.pending;
        });
        return;
      }

      setState(() {
        _preview = preview;
        _status = _JoinStatus.ready;
      });
    } catch (e, stackTrace) {
      // 原因（どのドキュメントのどのフィールドか）を特定しやすいよう残す。
      debugPrint('広場参加画面の読み込みに失敗: $e\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _errorMessage = ref.read(appStringsProvider).genericErrorTemplate(e);
        _status = _JoinStatus.error;
      });
    }
  }

  Future<void> _requestToJoin() async {
    setState(() {
      _isSending = true;
      _errorMessage = null;
    });
    try {
      final groupRepository = ref.read(groupRepositoryProvider);
      // 承認不要の広場（2026-10-11）は申請ではなく、その場で参加する。
      final joinNow = _preview?.requiresApproval == false;
      if (joinNow) {
        await groupRepository.joinGroupWithoutApproval(
          _groupId,
          token: widget.token,
        );
      } else {
        await groupRepository.requestToJoin(
          groupId: _groupId,
          requester: widget.currentUser,
          token: widget.token,
        );
      }
      final selectedProfileCardId = _selectedProfileCardId;
      if (selectedProfileCardId != null) {
        await ref
            .read(userRepositoryProvider)
            .setConversationProfileCard(
              userId: widget.currentUser.userId,
              conversationId: _groupId,
              profileCardId: selectedProfileCardId,
            );
      }
      if (!mounted) return;
      if (joinNow) {
        await _openGroup();
        return;
      }
      setState(() => _status = _JoinStatus.sent);
    } catch (e) {
      if (!mounted) return;
      // 開いてから送るまでの間に、リンクが使えなくなった時は、その理由を出す。
      final problem = inviteStatusFromError(e);
      if (problem != null) {
        setState(() {
          _linkProblem = problem;
          _status = _JoinStatus.invalid;
        });
        return;
      }
      setState(
        () => _errorMessage = ref
            .read(appStringsProvider)
            .genericErrorTemplate(e),
      );
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _openGroup() async {
    final group = await ref.read(groupRepositoryProvider).getGroup(_groupId);
    if (!mounted || group == null) return;
    // 設定した語らいレイアウト（アイコンのみ／アイコン＋寄合一覧／左右分割）
    // どおりに開くため、`/chat/group`へ直接pushせず語らいタブへ選択を渡す
    // （2026-10-11変更、以前は常にフルスクリーン＋寄合タブバーで開いていた）。
    await openGroupInTalks(ref, group);
    // ポップアップで開いていた時は、語らいを開いたあとに閉じる。
    if (mounted && widget.asDialog) Navigator.of(context).pop();
  }

  /// 閉じる。ポップアップならそれを閉じ、画面なら語らいへ戻る。
  void _close(BuildContext context) {
    if (widget.asDialog) {
      Navigator.of(context).pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);

    if (widget.asDialog) {
      // `glassAwareDialog`が`Dialog`を作るので、中身は`AlertDialog`ではなく素の列にする
      // （`AlertDialog`を入れると、外側に縦長の`Dialog`がもう1つ出る）。
      return glassAwareDialog(
        isGlass: ref.watch(appUiStyleProvider) == AppUiStyle.glass,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.groupJoinScreenTitle,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                _buildBody(context, strings),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(strings.groupJoinScreenTitle),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _buildBody(context, strings),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, Strings strings) {
    switch (_status) {
      case _JoinStatus.loading:
        return const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: CircularProgressIndicator(),
          ),
        );
      case _JoinStatus.invalid:
        final linkStrings = ref.watch(inviteLinkStringsProvider);
        return _Message(
          text: widget.legacyLink
              ? linkStrings.legacyLink
              : switch (_linkProblem) {
                  GroupInviteLinkStatus.revoked => linkStrings.joinRevoked,
                  GroupInviteLinkStatus.expired => linkStrings.joinExpired,
                  GroupInviteLinkStatus.exhausted => linkStrings.joinExhausted,
                  _ => strings.groupJoinInvalid,
                },
          strings: strings,
          onClose: widget.asDialog ? null : () => _close(context),
        );
      case _JoinStatus.alreadyMember:
        return _Message(
          text: strings.groupJoinAlreadyMember,
          strings: strings,
          actionLabel: strings.groupJoinOpenGroup,
          onAction: _openGroup,
          onClose: widget.asDialog ? null : () => _close(context),
        );
      case _JoinStatus.pending:
        return _Message(
          text: strings.groupJoinPending,
          strings: strings,
          onClose: widget.asDialog ? null : () => _close(context),
        );
      case _JoinStatus.error:
        return _Message(
          text: _errorMessage ?? strings.genericErrorMessage,
          strings: strings,
          actionLabel: strings.groupJoinRetry,
          onAction: _resolve,
          onClose: widget.asDialog ? null : () => _close(context),
        );
      case _JoinStatus.sent:
        return _Message(
          text: strings.groupJoinRequestSent,
          strings: strings,
          onClose: widget.asDialog ? null : () => _close(context),
        );
      case _JoinStatus.ready:
        final preview = _preview!;
        final previewName = preview.name.isEmpty
            ? ref.watch(vocabularyProvider).plaza
            : preview.name;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 広場のプロフィールカード（背景・アイコン・広場名・説明）をそのまま
            // 見せる（2026-10-13）。招待リンクのプレビューと同じ描画。
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: AspectRatio(
                aspectRatio: 0.8,
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: GroupProfileCardView(
                    card: GroupProfileCard(
                      name: previewName,
                      description: preview.description,
                      iconUrl: preview.iconUrl,
                      backgroundImageUrl: preview.backgroundImageUrl,
                      iconFocal: preview.iconFocal,
                      backgroundFocal: preview.backgroundFocal,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              preview.requiresApproval
                  ? strings.groupJoinDescriptionTemplate(previewName)
                  : strings.groupJoinNoApprovalDescriptionTemplate(previewName),
              textAlign: TextAlign.center,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                strings.profileCardPickerLabel,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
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
            ElevatedButton(
              onPressed: _isSending ? null : _requestToJoin,
              child: _isSending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      preview.requiresApproval
                          ? strings.groupJoinRequestButton
                          : strings.groupJoinNowButton,
                    ),
            ),
          ],
        );
    }
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.text,
    required this.strings,
    required this.onClose,
    this.actionLabel,
    this.onAction,
  });

  final String text;
  final Strings strings;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// nullで`actionLabel`も無ければ、ボタンを出さない（ポップアップは外側のタップなどで閉じる）。
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, textAlign: TextAlign.center),
        if (onAction != null || onClose != null) ...[
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: onAction ?? onClose,
            child: Text(actionLabel ?? strings.inviteScreenGoHome),
          ),
        ],
      ],
    );
  }
}
