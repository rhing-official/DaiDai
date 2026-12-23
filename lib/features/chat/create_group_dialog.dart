import '../../utils/media_cache.dart';
import '../../utils/avatar_backdrop.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_ui_style.dart';
import '../../models/app_user.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../l10n/group_purpose_strings.dart';
import '../../l10n/public_plaza_strings.dart';
import '../../l10n/strings.dart';
import '../../l10n/vocabulary.dart';
import '../../models/group_profile_card.dart';
import '../../models/group_purpose.dart';
import '../../models/public_plaza.dart';
import '../../providers/app_locale_provider.dart';
import '../../l10n/app_locale.dart';
import '../../widgets/app_dropdown.dart';
import '../../utils/auto_dismiss_banner.dart';
import '../../providers/repository_providers.dart';
import '../../providers/user_providers.dart';
import '../../utils/open_conversation.dart';
import '../../theme/text_prominence_colors.dart';
import '../../widgets/gekiga/gekiga_text_field.dart';
import '../../widgets/glass/glass_avatar.dart';
import '../../widgets/profile_card_picker.dart';
import '../../widgets/toggles/app_switch.dart';
import '../../widgets/toggles/app_checkbox.dart';
import '../../widgets/clearable_text_field.dart';
import '../../theme/slant/slant_theme.dart';
import '../../theme/gekiga/gekiga_theme.dart';

/// 友達一覧をプルダウン選択出来るよう、Rhing Seedではなく呼び名（未設定ならRhing Seed）で表示する。
String _displayName(AppUser user) {
  final nickname = user.activeNickname?.text;
  return (nickname != null && nickname.isNotEmpty)
      ? nickname
      : '@${user.rhingSeed}';
}

/// 友達一覧（フルプロフィール、呼び名表示の為）を監視する。
final _candidateFriendsProvider = StreamProvider.family<List<AppUser>, String>((
  ref,
  userId,
) {
  final friendRepository = ref.watch(friendRepositoryProvider);
  final userRepository = ref.watch(userRepositoryProvider);
  return friendRepository
      .watchFriends(userId)
      .asyncMap(
        (friends) => userRepository.getUsersByIds(
          friends.map((f) => f.friendUserId).toList(),
        ),
      );
});

/// 広場（グループ）作成ポップアップ（2026-07-29、画面遷移からポップアップ化）。
/// 1人（自分だけ）からでも作成できる（2026-11-10、以前は3人以上）。「＋」ボタンのメニューポップアップの
/// 上に重ねて表示される（`TalksTab._showAddMenu`参照）。
///
/// 手順1（広場名・寄合を複数作るか決める）→手順2（友達をチェックボックスで
/// 選ぶ、名前検索あり）の2手順ウィザードにしている（2026-07-29）。
class CreateGroupDialogContent extends ConsumerStatefulWidget {
  const CreateGroupDialogContent({
    required this.currentUser,
    required this.onClose,
    required this.onCompleted,
    super.key,
  });

  final AppUser currentUser;

  /// 閉じる（×）ボタン。このポップアップ自体だけを閉じ、下に重なっている
  /// 「＋」メニューポップアップは開いたままにする。
  final VoidCallback onClose;

  /// 広場を開いて画面遷移する直前に呼ぶ。このポップアップ・その下に重なって
  /// いる「＋」メニューポップアップの両方を閉じる必要がある為、[onClose]
  /// とは別のコールバックとして分離している。
  final VoidCallback onCompleted;

  @override
  ConsumerState<CreateGroupDialogContent> createState() =>
      _CreateGroupDialogContentState();
}

class _CreateGroupDialogContentState
    extends ConsumerState<CreateGroupDialogContent> {
  static const _totalSteps = 2;

  final _nameController = TextEditingController();
  final _searchController = TextEditingController();
  final _members = <AppUser>[];

  int _step = 1;
  bool _isCreating = false;
  String? _errorMessage;

  /// 寄合を複数扱うか（2026-07-29追加）。falseを選んだ場合、後から
  /// ハンバーガーメニューの「寄合を複数扱う」でtrueに切り替えられる
  /// （逆方向は不可、`Group.roomsEnabled`参照）。
  bool _roomsEnabled = true;

  /// この広場で使うプロフィールカード（nullは標準に追従、2026-10-11追加）。
  String? _selectedProfileCardId;

  /// 作る時に、公開の広場にするか（2026-12-04）。公開には、一覧に載る説明文と言語が要る。
  bool _public = false;

  /// 用途。全員ロールの権限の初期値になる（保存はしない、2026-12-04）。
  GroupPurpose _purpose = GroupPurpose.none;
  final _descriptionController = TextEditingController();
  late PublicPlazaLanguage _language = switch (ref.read(appLocaleProvider)) {
    AppLocale.japanese => PublicPlazaLanguage.ja,
    AppLocale.britishEnglish => PublicPlazaLanguage.en,
    AppLocale.french => PublicPlazaLanguage.fr,
  };

  void _goToStep2() {
    if (_nameController.text.trim().isEmpty) {
      setState(
        () => _errorMessage = ref
            .read(appStringsProvider)
            .createGroupNameRequiredError,
      );
      return;
    }
    if (_public && _descriptionController.text.trim().isEmpty) {
      setState(
        () => _errorMessage = ref
            .read(publicPlazaStringsProvider)
            .createDescriptionRequired,
      );
      return;
    }
    setState(() {
      _errorMessage = null;
      _step = 2;
    });
  }

  void _goBackToStep1() {
    setState(() {
      _errorMessage = null;
      _step = 1;
    });
  }

  Future<void> _createGroup() async {
    setState(() {
      _isCreating = true;
      _errorMessage = null;
    });

    try {
      final groupRepository = ref.read(groupRepositoryProvider);
      final group = await groupRepository.createGroup(
        name: _nameController.text.trim(),
        owner: widget.currentUser,
        members: _members,
        roomsEnabled: _roomsEnabled,
        purpose: _purpose,
      );
      final selectedProfileCardId = _selectedProfileCardId;
      if (selectedProfileCardId != null) {
        try {
          await ref
              .read(userRepositoryProvider)
              .setConversationProfileCard(
                userId: widget.currentUser.userId,
                conversationId: group.groupId,
                profileCardId: selectedProfileCardId,
              );
        } catch (e) {
          // 広場自体は作成済みのため巻き戻さず、カードは後から広場の設定で選べる。
          debugPrint('広場作成時のプロフィールカード保存に失敗: $e');
        }
      }
      if (_public) {
        // 公開は、説明文（広場のカード）と言語が要る。失敗しても、広場は作成済みなので巻き戻さず、
        // 内広場のまま開き、設定から公開し直せる旨を伝える。
        try {
          await groupRepository.updateProfileCard(
            groupId: group.groupId,
            card: GroupProfileCard(
              name: _nameController.text.trim(),
              description: _descriptionController.text.trim(),
            ),
          );
          await groupRepository.setGroupPublic(
            groupId: group.groupId,
            isPublic: true,
            language: _language,
          );
        } catch (e) {
          debugPrint('広場作成時の公開に失敗: $e');
          if (mounted) {
            showAutoDismissBanner(
              context,
              message: ref.read(publicPlazaStringsProvider).createPublishFailed,
            );
          }
        }
      }
      // 作成直後の広場は常に「メイン」という名前の寄合が1つだけ存在する
      // （GroupRepository.createGroup参照）。
      final rooms = await groupRepository
          .watchRooms(groupId: group.groupId, userId: widget.currentUser.userId)
          .first;

      if (!mounted || rooms.isEmpty) return;
      widget.onCompleted();
      // 設定した語らいレイアウトどおりに開く（2026-10-11変更）。
      await openGroupInTalks(ref, group, roomId: rooms.first.roomId);
    } catch (e) {
      setState(
        () => _errorMessage = ref
            .read(appStringsProvider)
            .genericErrorTemplate(e),
      );
    } finally {
      if (mounted) {
        setState(() => _isCreating = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                  ref.watch(appStringsProvider).createGroupTitle,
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
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _StepIndicator(currentStep: _step, totalSteps: _totalSteps),
        ),
        const Divider(height: 1),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: _step == 1 ? _buildStep1() : _buildStep2(),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildStep1() {
    final isGekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    final strings = ref.watch(appStringsProvider);
    final liveUser =
        ref.watch(watchedUserProvider(widget.currentUser.userId)).value ??
        widget.currentUser;
    return [
      isGekiga
          ? GekigaTextField(
              controller: _nameController,
              autofocus: true,
              labelText: strings.createGroupNameLabel,
              onSubmitted: (_) => _goToStep2(),
            )
          : ClearableTextField(
              controller: _nameController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: strings.createGroupNameLabel,
                border: appOutlineInputBorder(context),
              ),
              onSubmitted: (_) => _goToStep2(),
            ),
      const SizedBox(height: 16),
      AppDropdown<GroupPurpose>(
        label: ref.watch(groupPurposeStringsProvider).label,
        items: [
          for (final purpose in GroupPurpose.values)
            AppDropdownItem(
              value: purpose,
              label: ref.watch(groupPurposeStringsProvider).nameOf(purpose),
            ),
        ],
        value: _purpose,
        onChanged: (value) => setState(() => _purpose = value),
      ),
      const SizedBox(height: 4),
      Text(
        ref.watch(groupPurposeStringsProvider).hintOf(_purpose),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: 16),
      AppSwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: _roomsEnabled,
        title: Text(strings.createGroupMultiRoomTitle),
        subtitle: Text(strings.createGroupMultiRoomSubtitle),
        onChanged: (value) => setState(() => _roomsEnabled = value),
      ),
      // 公開の広場にするか（2026-12-04）。オンなら、言語と説明文（一覧に載る）を入れる。
      AppSwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: _public,
        title: Text(
          ref
              .watch(publicPlazaStringsProvider)
              .settingsTitle(ref.watch(vocabularyProvider).publicPlaza),
        ),
        subtitle: Text(ref.watch(publicPlazaStringsProvider).settingsSubtitle),
        onChanged: (value) => setState(() => _public = value),
      ),
      if (_public) ...[
        const SizedBox(height: 8),
        AppDropdown<PublicPlazaLanguage>(
          label: ref.watch(publicPlazaStringsProvider).chooseLanguage,
          value: _language,
          items: [
            AppDropdownItem(
              value: PublicPlazaLanguage.ja,
              label: ref.watch(publicPlazaStringsProvider).languageJa,
            ),
            AppDropdownItem(
              value: PublicPlazaLanguage.en,
              label: ref.watch(publicPlazaStringsProvider).languageEn,
            ),
            AppDropdownItem(
              value: PublicPlazaLanguage.fr,
              label: ref.watch(publicPlazaStringsProvider).languageFr,
            ),
          ],
          onChanged: (value) => setState(() => _language = value),
        ),
        const SizedBox(height: 12),
        isGekiga
            ? GekigaTextField(
                controller: _descriptionController,
                labelText: ref
                    .watch(publicPlazaStringsProvider)
                    .createDescriptionLabel,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(
                    kMaxGroupProfileCardDescriptionLength,
                  ),
                ],
              )
            : ClearableTextField(
                controller: _descriptionController,
                maxLength: kMaxGroupProfileCardDescriptionLength,
                maxLines: 3,
                minLines: 2,
                decoration: InputDecoration(
                  labelText: ref
                      .watch(publicPlazaStringsProvider)
                      .createDescriptionLabel,
                  border: appOutlineInputBorder(context),
                ),
              ),
      ],
      const SizedBox(height: 8),
      Text(
        strings.profileCardPickerLabel,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 8),
      ProfileCardPicker(
        strings: strings,
        cards: liveUser.usableProfileCards,
        selectedCardId: _selectedProfileCardId,
        activeCard: liveUser.activeProfileCard,
        onSelected: (id) => setState(() => _selectedProfileCardId = id),
      ),
      if (_errorMessage != null) ...[
        const SizedBox(height: 8),
        Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
      ],
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _goToStep2,
          child: Text(strings.createGroupNextButton),
        ),
      ),
    ];
  }

  List<Widget> _buildStep2() {
    final isGekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    final strings = ref.watch(appStringsProvider);
    return [
      Text(strings.createGroupMemberStepTitle),
      const SizedBox(height: 8),
      isGekiga
          ? GekigaTextField(
              controller: _searchController,
              labelText: strings.createGroupSearchLabel,
              prefixIcon: Icon(Icons.search, color: gekigaTextColor(context)),
              onChanged: (_) => setState(() {}),
            )
          : ClearableTextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: strings.createGroupSearchLabel,
                prefixIcon: const Icon(Icons.search),
                border: appOutlineInputBorder(context),
              ),
              onChanged: (_) => setState(() {}),
            ),
      const SizedBox(height: 8),
      Consumer(
        builder: (context, ref, _) {
          final friendsAsync = ref.watch(
            _candidateFriendsProvider(widget.currentUser.userId),
          );
          final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
          final emptyStateColor = isGekiga
              ? gekigaTextColor(context).withValues(alpha: 0.75)
              : resolveTertiaryTextColor(context, isGlass: isGlass);
          return friendsAsync.when(
            data: (friends) {
              if (friends.isEmpty) {
                return Text(
                  strings.createGroupNoFriends,
                  style: TextStyle(color: emptyStateColor),
                );
              }
              final query = _searchController.text.trim().toLowerCase();
              final filtered = query.isEmpty
                  ? friends
                  : friends
                        .where(
                          (u) =>
                              _displayName(u).toLowerCase().contains(query) ||
                              u.rhingSeed.toLowerCase().contains(query),
                        )
                        .toList();
              if (filtered.isEmpty) {
                return Text(
                  strings.createGroupNoMatch,
                  style: TextStyle(color: emptyStateColor),
                );
              }
              return ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final friend = filtered[index];
                    final selected = _members.any(
                      (m) => m.userId == friend.userId,
                    );
                    final icon = friend.activeIcon;
                    return AppCheckboxListTile(
                      value: selected,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.trailing,
                      secondary: isGlass
                          ? GlassAvatar(
                              size: 40,
                              image: icon != null
                                  ? cachedNetworkImage(icon.url)
                                  : null,
                              fallback: icon != null
                                  ? null
                                  : Icon(
                                      Icons.person,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                            )
                          : appCircleAvatar(
                              context,
                              backgroundImage: icon != null
                                  ? cachedNetworkImage(icon.url)
                                  : null,
                              backgroundColor: avatarBackdropColor(
                                context,
                                friend.activeProfileCard?.iconFocal,
                              ),
                              foregroundColor: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              child: icon == null
                                  ? const Icon(Icons.person)
                                  : null,
                            ),
                      title: Text(_displayName(friend)),
                      onChanged: (checked) => setState(() {
                        if (checked ?? false) {
                          _members.add(friend);
                        } else {
                          _members.removeWhere(
                            (m) => m.userId == friend.userId,
                          );
                        }
                        _errorMessage = null;
                      }),
                    );
                  },
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (e, _) => Text(
              strings.createGroupFriendsLoadError(e),
              style: const TextStyle(color: Colors.red),
            ),
          );
        },
      ),
      const SizedBox(height: 8),
      Text(
        strings.createGroupSelectedCount(_members.length),
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      if (_errorMessage != null) ...[
        const SizedBox(height: 8),
        Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
      ],
      const SizedBox(height: 16),
      Row(
        children: [
          OutlinedButton(
            onPressed: _isCreating ? null : _goBackToStep1,
            child: Text(strings.back),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: _isCreating ? null : _createGroup,
              child: _isCreating
                  ? const SizedBox.shrink()
                  : Text(strings.commonCreate),
            ),
          ),
        ],
      ),
    ];
  }
}

/// ポップアップ上部の「今どの手順にいるか」を丸数字で示すインジケーター
/// （2026-07-29追加）。現在の手順・完了済みの手順は塗りつぶし、
/// 手順同士は横線で繋ぐ。
class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.currentStep, required this.totalSteps});

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var step = 1; step <= totalSteps; step++) ...[
          if (step > 1)
            Container(
              width: 32,
              height: 2,
              color: step <= currentStep
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
            ),
          _StepCircle(number: step, filled: step <= currentStep),
        ],
      ],
    );
  }
}

class _StepCircle extends StatelessWidget {
  const _StepCircle({required this.number, required this.filled});

  final int number;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: appBoxDecoration(
        context,
        shape: BoxShape.circle,
        color: filled ? colorScheme.primary : Colors.transparent,
        border: Border.all(
          color: filled ? colorScheme.primary : colorScheme.outlineVariant,
          width: 1.5,
        ),
      ),
      child: Text(
        '$number',
        style: TextStyle(
          color: filled ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }
}
