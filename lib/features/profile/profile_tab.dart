import '../../widgets/preserved_motion.dart';
import '../../utils/media_cache.dart';
import '../../theme/kinari/kinari_theme.dart';
import '../../widgets/kinari_surface.dart';
import '../../theme/backdrop_base.dart';
import '../../utils/avatar_backdrop.dart';
import 'dart:async';
import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../providers/kiwami_providers.dart';
import '../../utils/kiwami.dart';
import '../../widgets/liquid_tile_group.dart';
import '../../widgets/kiwami_only_dialog.dart';
import '../../router/back_stack.dart';
import '../../l10n/strings.dart';
import '../../l10n/vocabulary.dart';
import '../../models/app_ui_style.dart';
import '../../models/app_user.dart';
import '../../models/direct_message.dart';
import '../../models/font_design.dart';
import '../../models/group.dart';
import '../../models/nav_chip_layout.dart';
import '../../models/profile_card.dart';
import '../../l10n/app_locale.dart';
import '../../models/profile_material.dart';
import '../../utils/birthday_format.dart';
import '../../utils/color_presets.dart';
import '../../utils/color_hex.dart';
import '../../providers/app_locale_provider.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/category_list_alignment_provider.dart';
import '../../providers/nav_chip_layout_provider.dart';
import '../../providers/custom_font_colors_provider.dart';
import '../../providers/home_shell_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/user_providers.dart';
import '../../repositories/user_repository.dart';
import '../../theme/gekiga/gekiga_colors.dart';
import '../../theme/text_prominence_colors.dart';
import '../../utils/auto_dismiss_banner.dart';
import '../../utils/text_truncate.dart';
import 'focal_edit_overlay.dart';
import '../../widgets/always_animated_image.dart';
import '../../widgets/gekiga/gekiga_icon_badge.dart';
import '../../widgets/home_tab_swipe.dart';
import '../../widgets/slide_select_list.dart';
import '../../theme/block/block_theme.dart';
import '../../providers/text_size_provider.dart';
import '../../providers/selection_motion_provider.dart';
import '../../widgets/ring_list_scope.dart';
import '../../widgets/uniform_block_column.dart';
import '../../utils/sidebar_width.dart';
import '../../widgets/gekiga/gekiga_panel_box.dart';
import '../../widgets/gekiga/gekiga_section_header.dart';
import '../../widgets/glass/glass_avatar.dart';
import '../settings/settings_tab.dart'
    show PresetColorSwatch, confirmDeletePresetColor;
import '../../widgets/glass/glass_dialog.dart';
import '../../widgets/glass/glass_surface.dart';
import '../../theme/app_theme.dart';
import '../../widgets/focal_circle_avatar.dart';
import '../../widgets/focal_image.dart';
import '../../widgets/profile_card_picker.dart';
import '../../widgets/profile_card_view.dart';
import '../../widgets/slide_drilldown.dart';
import '../../widgets/vertical_edge_fade.dart';
import '../chat/conversation_profile_card_dialog.dart';
import '../chat/talks_tab.dart'
    show CategoryTab, kIconSplitHandleWidth, watchDmListLabel;
import '../../l10n/tutorial_content.dart';
import '../guide/tutorial/tutorial_controller.dart';
import '../guide/tutorial/tutorial_target.dart';
import 'enmusubi_page.dart';
import '../../widgets/dialog_keyboard_shortcuts.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/toggles/app_switch.dart';
import '../../widgets/toggles/app_checkbox.dart';
import '../../widgets/toggles/app_radio.dart';
import '../../widgets/honeycomb_color_picker.dart';
import '../../widgets/copy_link_row.dart';
import '../../widgets/clearable_text_field.dart';
import '../../widgets/app_text_context_menu.dart';
import '../../theme/slant/slant_theme.dart';
import '../../theme/gekiga/gekiga_theme.dart';

enum _ProfileSection { kura, koubou, enmusubi }

/// 画面幅がこれ以上あれば、左にカテゴリ一覧（サイドバー）、右にそのカテゴリの
/// 内容を表示する2ペイン表示にする。設定タブ（`settings_tab.dart`）と同じ
/// 考え方・同じ閾値。これ未満の狭い画面では、カテゴリ一覧→内容の1段だけ
/// ドリルダウンする。
const _kProfileSplitBreakpoint = 760.0;

/// サイドバーの幅。
// 設定・運営タブのサイドバー（`_kSettingsSidebarWidth`/`_kSupportSidebarWidth`）
// と幅をそろえる（以前は220でわずかにずれていた）。語らい一覧
// （`talks_tab.dart`）とも揃えるため2026-08-14に240→260→250→260へ変更。
// 2026-12-05から、項目名の実寸に合わせる（`categorySidebarWidth`）。標準の幅（`sidebarWidthFor`）が上限。

/// ニックネーム・ステメ・プロフィールカードのローカル採番id。
/// 以前は`Random().nextInt(1 << 32)`だったが、`1 << 32`はDart VM（ウィジェット
/// テストの実行環境）では4294967296になる一方、Web（dart2js/DDC）では
/// JSのビット演算が32bit符号あり整数に切り詰められるため0になり、
/// `Random().nextInt(0)`が即座にRangeErrorを投げてsetStateの手前で
/// 処理が止まっていた（「ダイアログは閉じるが何も起こらない」の実体）。
/// 画像素材はFirestoreの`doc().id`でidを採番しておりこの経路を通らない為、
/// 影響は文字系の項目（ニックネーム・ステメ・工房カード）だけに出ていた。
/// ビット演算を経由しない10進リテラルにすることでVM・Web両方で正しく動く。
String _newLocalId() =>
    '${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(4294967296)}';

/// 身だしなみタブ。「蔵」（素材の登録・管理）と「工房」（蔵の素材を組み合わせた
/// プロフィールカードの作成）をボタンで切り替えて表示する。
class ProfileTab extends ConsumerStatefulWidget {
  const ProfileTab({required this.currentUser, super.key});

  final AppUser currentUser;

  @override
  ConsumerState<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends ConsumerState<ProfileTab> {
  late AppUser _user;
  bool _uploadingIcon = false;
  bool _uploadingBackground = false;

  /// 狭い画面のドリルダウンでのみ使う、選択中カテゴリ。
  /// 広い画面では常に先頭（蔵）を既定選択として表示する。
  _ProfileSection? _selectedSection;

  /// 工房の空き枠タップでカード編集画面を開く処理は、Hero遷移のフェード時間
  /// （300ms）の間にInkWellへの反応が一瞬遅れて見えることがあり、その間に
  /// 連打・ダブルタップされると[_openCardZoom]が多重に呼ばれ、同じ枠に対して
  /// 別々のidを持つカードが2件作られてしまう不具合があった。開いている間は
  /// 再入をブロックして防ぐ。
  bool _cardZoomOpening = false;

  /// 編集画面を開いている枠の番号。その間、一覧側のその枠のカードは隠す
  /// （編集画面のカードとして飛んでいった為）。閉じ終えたらnullに戻す。
  final _openingCardIndex = ValueNotifier<int?>(null);

  /// 起動時（ログイン時）に一度だけ取得したスナップショットのまま
  /// `_user`を保持し続けていた為、他端末・他セッションでの変更が
  /// 画面に反映されず、しかもローカルが把握している「削除すべき古い値」が
  /// サーバーの実データと食い違うことで工房カードの重複が起きる一因にも
  /// なっていた。Firestoreの変更をリアルタイムに購読し、`_user`を
  /// 常に最新へ追従させる。
  StreamSubscription<AppUser?>? _userSub;
  Timer? _errorBannerTimer;

  @override
  void initState() {
    super.initState();
    _user = widget.currentUser;
    _userSub = _repository.watchUser(widget.currentUser.userId).listen((user) {
      if (user != null && mounted) setState(() => _user = user);
    });
  }

  @override
  void dispose() {
    _openingCardIndex.dispose();
    _userSub?.cancel();
    _errorBannerTimer?.cancel();
    super.dispose();
  }

  UserRepository get _repository => ref.read(userRepositoryProvider);

  // 蔵の各セクション（アイコン・背景画像・ステメ・ニックネーム）は、追加操作が
  // それぞれ独立して非同期に走る（特にアップロード系はStorage往復で数秒かかる）。
  // 以前はローカルで組み立てたAppUser全体を`.set()`で丸ごと上書きしていた為、
  // 「アイコンのアップロード中にニックネームを追加する」のように複数の操作が
  // 重なると、後から完了した書き込みが先に完了した書き込みを消してしまう
  // 競合（lost update）が起きていた（activeIconIdが存在しないicon idを指す、
  // 追加したはずのニックネームがFirestore上には一切残っていない、といった形で
  // 実際に確認された）。[_addToList]/[_removeFromList]/[_setField]は
  // Firestoreの`arrayUnion`/`arrayRemove`とフィールド単位の`update()`を使い、
  // サーバー側で原子的にマージされるようにすることでこの競合を解消する。

  Future<void> _addToList(String field, Map<String, dynamic> value) async {
    try {
      await _repository.addToProfileList(_user.userId, field, value);
    } catch (e) {
      _showError('${ref.read(appStringsProvider).profileSaveError}: $e');
    }
  }

  Future<void> _removeFromList(String field, Map<String, dynamic> value) async {
    try {
      await _repository.removeFromProfileList(_user.userId, field, value);
    } catch (e) {
      _showError('${ref.read(appStringsProvider).profileSaveError}: $e');
    }
  }

  Future<void> _setField(String field, String? value) async {
    try {
      await _repository.setProfileField(_user.userId, field, value);
    } catch (e) {
      _showError('${ref.read(appStringsProvider).profileSaveError}: $e');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    _errorBannerTimer = showAutoDismissBanner(
      context,
      message: message,
      previousTimer: _errorBannerTimer,
    );
  }

  Future<void> _pickAndUploadIcon() async {
    if (_user.icons.length >= kMaxIcons) return;
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    setState(() => _uploadingIcon = true);
    try {
      final bytes = await picked.readAsBytes();
      final material = await _repository.uploadIcon(_user.userId, bytes);
      final shouldActivate = _user.activeIconId == null;
      setState(() {
        _user = _user.copyWith(
          icons: [..._user.icons, material],
          activeIconId: _user.activeIconId ?? material.id,
        );
      });
      await _addToList('icons', material.toJson());
      if (shouldActivate) await _setField('activeIconId', material.id);
    } catch (e) {
      _showError('${ref.read(appStringsProvider).profileIconUploadError}: $e');
    } finally {
      if (mounted) setState(() => _uploadingIcon = false);
    }
  }

  Future<void> _pickAndUploadBackground() async {
    if (_user.backgroundImages.length >= kMaxBackgroundImages) return;
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    setState(() => _uploadingBackground = true);
    try {
      final bytes = await picked.readAsBytes();
      final material = await _repository.uploadBackgroundImage(
        _user.userId,
        bytes,
      );
      final shouldActivate = _user.activeBackgroundImageId == null;
      setState(() {
        _user = _user.copyWith(
          backgroundImages: [..._user.backgroundImages, material],
          activeBackgroundImageId: _user.activeBackgroundImageId ?? material.id,
        );
      });
      await _addToList('backgroundImages', material.toJson());
      if (shouldActivate) {
        await _setField('activeBackgroundImageId', material.id);
      }
    } catch (e) {
      _showError(
        '${ref.read(appStringsProvider).profileBackgroundUploadError}: $e',
      );
    } finally {
      if (mounted) setState(() => _uploadingBackground = false);
    }
  }

  Future<void> _deleteIcon(ProfileMaterial material) async {
    final remaining = _user.icons.where((m) => m.id != material.id).toList();
    final wasActive = _user.activeIconId == material.id;
    final nextActiveId = wasActive
        ? (remaining.isEmpty ? null : remaining.first.id)
        : _user.activeIconId;
    setState(() {
      _user = _user.copyWith(icons: remaining, activeIconId: nextActiveId);
    });
    await _removeFromList('icons', material.toJson());
    if (wasActive) await _setField('activeIconId', nextActiveId);
    try {
      await _repository.deleteProfileMaterial(material);
    } catch (e) {
      _showError('${ref.read(appStringsProvider).profileIconUploadError}: $e');
    }
  }

  Future<void> _deleteBackground(ProfileMaterial material) async {
    final remaining = _user.backgroundImages
        .where((m) => m.id != material.id)
        .toList();
    final wasActive = _user.activeBackgroundImageId == material.id;
    final nextActiveId = wasActive
        ? (remaining.isEmpty ? null : remaining.first.id)
        : _user.activeBackgroundImageId;
    setState(() {
      _user = _user.copyWith(
        backgroundImages: remaining,
        activeBackgroundImageId: nextActiveId,
      );
    });
    await _removeFromList('backgroundImages', material.toJson());
    if (wasActive) await _setField('activeBackgroundImageId', nextActiveId);
    try {
      await _repository.deleteProfileMaterial(material);
    } catch (e) {
      _showError(
        '${ref.read(appStringsProvider).profileBackgroundUploadError}: $e',
      );
    }
  }

  Future<void> _addStatusMessage() async {
    if (_user.statusMessages.length >= kMaxStatusMessages) return;
    final result = await showAppDialog<_EditResult>(
      context: context,
      builder: (context) => const _StatusMessageDialog(),
    );
    final text = result?.text?.trim();
    if (text == null || text.isEmpty) return;

    final message = StatusMessage(id: _newLocalId(), text: text);
    final shouldActivate = _user.activeStatusMessageId == null;
    setState(() {
      _user = _user.copyWith(
        statusMessages: [..._user.statusMessages, message],
        activeStatusMessageId: _user.activeStatusMessageId ?? message.id,
      );
    });
    await _addToList('statusMessages', message.toJson());
    if (shouldActivate) await _setField('activeStatusMessageId', message.id);
  }

  Future<void> _editStatusMessage(StatusMessage message) async {
    final result = await showAppDialog<_EditResult>(
      context: context,
      builder: (context) => _StatusMessageDialog(initialText: message.text),
    );
    if (result == null) return;
    if (result.isDelete) {
      await _deleteStatusMessage(message);
      return;
    }

    final text = result.text?.trim();
    if (text == null || text.isEmpty || text == message.text) return;

    // id自体は変えず本文だけ差し替える。activeStatusMessageIdは
    // idで参照している為、id維持であれば選択状態は自動的に保たれる。
    final updated = StatusMessage(id: message.id, text: text);
    setState(() {
      _user = _user.copyWith(
        statusMessages: [
          for (final m in _user.statusMessages)
            if (m.id == message.id) updated else m,
        ],
      );
    });
    await _removeFromList('statusMessages', message.toJson());
    await _addToList('statusMessages', updated.toJson());
  }

  Future<void> _deleteStatusMessage(StatusMessage message) async {
    final remaining = _user.statusMessages
        .where((m) => m.id != message.id)
        .toList();
    final wasActive = _user.activeStatusMessageId == message.id;
    final nextActiveId = wasActive
        ? (remaining.isEmpty ? null : remaining.first.id)
        : _user.activeStatusMessageId;
    setState(() {
      _user = _user.copyWith(
        statusMessages: remaining,
        activeStatusMessageId: nextActiveId,
      );
    });
    await _removeFromList('statusMessages', message.toJson());
    if (wasActive) await _setField('activeStatusMessageId', nextActiveId);
  }

  Future<void> _addNickname() async {
    if (_user.nicknames.length >= kMaxNicknames) return;
    final result = await showAppDialog<_EditResult>(
      context: context,
      builder: (context) => const _NicknameDialog(),
    );
    final text = result?.text?.trim();
    if (text == null || text.isEmpty) return;

    final nickname = Nickname(id: _newLocalId(), text: text);
    final shouldActivate = _user.activeNicknameId == null;
    setState(() {
      _user = _user.copyWith(
        nicknames: [..._user.nicknames, nickname],
        activeNicknameId: _user.activeNicknameId ?? nickname.id,
      );
    });
    await _addToList('nicknames', nickname.toJson());
    if (shouldActivate) await _setField('activeNicknameId', nickname.id);
  }

  Future<void> _editNickname(Nickname nickname) async {
    final result = await showAppDialog<_EditResult>(
      context: context,
      builder: (context) => _NicknameDialog(initialText: nickname.text),
    );
    if (result == null) return;
    if (result.isDelete) {
      await _deleteNickname(nickname);
      return;
    }

    final text = result.text?.trim();
    if (text == null || text.isEmpty || text == nickname.text) return;

    final updated = Nickname(id: nickname.id, text: text);
    setState(() {
      _user = _user.copyWith(
        nicknames: [
          for (final n in _user.nicknames)
            if (n.id == nickname.id) updated else n,
        ],
      );
    });
    await _removeFromList('nicknames', nickname.toJson());
    await _addToList('nicknames', updated.toJson());
  }

  Future<void> _deleteNickname(Nickname nickname) async {
    final remaining = _user.nicknames
        .where((n) => n.id != nickname.id)
        .toList();
    final wasActive = _user.activeNicknameId == nickname.id;
    final nextActiveId = wasActive
        ? (remaining.isEmpty ? null : remaining.first.id)
        : _user.activeNicknameId;
    setState(() {
      _user = _user.copyWith(
        nicknames: remaining,
        activeNicknameId: nextActiveId,
      );
    });
    await _removeFromList('nicknames', nickname.toJson());
    if (wasActive) await _setField('activeNicknameId', nextActiveId);
  }

  Future<void> _addFontDesignMaterial() async {
    if (_user.fontDesignMaterials.length >= kMaxFontDesigns) return;
    final result = await showAppDialog<_FontDesignEditResult>(
      context: context,
      builder: (context) => const _FontDesignMaterialDialog(),
    );
    if (result == null || result.isDelete) return;

    final material = FontDesignMaterial(
      id: _newLocalId(),
      design: result.design,
    );
    final shouldActivate = _user.activeFontDesignMaterialId == null;
    setState(() {
      _user = _user.copyWith(
        fontDesignMaterials: [..._user.fontDesignMaterials, material],
        activeFontDesignMaterialId:
            _user.activeFontDesignMaterialId ?? material.id,
      );
    });
    await _addToList('fontDesignMaterials', material.toJson());
    if (shouldActivate) {
      await _setField('activeFontDesignMaterialId', material.id);
    }
  }

  Future<void> _editFontDesignMaterial(FontDesignMaterial material) async {
    final result = await showAppDialog<_FontDesignEditResult>(
      context: context,
      builder: (context) => _FontDesignMaterialDialog(
        initialDesign: material.design,
        isEdit: true,
      ),
    );
    if (result == null) return;
    if (result.isDelete) {
      await _deleteFontDesignMaterial(material);
      return;
    }
    if (result.design == material.design) return;

    final updated = FontDesignMaterial(id: material.id, design: result.design);
    setState(() {
      _user = _user.copyWith(
        fontDesignMaterials: [
          for (final m in _user.fontDesignMaterials)
            if (m.id == material.id) updated else m,
        ],
      );
    });
    await _removeFromList('fontDesignMaterials', material.toJson());
    await _addToList('fontDesignMaterials', updated.toJson());
  }

  Future<void> _deleteFontDesignMaterial(FontDesignMaterial material) async {
    final remaining = _user.fontDesignMaterials
        .where((m) => m.id != material.id)
        .toList();
    final wasActive = _user.activeFontDesignMaterialId == material.id;
    final nextActiveId = wasActive
        ? (remaining.isEmpty ? null : remaining.first.id)
        : _user.activeFontDesignMaterialId;
    setState(() {
      _user = _user.copyWith(
        fontDesignMaterials: remaining,
        activeFontDesignMaterialId: nextActiveId,
      );
    });
    await _removeFromList('fontDesignMaterials', material.toJson());
    if (wasActive) {
      await _setField('activeFontDesignMaterialId', nextActiveId);
    }
  }

  Future<void> _addSnsLink() async {
    if (_user.snsLinks.length >= _user.maxSnsLinks) return;
    final result = await showAppDialog<_EditResult>(
      context: context,
      builder: (context) => const _SnsLinkDialog(),
    );
    final url = result?.text?.trim();
    if (url == null || url.isEmpty) return;

    final link = SnsLink(id: _newLocalId(), url: url);
    setState(() {
      _user = _user.copyWith(snsLinks: [..._user.snsLinks, link]);
    });
    await _addToList('snsLinks', link.toJson());
  }

  Future<void> _editSnsLink(SnsLink link) async {
    final result = await showAppDialog<_EditResult>(
      context: context,
      builder: (context) => _SnsLinkDialog(initialText: link.url),
    );
    if (result == null) return;
    if (result.isDelete) {
      await _deleteSnsLink(link);
      return;
    }

    final url = result.text?.trim();
    if (url == null || url.isEmpty || url == link.url) return;

    final updated = SnsLink(id: link.id, url: url);
    setState(() {
      _user = _user.copyWith(
        snsLinks: [
          for (final s in _user.snsLinks)
            if (s.id == link.id) updated else s,
        ],
      );
    });
    try {
      await _repository.updateSnsLink(_user.userId, updated);
    } catch (e) {
      _showError('${ref.read(appStringsProvider).profileSaveError}: $e');
    }
  }

  Future<void> _deleteSnsLink(SnsLink link) async {
    final remaining = _user.snsLinks.where((s) => s.id != link.id).toList();
    setState(() {
      _user = _user.copyWith(snsLinks: remaining);
    });
    await _removeFromList('snsLinks', link.toJson());
    // カードに掲載中だったURLが削除された場合、そのカード側の参照も外す。
    for (final card in _user.profileCards) {
      if (!card.snsLinkIds.contains(link.id)) continue;
      final updatedCard = card.copyWith(
        snsLinkIds: card.snsLinkIds.where((id) => id != link.id).toList(),
      );
      setState(() {
        _user = _user.copyWith(
          profileCards: [
            for (final c in _user.profileCards)
              if (c.id == card.id) updatedCard else c,
          ],
        );
      });
      await _saveCardToServer(updatedCard);
    }
  }

  /// 蔵の誕生日を登録・変更・削除する（2026-10-23追加、1件だけ）。削除した時は、
  /// 全カードの「誕生日を載せる」設定も外す。
  Future<void> _editBirthday() async {
    final result = await showAppDialog<_BirthdayEdit>(
      context: context,
      builder: (context) => _BirthdayDialog(initial: _user.birthday),
    );
    if (result == null) return;
    try {
      if (result.birthday == null) {
        setState(() => _user = _user.copyWith(clearBirthday: true));
        await _repository.setBirthday(_user.userId, null);
        for (final card in _user.profileCards) {
          if (!card.showBirthday) continue;
          final updatedCard = card.copyWith(showBirthday: false);
          setState(() {
            _user = _user.copyWith(
              profileCards: [
                for (final c in _user.profileCards)
                  if (c.id == card.id) updatedCard else c,
              ],
            );
          });
          await _saveCardToServer(updatedCard);
        }
      } else {
        setState(() => _user = _user.copyWith(birthday: result.birthday));
        await _repository.setBirthday(_user.userId, result.birthday!.toJson());
      }
    } catch (e) {
      _showError('${ref.read(appStringsProvider).profileSaveError}: $e');
    }
  }

  Future<void> _saveCard(ProfileCard card, {required bool isNew}) async {
    if (isNew) {
      setState(() {
        _user = _user.copyWith(profileCards: [..._user.profileCards, card]);
      });
    } else {
      setState(() {
        _user = _user.copyWith(
          profileCards: [
            for (final c in _user.profileCards)
              if (c.id == card.id) card else c,
          ],
        );
      });
    }
    await _saveCardToServer(card);
  }

  /// [UserRepository.saveProfileCard]はFirestoreのトランザクションでidを
  /// キーに置き換え/追加する為、新規作成・既存編集どちらも同じ呼び出しで
  /// 済む（以前は編集時だけ「削除→追加」の2手順が必要で、これが非原子的な
  /// ことに起因する重複作成バグの原因になっていた）。
  Future<void> _saveCardToServer(ProfileCard card) async {
    try {
      await _repository.saveProfileCard(_user.userId, card);
    } catch (e) {
      _showError('${ref.read(appStringsProvider).profileSaveError}: $e');
    }
  }

  Future<void> _deleteCard(ProfileCard card) async {
    final wasActive = _user.activeProfileCardId == card.id;
    final remaining = _user.profileCards.where((c) => c.id != card.id).toList();
    setState(() {
      _user = _user.copyWith(
        profileCards: remaining,
        clearActiveProfileCardId: wasActive,
      );
    });
    try {
      await _repository.deleteProfileCard(_user.userId, card.id);
    } catch (e) {
      _showError('${ref.read(appStringsProvider).profileSaveError}: $e');
    }
  }

  /// 工房のカードをドラッグで並べ替えた時（2026-10-11追加）。他の操作と同じく
  /// 先にローカルへ反映（楽観的更新）してからサーバーへ保存する。
  Future<void> _reorderCards(List<String> orderedIds) async {
    setState(() {
      _user = _user.copyWith(
        profileCards: reorderProfileCardsById(_user.profileCards, orderedIds),
      );
    });
    try {
      await _repository.reorderProfileCards(_user.userId, orderedIds);
    } catch (e) {
      _showError('${ref.read(appStringsProvider).profileSaveError}: $e');
    }
  }

  Future<void> _setActiveCard(String cardId) async {
    setState(() {
      _user = _user.copyWith(activeProfileCardId: cardId);
    });
    await _setField('activeProfileCardId', cardId);
  }

  /// カードをタップした位置からズームインさせる形でカード編集画面を開く。
  /// Heroタグはカードの中身ではなく枠の位置（[index]）に紐づけている。
  /// 空き枠→作成後は同じ枠が実カードに置き換わるだけで、開いている最中の
  /// このルート自体は同一タグのHeroを使い続けるため問題ない。
  Future<void> _openCardZoom(
    int index,
    ProfileCard? existing,
    Rect origin,
  ) async {
    if (_cardZoomOpening) return;
    _cardZoomOpening = true;
    final strings = ref.read(appStringsProvider);
    final vocab = ref.read(vocabularyProvider);
    _openingCardIndex.value = index;
    final editorKey = GlobalKey<_CardZoomEditorState>();
    try {
      final route = AppPageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: true,
        // カード名入力欄は常にこのバリアの上に表示される（下記
        // _CardZoomEditorのTextField参照）。バリアの不透明度が低いと、下に
        // 見えているページの背景色（ライト/ダークモードで大きく変わる）が
        // 透けて背景の明るさが安定せず、固定色の文字が片方のモードで見えなく
        // なっていた（2026-07-29修正）。不透明度を上げて背景を常に暗く保つ
        // ことで、白文字をライト/ダーク両方で安定して読める状態にした。
        barrierColor: Colors.black87,
        // 一覧のカードが編集画面のカードの位置へ飛んでいく（[_CardZoomEditor]
        // の`originRect`）。ページ全体はフェードさせず（カードが最初から見える
        // ように）、バリアの暗転はルート標準、カード以外はエディタ側で後から出す。
        transitionDuration: const Duration(milliseconds: 450),
        reverseTransitionDuration: const Duration(milliseconds: 350),
        transitionsBuilder: (_, animation, secondaryAnimation, child) => child,
        pageBuilder: (routeContext, animation, secondaryAnimation) =>
            _SwipeDownToDismiss(
              // 位置調整中は画像のドラッグ操作と区別出来ないため効かせない。
              enabled: () => true,
              onDismiss: () {
                editorKey.currentState?.confirmNameBeforeClose();
                Navigator.of(routeContext).maybePop();
              },
              child: Center(
                // このルートは`opaque: false`のポップアップ的な表示の為、下の
                // ページのScaffoldが提供するMaterial祖先を引き継が無い。カード名の
                // `TextField`は開いた瞬間から常に表示される為、Material祖先が無いと
                // "No Material widget found"で即座にクラッシュしていた。
                // MaterialType.transparencyで見た目（半透明の背景）を変えずに
                // Material祖先だけを補う。
                child: Material(
                  type: MaterialType.transparency,
                  child: _CardZoomEditor(
                    key: editorKey,
                    originRect: origin,
                    user: _user,
                    strings: strings,
                    vocab: vocab,
                    initialCard: existing,
                    onCreate: (card) => _saveCard(card, isNew: true),
                    onUpdate: (card) => _saveCard(card, isNew: false),
                    onDelete: _deleteCard,
                    onFocalConfirmed: () =>
                        _repository.refreshInviteLink(_user.userId),
                  ),
                ),
              ),
            ),
      );
      await Navigator.of(context).push(route);
      // pushのFutureは閉じた瞬間（pop）に完了し、戻る動きはまだ続いている。
      // 一覧側のカードは、戻りきってから出す。
      await route.completed;
    } finally {
      if (mounted) _openingCardIndex.value = null;
      _cardZoomOpening = false;
    }
  }

  List<_ProfileCategory> _categories(Vocabulary vocab) => [
    _ProfileCategory(
      section: _ProfileSection.kura,
      icon: Icons.inventory_2_outlined,
      title: vocab.profileStorage,
    ),
    _ProfileCategory(
      section: _ProfileSection.koubou,
      icon: Icons.checkroom_outlined,
      title: vocab.profileCreator,
    ),
    _ProfileCategory(
      section: _ProfileSection.enmusubi,
      icon: Icons.handshake_outlined,
      title: vocab.friendConnect,
    ),
  ];

  Widget _buildContent(
    _ProfileSection section,
    Strings strings,
    Vocabulary vocab,
  ) {
    switch (section) {
      case _ProfileSection.kura:
        return _KuraView(
          user: _user,
          strings: strings,
          vocab: vocab,
          uploadingIcon: _uploadingIcon,
          uploadingBackground: _uploadingBackground,
          onAddIcon: _pickAndUploadIcon,
          onDeleteIcon: _deleteIcon,
          onAddBackground: _pickAndUploadBackground,
          onDeleteBackground: _deleteBackground,
          onAddNickname: _addNickname,
          onEditNickname: _editNickname,
          onAddStatusMessage: _addStatusMessage,
          onEditStatusMessage: _editStatusMessage,
          onAddSnsLink: _addSnsLink,
          onEditSnsLink: _editSnsLink,
          onEditBirthday: _editBirthday,
          onAddFontDesign: _addFontDesignMaterial,
          onEditFontDesign: _editFontDesignMaterial,
        );
      case _ProfileSection.koubou:
        return _WorkshopView(
          user: _user,
          strings: strings,
          vocab: vocab,
          onTapSlot: _openCardZoom,
          onSetActive: _setActiveCard,
          onReorder: _reorderCards,
          openingIndex: _openingCardIndex,
        );
      case _ProfileSection.enmusubi:
        return EnmusubiPage(currentUser: _user);
    }
  }

  /// 戻る・進む（`BackStackController`）の履歴に記録する現在位置
  /// （2026-10-06追加）。身だしなみタブ内のカテゴリ（セクション）移動。
  /// `null`（一覧）も有効な位置の為、1要素のレコードで包む。
  @override
  Widget build(BuildContext context) {
    // メッセージ画面の自分のプロフィールカードから、仕立てを開く依頼（2026-10-31）。
    ref.listen<int>(openWorkshopRequestProvider, (previous, next) {
      if (next != previous) {
        setState(() => _selectedSection = _ProfileSection.koubou);
      }
    });
    return NavHistoryBackEntry<(_ProfileSection?,)>(
      scope: BackScope.profile,
      location: (_selectedSection,),
      onRestore: (location) => setState(() => _selectedSection = location.$1),
      child: _buildTabBody(context),
    );
  }

  /// 使い方ガイドの今の手順が蔵・仕立ての説明なら、対応するセクション。
  _ProfileSection? _tutorialSection() {
    final step = ref.watch(tutorialControllerProvider)?.step;
    return switch (step?.targetId) {
      TutorialTargetIds.profileKura => _ProfileSection.kura,
      TutorialTargetIds.profileKoubou => _ProfileSection.koubou,
      _ => null,
    };
  }

  Widget _buildTabBody(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final vocab = ref.watch(vocabularyProvider);
    final categories = _categories(vocab);
    final isWide = MediaQuery.sizeOf(context).width >= _kProfileSplitBreakpoint;

    if (isWide) {
      // 使い方ガイドが蔵・仕立てを説明している間は、その項目を自動で選び、右側に
      // 中身が見えるようにする（2026-10-17追加）。
      final selected =
          _findCategory(categories, _tutorialSection() ?? _selectedSection) ??
          categories.first;
      return Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: categorySidebarWidth(
                context,
                style: ref.watch(appUiStyleProvider),
                size: ref.watch(appTextSizeProvider),
                scale: ref.watch(animatedTextScaleProvider),
                ring: ref.watch(navBandMergedProvider),
                titles: [for (final c in categories) c.title],
              ),
              // 左の項目一覧には、滲みを付けない（2026-12-08、ユーザー指示）。
              child: WithoutEdgeFade(
                child: _ProfileCategoryList(
                  categories: categories,
                  selectedSection: selected.section,
                  onSelect: (category) =>
                      setState(() => _selectedSection = category.section),
                ),
              ),
            ),
            // 囲みの大きなブロックの右端が区切り線に重ならないよう、語らい一覧と同じ幅の
            // 余白を、線の左右に取る（2026-11-26、ユーザー指示）。
            ref.watch(navBandMergedProvider)
                ? const SizedBox(
                    width: kIconSplitHandleWidth,
                    child: Center(child: VerticalDivider(width: 1)),
                  )
                : const VerticalDivider(width: 1),
            Expanded(child: _buildContent(selected.section, strings, vocab)),
          ],
        ),
      );
    }

    final selected = _findCategory(categories, _selectedSection);
    // 狭い画面での上端位置は設定タブ（settings_tab.dartの`_SettingsTabState`）
    // と揃える（Align+ConstrainedBox(maxWidth:480)+Padding(top:56)）。
    // カテゴリ一覧⇔詳細の切り替えは設定タブと同じ`SlideDrilldown`で、
    // 指追従の右スワイプで戻る／画面右外からのスライドインを付ける
    // （2026-08-10にAnimatedSwitcher+ポップ演出として追加、2026-09-12に
    // インタラクティブなスライドへ変更）。
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SlideDrilldown(
          topInset: kDrilldownTopInset,
          // カテゴリ一覧はスクロールしないので、外側の余白をそのまま取る。
          master: Padding(
            padding: const EdgeInsets.only(top: kDrilldownTopInset),
            child: HomeTabSwipe(
              child: _ProfileCategoryList(
                key: const ValueKey('profile-categories'),
                categories: categories,
                selectedSection: null,
                onSelect: (category) =>
                    setState(() => _selectedSection = category.section),
                large: true,
              ),
            ),
          ),
          detail: selected == null
              ? null
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildContent(selected.section, strings, vocab),
                    ),
                  ],
                ),
          detailKey: selected?.section,
          onBack: () => setState(() => _selectedSection = null),
          // 左スワイプは、指に追従して、右隣のメニューチップのタブへ移る（2026-12-10）。
          swipeToNextTab: true,
        ),
      ),
    );
  }
}

/// 身だしなみの最上位カテゴリ1つ分（蔵／工房／縁結び）。
class _ProfileCategory {
  const _ProfileCategory({
    required this.section,
    required this.icon,
    required this.title,
  });

  final _ProfileSection section;
  final IconData icon;
  final String title;
}

_ProfileCategory? _findCategory(
  List<_ProfileCategory> categories,
  _ProfileSection? section,
) {
  if (section == null) return null;
  for (final category in categories) {
    if (category.section == section) return category;
  }
  return null;
}

/// カテゴリ一覧（サイドバー、又は狭い画面での一覧画面）。設定タブの
/// `_CategoryList`/`_FolderTile`と同じ見た目にしている。
/// ガイドで案内するカテゴリの目印id。
String? _tutorialIdOf(_ProfileCategory category) => switch (category.section) {
  _ProfileSection.kura => TutorialTargetIds.profileKura,
  _ProfileSection.koubou => TutorialTargetIds.profileKoubou,
  _ProfileSection.enmusubi => TutorialTargetIds.profileEnmusubi,
};

/// ガイドの目印を項目の外側に付ける。内側に付けると、選択の動きで重ねる2枚の
/// 描き分けにより、目印が二重になるか、選択中の項目から消える。
Widget _tutorialTargeted(_ProfileCategory category, Widget tile) {
  final id = _tutorialIdOf(category);
  return id == null ? tile : TutorialTarget(id: id, child: tile);
}

class _ProfileCategoryList extends ConsumerWidget {
  const _ProfileCategoryList({
    required this.categories,
    required this.selectedSection,
    required this.onSelect,
    this.large = false,
    super.key,
  });

  final List<_ProfileCategory> categories;
  final _ProfileSection? selectedSection;
  final ValueChanged<_ProfileCategory> onSelect;

  /// 狭い画面（モバイル）でこの一覧が画面全体を占める時に、行を大きく
  /// 見やすくするか（2026-08-27追加、劇画UIのみ対象。設定タブの
  /// `_CategoryList.large`と同じ役割）。広い画面のサイドバー表示時は
  /// `false`のまま従来通りのサイズを保つ。
  final bool large;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 劇画の個別の箱。囲みの時は、他のデザインと同じ大きな箱にまとめる（2026-11-27）。
    final isGekiga = ref.watch(gekigaBoxedListProvider);
    // 設定タブの`_CategoryList`と同じく、縦になぞって選べる（2026-11-02）。
    final narrow = large;
    final chipLayout = ref.watch(navChipLayoutProvider);
    // 項目一覧の縦の位置（上・中央・下）。狭い画面は専用の設定、広い画面は
    // ナビチップの縦の揃え（`wideAlignment`）へ同期する（2026-11-23）。
    final vertical = narrow
        ? ref.watch(categoryListVerticalProvider)
        : categoryListVerticalFromNavChipAlignment(
            ref.watch(categoryListVerticalWideProvider) ??
                chipLayout.wideAlignment,
          );
    // 横の揃えは狭い画面だけ、ナビチップの横の揃え（左/中央/右）へ同期する
    // （2026-11-23）。広い画面はサイドバー自体に横の揃えという概念が無いため`null`
    // のまま（幅いっぱい・左揃え固定）。
    final horizontal = narrow
        ? ref.watch(categoryListHorizontalProvider) ?? chipLayout.alignment
        : null;
    final tileHorizontal = horizontal ?? NavChipAlignment.start;
    return SlideSelectList(
      itemCount: categories.length,
      onSlide: narrow ? null : (i) => onSelect(categories[i]),
      onSlideEnd: narrow ? (i) => onSelect(categories[i]) : null,
      builder: (context, keyFor, slidingIndex) {
        bool isSelected(int i) => narrow
            ? i == slidingIndex
            : categories[i].section == selectedSection;
        if (isGekiga) {
          return alignCategoryList(
            vertical: vertical,
            horizontal: horizontal,
            // スクロールは2026-11-23にNeverScrollableScrollPhysicsで止めた為、
            // SingleChildScrollViewの代わりにPaddingで足りる（内容量どおりに
            // 縮むので、alignCategoryListのAlignで上下左右へ動かせる）。
            LiquidTileGroup(
              itemCount: categories.length,
              selectedIndex: [
                for (var i = 0; i < categories.length; i++)
                  if (isSelected(i)) i,
              ].firstOrNull,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: GekigaJointedTileList(
                  uniform: true,
                  horizontal: tileHorizontal,
                  seeds: [
                    for (final category in categories) category.title.hashCode,
                  ],
                  selectedFlags: [
                    for (var i = 0; i < categories.length; i++) isSelected(i),
                  ],
                  children: [
                    for (var i = 0; i < categories.length; i++)
                      KeyedSubtree(
                        key: keyFor(i),
                        child: _tutorialTargeted(
                          categories[i],
                          LiquidTile(
                            index: i,
                            builder: (context, sel) => _ProfileCategoryTile(
                              icon: categories[i].icon,
                              title: categories[i].title,
                              selected: sel,
                              large: large,
                              horizontal: tileHorizontal,
                              onTap: () => onSelect(categories[i]),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }
        final selectedTile = [
          for (var i = 0; i < categories.length; i++)
            if (isSelected(i)) i,
        ].firstOrNull;
        return alignCategoryList(
          vertical: vertical,
          horizontal: horizontal,
          // 選択色は、水が流れ込むように移す（2026-11-26）。
          LiquidTileGroup(
            itemCount: categories.length,
            selectedIndex: selectedTile,
            ringRadius: kRingListOutlineRadius,
            child: Padding(
              // 全ての項目を、一番大きい項目の幅と高さに揃える（2026-12-10）。囲みの時も、
              // 親の幅いっぱいに広げず、揃えた幅にする。`ListTile`の固有幅は余白を数えない為、
              // 以前の`blockFitWidth`と同じ余裕を足す。
              padding: ringListPadding(
                ref.watch(navBandMergedProvider),
                bottom: 8,
              ),
              child: UniformBlockColumn(
                extraWidth: 32,
                children: [
                  for (var i = 0; i < categories.length; i++)
                    KeyedSubtree(
                      key: keyFor(i),
                      child: _tutorialTargeted(
                        categories[i],
                        LiquidTile(
                          index: i,
                          builder: (context, sel) => _ProfileCategoryTile(
                            icon: categories[i].icon,
                            title: categories[i].title,
                            selected: sel,
                            horizontal: tileHorizontal,
                            onTap: () => onSelect(categories[i]),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProfileCategoryTile extends ConsumerWidget {
  const _ProfileCategoryTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.selected = false,
    this.large = false,
    this.horizontal = NavChipAlignment.start,
  });

  final IconData icon;
  final String title;
  final bool selected;
  final VoidCallback onTap;

  /// 狭い画面でこの一覧が画面全体を占める時に行を大きくするか
  /// （2026-08-27追加、劇画UIのみ対象。[_ProfileCategoryList.large]参照）。
  final bool large;

  /// 項目一覧の横の揃え（2026-11-23追加）。版画スタイルのタイルの箱を
  /// 左・中央・右のどこへ寄せるか（[blockFitWidth]参照）。
  final NavChipAlignment horizontal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final uiStyle = ref.watch(appUiStyleProvider);
    final isGekiga = uiStyle == AppUiStyle.gekiga;
    final isGlass = uiStyle == AppUiStyle.glass;

    if (isGekiga) {
      // 外枠は呼び出し側（`_ProfileCategoryList`の`GekigaJointedTileList`）が
      // まとめて描くため、ここでは内容だけを返す（2026-08-04変更）。
      return GekigaTileContent(
        selected: selected,
        leading: Icon(icon, size: large ? 32 : null),
        title: Text(title),
        contentPadding: large
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 26)
            : null,
        titleFontSize: large ? 20 : null,
        onTap: onTap,
      );
    }

    if (isGlass) {
      // 選択・非選択で文字色は変えない（背景の塗りだけで選択状態を表す）。
      final foreground = selected
          ? colorScheme.onPrimary
          : colorScheme.onSurfaceVariant;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: blockFitWidth(
          horizontal: horizontal,
          GlassSurface(
            borderRadius: BorderRadius.circular(12),
            accentColorOverride: selected ? colorScheme.primary : null,
            child: Material(
              color: selected
                  ? colorScheme.primary.withValues(alpha: 0.45)
                  : Colors.transparent,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                selected: selected,
                selectedColor: foreground,
                iconColor: foreground,
                textColor: foreground,
                leading: Icon(icon),
                title: Text(title),
                onTap: onTap,
              ),
            ),
          ),
        ),
      );
    }

    final foreground = selected
        ? colorScheme.onPrimary
        : colorScheme.onSurfaceVariant;
    if (uiStyle.isBoxed) {
      // 版画: 設定の項目（`SettingsTile`）と同じ、太枠と硬い影の箱。選択中はアクセントで塗る。
      final fg = selected ? colorScheme.onPrimary : colorScheme.onSurface;
      return Padding(
        padding: const EdgeInsets.fromLTRB(2, 4, 6, 8),
        child: blockFitWidth(
          horizontal: horizontal,
          blockMaterialBox(
            context,
            color: selected
                ? colorScheme.primary
                : (Theme.of(context).brightness == Brightness.light
                      ? Colors.white
                      : colorScheme.surface),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              iconColor: fg,
              textColor: fg,
              leading: Icon(icon),
              title: Text(title),
              onTap: onTap,
            ),
          ),
        ),
      );
    }
    if (uiStyle == AppUiStyle.kinari) {
      // 紙肌: 選択中は浮いた面、他はへこんだ面（2026-11-27）。
      final fg = selected
          ? colorScheme.onPrimary
          : colorScheme.onSurfaceVariant;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: blockFitWidth(
          horizontal: horizontal,
          KinariTileFrame(
            selected: selected,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              iconColor: fg,
              textColor: fg,
              leading: Icon(icon),
              title: Text(title),
              onTap: onTap,
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: blockFitWidth(
        horizontal: horizontal,
        ListTile(
          shape: appShape(
            context,
            12,
            side: RingListScope.styleOf(context) == null
                ? BorderSide(color: colorScheme.primary)
                : BorderSide.none,
          ),
          tileColor: colorScheme.surface,
          selectedTileColor: colorScheme.primary,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          selected: selected,
          selectedColor: colorScheme.onPrimary,
          iconColor: foreground,
          textColor: foreground,
          leading: Icon(icon),
          title: Text(title),
          onTap: onTap,
        ),
      ),
    );
  }
}

/// 蔵タブ: プレビュー＋アイコン・背景画像・ニックネーム・ステメの登録セクション。
class _KuraView extends StatelessWidget {
  const _KuraView({
    required this.user,
    required this.strings,
    required this.vocab,
    required this.uploadingIcon,
    required this.uploadingBackground,
    required this.onAddIcon,
    required this.onDeleteIcon,
    required this.onAddBackground,
    required this.onDeleteBackground,
    required this.onAddNickname,
    required this.onEditNickname,
    required this.onAddStatusMessage,
    required this.onEditStatusMessage,
    required this.onAddSnsLink,
    required this.onEditSnsLink,
    required this.onEditBirthday,
    required this.onAddFontDesign,
    required this.onEditFontDesign,
  });

  final AppUser user;
  final Strings strings;
  final Vocabulary vocab;
  final bool uploadingIcon;
  final bool uploadingBackground;
  final VoidCallback onAddIcon;
  final ValueChanged<ProfileMaterial> onDeleteIcon;
  final VoidCallback onAddBackground;
  final ValueChanged<ProfileMaterial> onDeleteBackground;
  final VoidCallback onAddNickname;
  final ValueChanged<Nickname> onEditNickname;
  final VoidCallback onAddStatusMessage;
  final ValueChanged<StatusMessage> onEditStatusMessage;
  final VoidCallback onAddSnsLink;
  final ValueChanged<SnsLink> onEditSnsLink;
  final VoidCallback onEditBirthday;
  final VoidCallback onAddFontDesign;
  final ValueChanged<FontDesignMaterial> onEditFontDesign;

  @override
  Widget build(BuildContext context) {
    return ListView(
      // 別のカテゴリへ移って戻っても、スクロール位置を保つ。
      key: const PageStorageKey<String>('profile-kura'),
      padding: withTopInset(context, const EdgeInsets.all(16)),
      children: [
        _MaterialSection(
          title: strings.profileIconSection,
          count: user.icons.length,
          max: kMaxIcons,
          uploading: uploadingIcon,
          onAdd: onAddIcon,
          children: [
            for (final icon in user.icons)
              _CircleMaterialThumb(
                url: icon.url,
                onDelete: () => onDeleteIcon(icon),
              ),
          ],
        ),
        const SizedBox(height: 24),
        _MaterialSection(
          title: strings.profileBackgroundSection,
          count: user.backgroundImages.length,
          max: kMaxBackgroundImages,
          uploading: uploadingBackground,
          onAdd: onAddBackground,
          children: [
            for (final bg in user.backgroundImages)
              _RectMaterialThumb(
                url: bg.url,
                onDelete: () => onDeleteBackground(bg),
              ),
          ],
        ),
        const SizedBox(height: 24),
        _NicknameSection(
          strings: strings,
          vocab: vocab,
          nicknames: user.nicknames,
          onAdd: onAddNickname,
          onEdit: onEditNickname,
        ),
        const SizedBox(height: 24),
        _StatusMessageSection(
          strings: strings,
          vocab: vocab,
          messages: user.statusMessages,
          onAdd: onAddStatusMessage,
          onEdit: onEditStatusMessage,
        ),
        const SizedBox(height: 24),
        _SnsLinkSection(
          strings: strings,
          links: user.snsLinks,
          maxLinks: user.maxSnsLinks,
          onAdd: onAddSnsLink,
          onEdit: onEditSnsLink,
        ),
        const SizedBox(height: 24),
        _BirthdaySection(
          strings: strings,
          birthday: user.birthday,
          onEdit: onEditBirthday,
        ),
        const SizedBox(height: 24),
        _FontDesignMaterialSection(
          strings: strings,
          materials: user.fontDesignMaterials,
          onAdd: onAddFontDesign,
          onEdit: onEditFontDesign,
        ),
      ],
    );
  }
}

/// 工房タブ: 蔵の素材を組み合わせた最大[kMaxProfileCards]枚のプロフィールカード。
/// 常に[kMaxProfileCards]枠を表示し、未作成の枠は「+」付きの白紙カードとして
/// 表示する。どの枠をタップしても選択画面（[_ProfileCardEditorDialog]）が開く。
/// 実際のカード数が[kMaxProfileCards]を超えている場合（過去の不具合等による
/// 残留データ）は、超過分を隠さず全て表示する（隠れたまま削除できなくなる
/// ことを防ぐため）。
class _WorkshopView extends StatelessWidget {
  const _WorkshopView({
    required this.user,
    required this.strings,
    required this.vocab,
    required this.onTapSlot,
    required this.onSetActive,
    required this.onReorder,
    required this.openingIndex,
  });

  final AppUser user;
  final Strings strings;
  final Vocabulary vocab;

  /// ドラッグで並べ替えたカードのid順（2026-10-11追加）。
  final void Function(List<String> orderedIds) onReorder;

  /// 枠番号とその枠の現在のカード（未作成ならnull）、カードの画面上の矩形
  /// （編集画面へ飛ぶ出発点）を渡す。
  final void Function(int index, ProfileCard? card, Rect origin) onTapSlot;

  /// 編集画面を開いている枠の番号（一覧側のその枠のカードを隠す）。
  final ValueNotifier<int?> openingIndex;

  /// 縁結びの招待リンク等に適用するカードとして選択する（ラジオボタン）。
  final void Function(String cardId) onSetActive;

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const PageStorageKey<String>('profile-workshop'),
      padding: withTopInset(context, const EdgeInsets.all(16)),
      children: [
        if (user.profileCards.isNotEmpty) ...[
          Text(
            strings.workshopStandardCardHint,
            style: TextStyle(
              fontSize: 13,
              color:
                  gekigaBackgroundInk(context) ??
                  Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
        ],
        // 以前は固定サイズ（160x200）のカードを画面左端に詰めて表示していた為、
        // 広い画面では余白ばかりが目立っていた。3枠固定という前提を活かし、
        // 画面幅いっぱいを3等分してカード自体を大きく表示する（上限は
        // 超ワイド画面でカードが際限なく巨大化しない為の保険程度に留める）。
        // 但しモバイル幅では3等分すると最小幅（160）を下回り、Rowが画面外に
        // はみ出して右端の枠が途切れて見えていた。3等分した幅が最小幅を
        // 下回る場合は1枠ずつ縦に並べ、カード自体を画面幅いっぱいまで
        // 大きく表示する（結果的にズーム編集画面に近い大きさになる）。
        _WorkshopCardLayout(
          user: user,
          strings: strings,
          onReorder: onReorder,
          // 並べ替え中は、会話用のカードの欄を隠す（2026-11-15）。
          belowBuilder: (reordering) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isKiwami(user)) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => showKiwamiOnlyDialog(
                      context,
                      strings,
                      body: strings.kiwamiOnlyProfileLimitBody,
                    ),
                    child: Text(strings.workshopMoreWithKiwami),
                  ),
                ),
              ],
              if (!reordering) ...[
                const Divider(height: 32),
                _WorkshopConversationCardSection(user: user, strings: strings),
              ],
            ],
          ),
          slotBuilder: (context, i, width, height, reorderIndex, dragWrapper) {
            final cards = user.profileCards;
            if (i < cards.length) {
              // 極みが切れて無料の上限を超えたカードは、保存したまま使えない
              // （極みに戻れば復活する、2026-11-14）。
              final locked = i >= user.maxProfileCards;
              final slot = _WorkshopCardSlot(
                index: i,
                card: cards[i],
                user: user,
                strings: strings,
                vocab: vocab,
                width: width,
                height: height,
                isActive: user.activeProfileCardId == cards[i].id,
                onTap: (origin) => locked
                    ? showKiwamiOnlyDialog(
                        context,
                        strings,
                        body: strings.kiwamiOnlyProfileLimitBody,
                      )
                    : onTapSlot(i, cards[i], origin),
                openingIndex: openingIndex,
                onSetActive: () => onSetActive(cards[i].id),
                reorderIndex: reorderIndex,
                dragWrapper: dragWrapper,
              );
              return locked ? Opacity(opacity: 0.45, child: slot) : slot;
            }
            return _WorkshopBlankSlot(
              index: i,
              width: width,
              height: height,
              onTap: (origin) => onTapSlot(i, null, origin),
              openingIndex: openingIndex,
            );
          },
        ),
      ],
    );
  }
}

/// 仕立てのカード一覧の並べ方（2026-11-15）。カードが多い（最大10枚）と、縦一列では
/// スクロールが長く、横一列では1枚が小さくなるため、画面に応じて切り替える。
/// - 狭い画面（[_carouselMaxWidth]未満、縦画面のスマホ）: 横に1枚ずつ切り替える
///   カルーセル。末尾は白紙の1枚（追加）だけ。
/// - 広い画面で1枚200px以上のまま1行に収まる: 従来どおりの横一列（ドラッグで並べ替え）。
/// - 広い画面で収まらない: 2行以上に折り返して並べる。
/// 並べ替えは、カルーセル・折り返しでは「並べ替え」ボタンで小さいカードの縦リストに
/// 切り替えて行う（`ReorderableListView`は1方向のリスト専用のため）。
class _WorkshopCardLayout extends StatefulWidget {
  const _WorkshopCardLayout({
    required this.user,
    required this.strings,
    required this.onReorder,
    required this.slotBuilder,
    required this.belowBuilder,
  });

  final AppUser user;
  final Strings strings;
  final void Function(List<String> orderedIds) onReorder;

  /// カード一覧の下に出す内容。並べ替え中かどうかを渡す。
  final Widget Function(bool reordering) belowBuilder;
  final Widget Function(
    BuildContext context,
    int index,
    double width,
    double height,
    int? reorderIndex,
    Widget Function(Widget handle)? dragWrapper,
  )
  slotBuilder;

  @override
  State<_WorkshopCardLayout> createState() => _WorkshopCardLayoutState();
}

class _WorkshopCardLayoutState extends State<_WorkshopCardLayout> {
  static const _gap = 24.0;
  static const _minCardWidth = 160.0;
  static const _preferredMinWidth = 200.0;
  static const _maxCardWidth = 640.0;
  static const _carouselMaxWidth = 600.0;

  // カルーセルは循環する（2026-11-15）。大きな基準のページから始め、実際の項目は
  // 基準からの差を枚数で割った余りで決める（最後の次は最初、最初の前は最後）。
  // 大きすぎると、全体の長さの小数の誤差を、Flutterのデバッグの検査が例外にする。
  static const _carouselBase = 500;
  final _page = PageController(
    viewportFraction: 0.82,
    initialPage: _carouselBase,
  );
  int _pageIndex = _carouselBase;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _reorder(int oldIndex, int newIndex) {
    final cards = widget.user.profileCards;
    // 白紙枠はドラッグ元にも落とし先にもならない。
    if (oldIndex >= cards.length) return;
    final target = newIndex.clamp(0, cards.length - 1);
    if (target == oldIndex) return;
    final ids = [for (final c in cards) c.id];
    ids.insert(target, ids.removeAt(oldIndex));
    widget.onReorder(ids);
  }

  /// カルーセルの枚数（カード＋白紙の1枚）。
  int get _carouselCount {
    final user = widget.user;
    final cards = user.profileCards;
    final slotCount = max(user.maxProfileCards, cards.length);
    return cards.length < slotCount ? cards.length + 1 : cards.length;
  }

  /// いま表示中のカードを、[delta]（-1=前へ、1=次へ）だけ動かす。カルーセルは動いたカードを
  /// 追いかける（2026-11-15）。
  void _moveCurrent(int delta) {
    final cards = widget.user.profileCards;
    final count = cards.length;
    final total = _carouselCount;
    final from = ((_pageIndex - _carouselBase) % total + total) % total;
    final to = from + delta;
    if (from >= count || to < 0 || to >= count) return;
    final ids = [for (final c in cards) c.id];
    ids.insert(to, ids.removeAt(from));
    widget.onReorder(ids);
    _page.animateToPage(
      _pageIndex + delta,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Widget _carousel(BuildContext context, double maxWidth) {
    final user = widget.user;
    final cards = user.profileCards;
    // カード＋白紙の1枚（追加用）。
    final count = _carouselCount;
    final cardWidth = (maxWidth * 0.82 - 16).clamp(
      _minCardWidth,
      _maxCardWidth,
    );
    final cardHeight = cardWidth * 1.25;
    int itemOf(int page) => ((page - _carouselBase) % count + count) % count;
    final index = itemOf(_pageIndex);
    return Column(
      children: [
        SizedBox(
          height: cardHeight + 6 + 34,
          child: count <= 1
              // 1枚だけの時は切り替え・循環しない。
              ? Align(
                  alignment: Alignment.topCenter,
                  child: widget.slotBuilder(
                    context,
                    0,
                    cardWidth,
                    cardHeight,
                    null,
                    null,
                  ),
                )
              : PageView.builder(
                  controller: _page,
                  itemCount: _carouselBase * 2,
                  onPageChanged: (i) => setState(() => _pageIndex = i),
                  itemBuilder: (context, i) => Align(
                    alignment: Alignment.topCenter,
                    child: widget.slotBuilder(
                      context,
                      itemOf(i),
                      cardWidth,
                      cardHeight,
                      null,
                      null,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 8),
        // 位置表示（ページ送りの矢印は付けない。スワイプで切り替える）。
        Text(
          '${index + 1} / $count',
          style: TextStyle(
            fontSize: 12,
            color:
                gekigaBackgroundInk(context) ??
                Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        // 並べ替えは、文字付きのボタンで1つずつ動かす（矢印だけだとページ送りと見分けが
        // つかないため、2026-11-15）。白紙の枠は動かせない。
        if (cards.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: index > 0 && index < cards.length
                      ? () => _moveCurrent(-1)
                      : null,
                  icon: const Icon(Icons.west, size: 16),
                  label: Text(widget.strings.workshopMoveEarlier),
                ),
                TextButton.icon(
                  onPressed: index < cards.length - 1
                      ? () => _moveCurrent(1)
                      : null,
                  icon: const Icon(Icons.east, size: 16),
                  label: Text(widget.strings.workshopMoveLater),
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_buildArea(context), widget.belowBuilder(false)],
    );
  }

  Widget _buildArea(BuildContext context) {
    final user = widget.user;
    final cards = user.profileCards;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        // 通常は常に[kMaxProfileCards]枠だが、過去の不具合等で配列がそれを超えて残って
        // いる場合も、全てのカードを必ず表示・削除出来るよう枠数を広げる。
        final slotCount = max(user.maxProfileCards, cards.length);
        if (maxWidth < _carouselMaxWidth) return _carousel(context, maxWidth);

        final oneRowWidth = (maxWidth - _gap * (slotCount - 1)) / slotCount;
        if (oneRowWidth >= _preferredMinWidth) {
          // 従来どおりの横一列（ドラッグで並べ替え）。
          final cardWidth = oneRowWidth.clamp(_minCardWidth, _maxCardWidth);
          final cardHeight = cardWidth * 1.25;
          final canReorder = cards.length > 1;
          return SizedBox(
            height: cardHeight + 6 + 34,
            child: ReorderableListView(
              scrollDirection: Axis.horizontal,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              padding: EdgeInsets.zero,
              proxyDecorator: (child, index, animation) =>
                  _cardDragProxy(context, child, animation),
              onReorderItem: _reorder,
              children: [
                for (var i = 0; i < slotCount; i++)
                  Padding(
                    key: ValueKey(
                      i < cards.length ? 'card-${cards[i].id}' : 'blank-$i',
                    ),
                    padding: i == slotCount - 1
                        ? EdgeInsets.zero
                        : const EdgeInsets.only(right: _gap),
                    child: widget.slotBuilder(
                      context,
                      i,
                      cardWidth,
                      cardHeight,
                      canReorder && i < cards.length ? i : null,
                      null,
                    ),
                  ),
              ],
            ),
          );
        }

        // 収まらない時は折り返す。行数を先に決め、各行の枚数を揃える（10枚→5枚×2行）。
        final maxCols = max(
          1,
          ((maxWidth + _gap) / (_preferredMinWidth + _gap)).floor(),
        );
        final rows = (slotCount / maxCols).ceil();
        final cols = (slotCount / rows).ceil();
        final cardWidth = ((maxWidth - _gap * (cols - 1)) / cols).clamp(
          _minCardWidth,
          _maxCardWidth,
        );
        final cardHeight = cardWidth * 1.25;
        final canReorder = cards.length > 1;
        // 並べ替え用のボタンは無く、各カードの左上のハンドルをつかんで、入れ替えたいカードの上へ
        // ドラッグする（2026-11-15）。
        Widget cell(int i) {
          final isCard = i < cards.length;
          Widget child(Widget Function(Widget handle)? wrapper) => widget
              .slotBuilder(context, i, cardWidth, cardHeight, null, wrapper);
          final slot = SizedBox(
            width: cardWidth,
            height: cardHeight + 6 + 34,
            child: child(
              canReorder && isCard
                  ? (handle) => Draggable<int>(
                      data: i,
                      feedback: Material(
                        type: MaterialType.transparency,
                        child: HeroMode(
                          enabled: false,
                          child: Opacity(
                            opacity: 0.85,
                            child: SizedBox(
                              width: cardWidth,
                              height: cardHeight + 6 + 34,
                              child: child(null),
                            ),
                          ),
                        ),
                      ),
                      child: MouseRegion(
                        cursor: SystemMouseCursors.grab,
                        child: handle,
                      ),
                    )
                  : null,
            ),
          );
          if (!isCard) return slot;
          return DragTarget<int>(
            onWillAcceptWithDetails: (details) => details.data != i,
            onAcceptWithDetails: (details) => _reorder(details.data, i),
            builder: (context, candidates, _) => DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: appBoxDecoration(
                context,
                borderRadius: BorderRadius.circular(16),
                border: candidates.isNotEmpty
                    ? Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 2,
                      )
                    : null,
              ),
              child: slot,
            ),
          );
        }

        return Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [for (var i = 0; i < slotCount; i++) cell(i)],
        );
      },
    );
  }
}

final _dmListProvider = StreamProvider.family<List<DirectMessage>, String>(
  (ref, userId) =>
      ref.watch(directMessageRepositoryProvider).watchDirectMessages(userId),
);

final _groupListProvider = StreamProvider.family<List<Group>, String>(
  (ref, userId) => ref.watch(groupRepositoryProvider).watchGroups(userId),
);

/// 工房内、会話（一対・広場）毎に使うプロフィールカード
/// （`AppUser.conversationProfileCardId`、2026-07-29追加）の一覧・追加UI。
/// 以前は設定＞語らいにあったが、2026-08-02に工房へ移動した。全ての語らいを
/// 並べると標準カードのままの語らいに埋もれてしまうため、既に個別のカードを
/// 設定した語らいだけを表示する。まだ設定していない語らいに新しく設定したい
/// 時は＋ボタンから対象を選ぶ（[_showAddDialog]）。選んだ後は
/// `ConversationProfileCardDialog`（ハンバーガーメニュー・広場の全体設定と
/// 共通）を再利用してカードを選ばせる。標準に戻す（`ProfileCardPicker`で
/// 「標準」を選ぶ）と、この一覧からは自動的に消える。
class _WorkshopConversationCardSection extends ConsumerWidget {
  const _WorkshopConversationCardSection({
    required this.user,
    required this.strings,
  });

  final AppUser user;
  final Strings strings;

  Future<void> _select(
    WidgetRef ref,
    String conversationId,
    String? profileCardId,
  ) {
    return ref
        .read(userRepositoryProvider)
        .setConversationProfileCard(
          userId: user.userId,
          conversationId: conversationId,
          profileCardId: profileCardId,
        );
  }

  Future<void> _showAddDialog(
    BuildContext context,
    WidgetRef ref,
    List<DirectMessage> unassignedDms,
    List<Group> unassignedGroups,
  ) async {
    if (unassignedDms.isEmpty && unassignedGroups.isEmpty) {
      showAutoDismissBanner(
        context,
        message: strings.workshopConversationCardAddEmpty,
      );
      return;
    }

    final selectedIds = await showAppDialog<Set<String>>(
      context: context,
      builder: (context) => _AddConversationCardDialog(
        userId: user.userId,
        unassignedDms: unassignedDms,
        unassignedGroups: unassignedGroups,
      ),
    );
    if (selectedIds == null || selectedIds.isEmpty || !context.mounted) {
      return;
    }

    if (selectedIds.length == 1) {
      await ConversationProfileCardDialog.show(
        context,
        currentUserId: user.userId,
        conversationId: selectedIds.first,
      );
      return;
    }

    // 複数選択時は、既存の1件専用ConversationProfileCardDialogでは対応
    // 出来ない為、ProfileCardPickerだけを載せた軽量ダイアログでカードを
    // 1つ選ばせ、選んだ全ての会話へ一括適用する（2026-08-05追加）。
    final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
    final cardId = await showAppDialog<String?>(
      context: context,
      builder: (context) {
        final title = Text(strings.conversationProfileCardMenuLabel);
        final content = ProfileCardPicker(
          strings: strings,
          cards: user.usableProfileCards,
          selectedCardId: null,
          activeCard: user.activeProfileCard,
          onSelected: (id) => Navigator.of(context).pop(id),
        );
        return isGlass
            ? GlassAlertDialog(title: title, content: content)
            : KeyboardAlertDialog(title: title, content: content);
      },
    );
    if (!context.mounted) return;
    await Future.wait([for (final id in selectedIds) _select(ref, id, cardId)]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dms = ref.watch(_dmListProvider(user.userId)).value;
    final groups = ref.watch(_groupListProvider(user.userId)).value;

    if (dms == null || groups == null) {
      return const SizedBox.shrink();
    }

    // 固定先が標準カードと同じ会話は、標準に追従しているのと同じに見える
    // ため「個別のカード」としては扱わない（2026-10-11、ピッカーで標準と
    // 同じカードを別の行に出さなくしたのに合わせる）。
    bool isAssigned(String conversationId) {
      final id = user.conversationProfileCardId[conversationId];
      return id != null && id != user.activeProfileCardId;
    }

    final assignedDms = dms.where((dm) => isAssigned(dm.dmId)).toList();
    final assignedGroups = groups
        .where((group) => isAssigned(group.groupId))
        .toList();
    final unassignedDms = dms.where((dm) => !isAssigned(dm.dmId)).toList();
    final unassignedGroups = groups
        .where((group) => !isAssigned(group.groupId))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GekigaSectionHeader(strings.settingsProfileCardAssignmentTitle),
        Text(
          strings.settingsProfileCardAssignmentHint,
          style: TextStyle(
            fontSize: 12,
            color:
                gekigaBackgroundInk(context) ??
                Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        if (assignedDms.isEmpty && assignedGroups.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              strings.settingsProfileCardAssignmentEmpty,
              style: TextStyle(
                color:
                    gekigaBackgroundInk(context) ??
                    Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else ...[
          for (final dm in assignedDms)
            _ProfileCardAssignmentRow(
              strings: strings,
              title: watchDmListLabel(ref, dm, user.userId),
              cards: user.usableProfileCards,
              selectedCardId: user.conversationProfileCardId[dm.dmId],
              activeCard: user.activeProfileCard,
              onSelected: (id) => _select(ref, dm.dmId, id),
            ),
          for (final group in assignedGroups)
            _ProfileCardAssignmentRow(
              strings: strings,
              title: group.name,
              cards: user.usableProfileCards,
              selectedCardId: user.conversationProfileCardId[group.groupId],
              activeCard: user.activeProfileCard,
              onSelected: (id) => _select(ref, group.groupId, id),
            ),
        ],
        const SizedBox(height: 8),
        _AddThumbButton(
          enabled: true,
          loading: false,
          onTap: () =>
              _showAddDialog(context, ref, unassignedDms, unassignedGroups),
        ),
      ],
    );
  }
}

/// [_WorkshopConversationCardSection]の「＋」から開く追加先選択ポップアップ。
/// チェックボックスで一対・広場を複数選択出来る（2026-08-05変更。以前は
/// `SimpleDialog`のテキストのみの単一選択で、一対はRhing Seedそのまま表示
/// だった）。一対の行は呼び名（無ければ@Rhing Seed、`talks_tab.dart`の
/// `_buildDmDetailWithRooms`と同じフォールバック順序）、広場の行は
/// `Group.profileCard`のアイコンをそれぞれ左端に表示する。
class _AddConversationCardDialog extends ConsumerStatefulWidget {
  const _AddConversationCardDialog({
    required this.userId,
    required this.unassignedDms,
    required this.unassignedGroups,
  });

  final String userId;
  final List<DirectMessage> unassignedDms;
  final List<Group> unassignedGroups;

  @override
  ConsumerState<_AddConversationCardDialog> createState() =>
      _AddConversationCardDialogState();
}

class _AddConversationCardDialogState
    extends ConsumerState<_AddConversationCardDialog> {
  final _selectedIds = <String>{};
  final _searchController = TextEditingController();
  bool _showGroups = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// 一覧と同じ決め方（呼び名優先。読み込み中・失敗ではSeedへ落とさない、2026-12-10）。
  String _dmTitle(DirectMessage dm) => watchDmListLabel(ref, dm, widget.userId);

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final query = _searchController.text.trim().toLowerCase();
    final filteredDms = widget.unassignedDms
        .where(
          (dm) => query.isEmpty || _dmTitle(dm).toLowerCase().contains(query),
        )
        .toList();
    final filteredGroups = widget.unassignedGroups
        .where((g) => query.isEmpty || g.name.toLowerCase().contains(query))
        .toList();

    final uiStyle = ref.watch(appUiStyleProvider);
    final isGlass = uiStyle == AppUiStyle.glass;
    final isGekiga = uiStyle == AppUiStyle.gekiga;
    final vocab = ref.watch(vocabularyProvider);
    final dmTab = CategoryTab(
      slidable: false,
      label: vocab.dm,
      count: filteredDms.length,
      selected: !_showGroups,
      onTap: () => setState(() => _showGroups = false),
    );
    final groupTab = CategoryTab(
      slidable: false,
      label: vocab.plaza,
      count: filteredGroups.length,
      selected: _showGroups,
      onTap: () => setState(() => _showGroups = true),
    );
    final content = SizedBox(
      width: 360,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            contextMenuBuilder: appTextContextMenu,
            controller: _searchController,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: strings.workshopConversationCardSearchHint,
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(_searchController.clear),
                    ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          // 検索中は一対・広場の垣根なく両方の結果を出すため、切り替えタブは
          // 隠す（語らい一覧の検索と同じ挙動、2026-10-04）。
          if (query.isEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: isGekiga
                  ? GekigaJointedPair(
                      leftSeed: vocab.dm.hashCode,
                      leftSelected: !_showGroups,
                      left: dmTab,
                      rightSeed: vocab.plaza.hashCode,
                      rightSelected: _showGroups,
                      right: groupTab,
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [dmTab, const SizedBox(width: 6), groupTab],
                    ),
            ),
          if (query.isEmpty) const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: ListView(
              shrinkWrap: true,
              children: [
                if (query.isNotEmpty) ...[
                  for (final dm in filteredDms) _buildDmTile(dm),
                  for (final group in filteredGroups) _buildGroupTile(group),
                ] else if (_showGroups)
                  for (final group in filteredGroups) _buildGroupTile(group)
                else
                  for (final dm in filteredDms) _buildDmTile(dm),
              ],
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
        onPressed: _selectedIds.isEmpty
            ? null
            : () => Navigator.of(context).pop(_selectedIds),
        child: Text(strings.add),
      ),
    ];

    return isGlass
        ? GlassAlertDialog(
            title: Text(strings.workshopConversationCardAddDialogTitle),
            content: content,
            actions: actions,
          )
        : KeyboardAlertDialog(
            title: Text(strings.workshopConversationCardAddDialogTitle),
            content: content,
            actions: actions,
          );
  }

  Widget _buildDmTile(DirectMessage dm) {
    final title = _dmTitle(dm);
    final otherUserId = dm.otherUserId(widget.userId);
    final otherUser = ref.watch(watchedUserProvider(otherUserId)).value;
    final iconUrl = otherUser?.effectiveIconFor(dm.dmId)?.url;
    final iconFocal = otherUser?.effectiveIconFocalFor(dm.dmId);
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    return _buildSelectableTile(
      id: dm.dmId,
      avatar: isGlass
          ? GlassAvatar(
              size: 40,
              focal: iconFocal,
              image: iconUrl != null ? cachedNetworkImage(iconUrl) : null,
              fallback: iconUrl != null
                  ? null
                  : Icon(
                      Icons.person,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
            )
          : appCircleAvatar(
              context,
              backgroundImage: iconUrl != null
                  ? cachedNetworkImage(iconUrl)
                  : null,
              backgroundColor: avatarBackdropColor(context, iconFocal),
              foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
              child: iconUrl == null ? const Icon(Icons.person) : null,
            ),
      title: title,
    );
  }

  /// チェックボックス→アイコン→名前（右端まで、入りきらない時のみ省略）の順に並べる行。
  Widget _buildSelectableTile({
    required String id,
    required Widget avatar,
    required String title,
  }) {
    final selected = _selectedIds.contains(id);
    return InkWell(
      onTap: () => setState(() {
        if (selected) {
          _selectedIds.remove(id);
        } else {
          _selectedIds.add(id);
        }
      }),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            // タップは行全体（InkWell）で受ける為、チェックボックス自体は表示専用。
            IgnorePointer(
              child: AppCheckbox(value: selected, onChanged: (_) {}),
            ),
            avatar,
            const SizedBox(width: 12),
            Expanded(
              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupTile(Group group) {
    final iconUrl = group.profileCard?.iconUrl;
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    return _buildSelectableTile(
      id: group.groupId,
      avatar: isGlass
          ? GlassAvatar(
              size: 40,
              image: iconUrl != null ? cachedNetworkImage(iconUrl) : null,
              focal: group.profileCard?.iconFocal,
              fallback: iconUrl != null
                  ? null
                  : Icon(
                      Icons.groups,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
            )
          : FocalCircleAvatar(
              url: iconUrl,
              focal: group.profileCard?.iconFocal,
              foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
              fallback: const Icon(Icons.groups),
            ),
      title: group.name,
    );
  }
}

class _ProfileCardAssignmentRow extends StatelessWidget {
  const _ProfileCardAssignmentRow({
    required this.strings,
    required this.title,
    required this.cards,
    required this.selectedCardId,
    required this.activeCard,
    required this.onSelected,
  });

  final Strings strings;
  final String title;
  final List<ProfileCard> cards;
  final String? selectedCardId;
  final ProfileCard? activeCard;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            truncateName(title, 8),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          ProfileCardPicker(
            strings: strings,
            cards: cards,
            selectedCardId: selectedCardId,
            activeCard: activeCard,
            onSelected: onSelected,
          ),
        ],
      ),
    );
  }
}

class _WorkshopBlankSlot extends ConsumerWidget {
  const _WorkshopBlankSlot({
    required this.index,
    required this.width,
    required this.height,
    required this.onTap,
    required this.openingIndex,
  });

  final int index;
  final double width;
  final double height;
  final void Function(Rect origin) onTap;
  final ValueNotifier<int?> openingIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final uiStyle = ref.watch(appUiStyleProvider);
    final isGlass = uiStyle == AppUiStyle.glass;
    final isGekiga = uiStyle == AppUiStyle.gekiga;
    final icon = Icon(
      Icons.add,
      size: (width * 0.2).clamp(32.0, 64.0),
      color: isGekiga
          ? colorScheme.onSurfaceVariant.withValues(alpha: 0.6)
          : resolveTertiaryTextColor(context, isGlass: isGlass),
    );

    final content = uiStyle == AppUiStyle.kinari
        // 紙肌: 空き枠も、へこんだ箱。
        ? KinariInset(
            color: colorScheme.surface,
            radius: 16,
            child: InkWell(
              customBorder: appInkShape(context, BorderRadius.circular(16)),
              onTap: () => onTap(_originRectOf(context)),
              borderRadius: BorderRadius.circular(16),
              child: Center(child: icon),
            ),
          )
        : uiStyle.isBoxed
        // 版画: 空き枠も、太枠と硬い影の箱（外側の影の分だけ内側へ寄せる）。
        ? Padding(
            padding: const EdgeInsets.fromLTRB(2, 2, 5, 5),
            child: blockMaterialBox(
              context,
              color: Theme.of(context).brightness == Brightness.light
                  ? Colors.white
                  : colorScheme.surface,
              child: InkWell(
                onTap: () => onTap(_originRectOf(context)),
                child: Center(child: icon),
              ),
            ),
          )
        : isGlass
        ? GlassSurface(
            variant: GlassVariant.card,
            borderRadius: BorderRadius.circular(16),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                customBorder: appInkShape(context, BorderRadius.circular(16)),
                onTap: () => onTap(_originRectOf(context)),
                borderRadius: BorderRadius.circular(16),
                child: Center(child: icon),
              ),
            ),
          )
        : Material(
            // 背景の層（粒子）が透けないよう、画面の塗りへ混ぜた不透明色にする。
            color: Color.alphaBlend(
              colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
              Theme.of(context).opaqueScaffoldBackground,
            ),
            shape: appRoundShape(context, BorderRadius.circular(16)),
            child: InkWell(
              customBorder: appInkShape(context, BorderRadius.circular(16)),
              onTap: () => onTap(_originRectOf(context)),
              borderRadius: BorderRadius.circular(16),
              child: DecoratedBox(
                decoration: appBoxDecoration(
                  context,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colorScheme.outlineVariant,
                    width: 1.5,
                    style: BorderStyle.solid,
                  ),
                ),
                child: Center(child: icon),
              ),
            ),
          );

    return _HideWhileOpening(
      notifier: openingIndex,
      index: index,
      child: SizedBox(width: width, height: height, child: content),
    );
  }
}

class _WorkshopCardSlot extends StatelessWidget {
  const _WorkshopCardSlot({
    required this.index,
    required this.card,
    required this.user,
    required this.strings,
    required this.vocab,
    required this.width,
    required this.height,
    required this.isActive,
    required this.onTap,
    required this.onSetActive,
    required this.openingIndex,
    this.reorderIndex,
    this.dragWrapper,
  });

  /// 並べ替えのドラッグハンドルを出す時の、リスト内の位置（nullなら出さない）。
  final int? reorderIndex;

  /// 一覧が`ReorderableListView`でない時（折り返しの一覧）、ハンドルを包んでドラッグできる
  /// ようにする（非nullならハンドルを出す）。
  final Widget Function(Widget handle)? dragWrapper;

  final int index;
  final ProfileCard card;
  final AppUser user;
  final Strings strings;
  final Vocabulary vocab;
  final double width;
  final double height;

  /// このカードが縁結びの招待リンク等に適用中かどうか。
  final bool isActive;

  /// タップ時に、このカードの画面上の矩形（編集画面へ飛ぶ出発点）を渡す。
  final void Function(Rect origin) onTap;
  final VoidCallback onSetActive;

  /// 編集画面を開いている枠の番号（その枠のカードは一覧側で隠す）。
  final ValueNotifier<int?> openingIndex;

  @override
  Widget build(BuildContext context) {
    final icon = _findById(user.icons, card.iconId);
    final background = _findById(user.backgroundImages, card.backgroundImageId);
    final nickname = _findById(user.nicknames, card.nicknameId)?.text;
    final statusMessage = _findById(
      user.statusMessages,
      card.statusMessageId,
    )?.text;
    final selectedSnsLinks = _selectedSnsLinksFor(user, card.snsLinkIds);
    final fontFamily = _findById(
      user.fontDesignMaterials,
      card.fontDesignId,
    )?.design?.fontFamily;

    // 右上バッジの位置合わせにだけ使う（他のサイズ計算はProfileCardView内で
    // 行う。ズーム編集画面[_CardZoomEditor]と全く同じ比率）。
    final padding = (width * 0.08).clamp(12.0, 32.0);
    // ズーム編集画面のカード名表示と同じ比率（幅の6%）で揃える。
    final nameFontSize = (width * 0.06).clamp(16.0, 22.0);

    // カード名がズーム時に取り残されて見えないよう、カード本体とカード名を
    // まとめて1つのHeroにし、一緒に移動・拡大するモーションにする
    // （削除ボタンだけはズーム編集画面側の[Stack]で外側に置き、Heroには含めない）。
    return KeyedSubtree(
      key: ValueKey('profile-card-slot-$index'),
      // Hero飛行中はこのchild（FittedBox以下）がOverlay直下へ一時的に
      // 付け替えられ、外側のScaffold等が持つMaterial祖先から切り離される。
      // 中の`InkWell`がMaterial祖先を必要とする為、飛行中も自前で
      // Material祖先を持たせておく（[_CardZoomEditor]のHeroで同じ理由から
      // 既に対応済みだったが、こちら側は対応漏れがあり、カードをタップして
      // 開く/閉じる瞬間に「No Material widget found」が出ていた。2026-08-05
      // 修正）。
      //
      // Hero飛行はMaterialRectArcTweenで両端の矩形を対角の2頂点それぞれ独立の
      // 円弧で補間する為、飛行の途中で矩形の幅・高さが始点・終点どちらより
      // 一瞬小さくなることがある（単純な直線補間ではない）。カード＋カード名の
      // 固定サイズレイアウトはその一瞬だけ収まりきらずオーバーフロー警告が
      // 出ていた。ClipRectは「はみ出た描画を切り取る」だけでRenderFlex自体が
      // 出す「BOTTOM OVERFLOWED」の警告バナーは吸収出来ないため
      // （[_CardZoomEditor]側と同じ理由）、オーバーフローそのものが起きない
      // FittedBoxに変更した。
      child: Material(
        type: MaterialType.transparency,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _HideWhileOpening(
                notifier: openingIndex,
                index: index,
                child: Builder(
                  builder: (cardContext) => SizedBox(
                    width: width,
                    height: height,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        InkWell(
                          customBorder: appInkShape(
                            context,
                            BorderRadius.circular(16),
                          ),
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => onTap(_originRectOf(cardContext)),
                          child: ProfileCardView(
                            width: width,
                            height: height,
                            icon: icon,
                            background: background,
                            backgroundFocal: card.backgroundFocal,
                            iconFocal: card.iconFocal,
                            layoutPreset: card.layoutPreset,
                            textAlign: card.textAlign,
                            fontColor: card.fontColor,
                            nickname: nickname ?? vocab.nickname,
                            statusMessage: statusMessage,
                            snsLinks: selectedSnsLinks,
                            birthdayLabel: _birthdayLabelFor(
                              context,
                              user,
                              card,
                            ),
                            rhingSeedLabel: card.showRhingSeed
                                ? '@${user.rhingSeed}'
                                : null,
                            borderRadius: BorderRadius.circular(16),
                            fontFamily: fontFamily,
                          ),
                        ),
                        if (reorderIndex != null || dragWrapper != null)
                          Positioned(
                            top: padding * 0.4,
                            left: padding * 0.4,
                            child: () {
                              final handle = Tooltip(
                                message: strings.workshopReorderTooltip,
                                child: const _DragHandleBadge(),
                              );
                              return dragWrapper != null
                                  ? dragWrapper!(handle)
                                  : ReorderableDragStartListener(
                                      index: reorderIndex!,
                                      child: handle,
                                    );
                            }(),
                          ),
                        Positioned(
                          top: padding * 0.4,
                          right: padding * 0.4,
                          child: _ActiveCardBadge(
                            isActive: isActive,
                            onTap: onSetActive,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: width,
                child: Text(
                  card.name,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: nameFontSize,
                    // 以前は黒固定にしていたが、ダークモードで見えなくなって
                    // いた（2026-07-29修正）。色指定なし（テーマの既定色任せ）
                    // に戻すとHero飛行中に既定色の解決結果がずれる問題が
                    // あった為、Theme.of(context)で明示的にライト/ダーク
                    // 双方に追従する色を計算する（ズームイン編集画面側の
                    // TextFieldと同じ理由・同じ対応）。
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 子の上でどこを下にスワイプしても[onDismiss]を呼ぶ（編集画面を閉じる用）。
/// 生のポインタイベント（[Listener]）で見るので、子のボタン・カード・文字欄の
/// 操作とは競合しない。縦方向に[_kSwipeDismissDistance]以上、かつ横より縦の動きが
/// 大きい時だけ反応し、1回のドラッグで1度だけ呼ぶ。
class _SwipeDownToDismiss extends StatefulWidget {
  const _SwipeDownToDismiss({
    required this.child,
    required this.onDismiss,
    required this.enabled,
  });

  final Widget child;
  final VoidCallback onDismiss;
  final bool Function() enabled;

  @override
  State<_SwipeDownToDismiss> createState() => _SwipeDownToDismissState();
}

const _kSwipeDismissDistance = 72.0;

class _SwipeDownToDismissState extends State<_SwipeDownToDismiss> {
  int? _pointer;
  Offset _delta = Offset.zero;
  bool _fired = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) {
        // 最初に触れた指だけを見る。
        if (_pointer != null) return;
        _pointer = e.pointer;
        _delta = Offset.zero;
        _fired = false;
      },
      onPointerMove: (e) {
        if (e.pointer != _pointer || _fired) return;
        _delta += e.delta;
        if (_delta.dy >= _kSwipeDismissDistance &&
            _delta.dy > _delta.dx.abs() * 2 &&
            widget.enabled()) {
          _fired = true;
          widget.onDismiss();
        }
      },
      onPointerUp: (e) {
        if (e.pointer == _pointer) _pointer = null;
      },
      onPointerCancel: (e) {
        if (e.pointer == _pointer) _pointer = null;
      },
      child: widget.child,
    );
  }
}

/// [context]の描画領域の画面上の矩形（拡大縮小を含む実際の見た目の位置）。
Rect _originRectOf(BuildContext context) {
  final box = context.findRenderObject() as RenderBox;
  return Rect.fromPoints(
    box.localToGlobal(Offset.zero),
    box.localToGlobal(box.size.bottomRight(Offset.zero)),
  );
}

/// 工房の一覧のカードが編集画面のカードへ飛ぶ時の、編集画面側のカードに掛ける
/// 変換（中心基準）。[t]=0で一覧の位置・大きさ（[origin]）、1で最終位置（[target]）。
@visibleForTesting
Matrix4 cardFlyTransform(Rect origin, Rect target, double t) {
  final shift = Offset.lerp(origin.center - target.center, Offset.zero, t)!;
  final scale = lerpDouble(origin.width / target.width, 1, t)!;
  return Matrix4.identity()
    ..translateByDouble(shift.dx, shift.dy, 0, 1)
    ..scaleByDouble(scale, scale, 1, 1);
}

/// 編集画面を開いている間（[notifier]が[index]の間）、一覧側の枠を見えなくする。
/// 領域は残す（レイアウトを動かさない）。
class _HideWhileOpening extends StatelessWidget {
  const _HideWhileOpening({
    required this.notifier,
    required this.index,
    required this.child,
  });

  final ValueNotifier<int?> notifier;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int?>(
      valueListenable: notifier,
      builder: (context, opening, child) =>
          Opacity(opacity: opening == index ? 0 : 1, child: child),
      child: child,
    );
  }
}

/// カード名・ニックネーム・ステメなど、`id`フィールドを持つ蔵の素材から
/// idで1件だけ検索する（[_WorkshopCardSlot]・[_CardZoomEditor]で共用）。
T? _findById<T>(List<T> items, String? id) {
  if (id == null) return null;
  for (final item in items) {
    final dynamic d = item;
    if (d.id == id) return item;
  }
  return null;
}

/// カードに掲載するSNSのURL（[ProfileCard.snsLinkIds]）を、蔵の[SnsLink]一覧から
/// 解決する（[_WorkshopCardSlot]・[_CardZoomEditor]で共用）。
List<SnsLink> _selectedSnsLinksFor(AppUser user, List<String> snsLinkIds) => [
  for (final link in user.snsLinks)
    if (snsLinkIds.contains(link.id)) link,
];

/// アイコン・背景画像それぞれの蔵セクション（見出し＋件数＋サムネ一覧＋追加ボタン）。
class _MaterialSection extends StatelessWidget {
  const _MaterialSection({
    required this.title,
    required this.count,
    required this.max,
    required this.uploading,
    required this.onAdd,
    required this.children,
  });

  final String title;
  final int count;
  final int max;
  final bool uploading;
  final VoidCallback onAdd;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // 上限まで登録済みなら、これ以上追加出来ないことが一目で分かるよう
    // 追加ボタン自体を非表示にする（無効化して残すだけだと分かりにくい為）。
    final showAddButton = count < max;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GekigaSectionHeader('$title（$count/$max）'),
        const SizedBox(height: 8),
        SizedBox(
          // 削除バッジはサムネの上へ4pxはみ出す。`ListView`は範囲外を切り取るので、その分の
          // 余白を内側の上に取る（2026-12-05、バッジの上が途切れていた）。
          height: 96,
          child: ListView(
            padding: const EdgeInsets.only(top: 8),
            scrollDirection: Axis.horizontal,
            children: [
              ...children.map(
                (child) => Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: child,
                ),
              ),
              if (showAddButton)
                Center(
                  child: _AddThumbButton(
                    enabled: !uploading,
                    loading: uploading,
                    onTap: onAdd,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AddThumbButton extends ConsumerWidget {
  const _AddThumbButton({
    required this.enabled,
    required this.loading,
    required this.onTap,
  });

  final bool enabled;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(appUiStyleProvider) == AppUiStyle.gekiga) {
      // 40px: サムネイル（72px）と同じ大きさだと目立ちすぎるとの指摘を受け、
      // 縮小した（2026-08-05変更、以前は72）。
      if (loading) {
        return const SizedBox(width: 40, height: 40);
      }
      return Opacity(
        opacity: enabled ? 1 : 0.4,
        child: IgnorePointer(
          ignoring: !enabled,
          child: GekigaIconButton(icon: Icons.add, size: 40, onPressed: onTap),
        ),
      );
    }
    final colorScheme = Theme.of(context).colorScheme;
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final indicator = loading
        ? const SizedBox.shrink()
        : Icon(
            Icons.add,
            color: enabled
                ? colorScheme.onSurfaceVariant
                : resolveTertiaryTextColor(context, isGlass: isGlass),
          );

    if (isGlass) {
      return SizedBox(
        width: 72,
        height: 72,
        child: GlassSurface(
          variant: GlassVariant.card,
          borderRadius: BorderRadius.circular(36),
          child: Material(
            color: Colors.transparent,
            shape: appCircle(context),
            child: InkWell(
              onTap: enabled ? onTap : null,
              customBorder: appCircle(context),
              child: Center(child: indicator),
            ),
          ),
        ),
      );
    }
    // 紙肌: へこんだ丸（2026-11-27、ユーザー指示。以前は浮いた丸）。
    if (isKinariTheme(context)) {
      return SizedBox(
        width: 72,
        height: 72,
        child: KinariInset(
          color: colorScheme.surface,
          radius: 36,
          child: Material(
            color: Colors.transparent,
            shape: appCircle(context),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? onTap : null,
              customBorder: appCircle(context),
              child: Center(child: indicator),
            ),
          ),
        ),
      );
    }
    return SizedBox(
      width: 72,
      height: 72,
      child: Material(
        color: colorScheme.surfaceContainerHighest,
        shape: appCircle(context),
        child: InkWell(
          onTap: enabled ? onTap : null,
          customBorder: appCircle(context),
          child: Center(child: indicator),
        ),
      ),
    );
  }
}

/// アップロード直後の画像がまだCDNに伝播していない、あるいは
/// ブラウザがデコード出来ない形式（HEICなど）だった場合に、
/// 何も表示されない「真っ白」な状態のまま気づけないことがあった為、
/// 読み込み中はスピナー、失敗時は壊れた画像アイコンを明示的に表示する。
class _NetworkThumbImage extends StatelessWidget {
  const _NetworkThumbImage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return AlwaysAnimatedImage(
      child: Image(
        image: cachedNetworkImage(url),
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Icon(
            Icons.broken_image_outlined,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _CircleMaterialThumb extends StatelessWidget {
  const _CircleMaterialThumb({required this.url, required this.onDelete});

  final String url;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          width: 72,
          height: 72,
          child: appClipOval(context, child: _NetworkThumbImage(url: url)),
        ),
        Positioned(right: -4, top: -4, child: _DeleteBadge(onTap: onDelete)),
      ],
    );
  }
}

class _RectMaterialThumb extends StatelessWidget {
  const _RectMaterialThumb({required this.url, required this.onDelete});

  final String url;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          width: 128,
          height: 72,
          child: appClipRRect(
            context,
            borderRadius: BorderRadius.circular(12),
            child: _NetworkThumbImage(url: url),
          ),
        ),
        Positioned(right: -4, top: -4, child: _DeleteBadge(onTap: onDelete)),
      ],
    );
  }
}

/// 工房カードの右上に置く、縁結びの招待リンク等に適用するカードを選ぶための
/// ラジオボタン風バッジ。[_DeleteBadge]と同じ円形オーバーレイの見た目に揃える。
/// カードをドラッグ中の「浮いている」演出。影は使わない方針で、縁取りも付けず
/// （カードの周りに細い線が出て不要との指摘で削除、2026-10-11）、少し拡大して
/// 透かすだけにする。Overlayに出るので`Material`祖先を用意し、同じHeroタグが
/// 二重にならないよう`HeroMode`で無効化する。
Widget _cardDragProxy(
  BuildContext context,
  Widget child,
  Animation<double> animation,
) {
  return Material(
    type: MaterialType.transparency,
    child: HeroMode(
      enabled: false,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final t = animation.value;
          return Opacity(
            opacity: 1.0 - 0.06 * t,
            child: Transform.scale(scale: 1.0 + 0.03 * t, child: child),
          );
        },
      ),
    ),
  );
}

/// カード左上の並べ替え用ドラッグハンドル（右上の[_ActiveCardBadge]と同じ
/// 見た目の丸いオーバーレイ）。
class _DragHandleBadge extends StatelessWidget {
  const _DragHandleBadge();

  @override
  Widget build(BuildContext context) {
    // ドラッグボタンは、斜陽の形の対象外（2026-12-12、ユーザー指示）。素の丸にする。
    return const ShapeOptOut(child: _DragHandleBadgeBody());
  }
}

class _DragHandleBadgeBody extends StatelessWidget {
  const _DragHandleBadgeBody();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      shape: appCircle(context),
      child: const Padding(
        padding: EdgeInsets.all(4),
        child: Icon(Icons.drag_indicator, size: 18, color: Colors.white),
      ),
    );
  }
}

class _ActiveCardBadge extends StatelessWidget {
  const _ActiveCardBadge({required this.isActive, required this.onTap});

  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      shape: appCircle(context),
      child: InkWell(
        onTap: onTap,
        customBorder: appCircle(context),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: AppRadioMark(
            selected: isActive,
            color: isActive
                ? Theme.of(context).colorScheme.primary
                : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _DeleteBadge extends StatelessWidget {
  const _DeleteBadge({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      shape: appCircle(context),
      child: InkWell(
        onTap: onTap,
        customBorder: appCircle(context),
        child: const Padding(
          padding: EdgeInsets.all(4),
          child: Icon(Icons.close, size: 14, color: Colors.white),
        ),
      ),
    );
  }
}

/// 呼び名/一言/SNSリンクの登録済み一覧＋（上限未満なら）追加ボタンを、
/// 劇画スタイルならジグザグ枠のブロックで、そうでなければ従来のプレーンな
/// 行/`TextButton.icon`で描画する共通処理（2026-08-04追加、3セクションで
/// 完全に同じ構造だったため切り出した）。一覧行同士は隣接接合するが、
/// 追加ボタンは一覧行とは別の単体ジグザグ枠として、少し間隔を空けて置く。
Widget _registeredItemsSection<T>({
  required WidgetRef ref,
  required List<T> items,
  required String Function(T) idOf,
  required String Function(T) textOf,
  required ValueChanged<T> onEdit,
  required bool canAdd,
  required VoidCallback onAdd,
  required String addLabel,
  TextStyle? Function(T)? styleOf,
}) {
  if (ref.watch(appUiStyleProvider) == AppUiStyle.gekiga) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (items.isNotEmpty)
          GekigaJointedTileList(
            seeds: [for (final item in items) idOf(item).hashCode],
            selectedFlags: [for (final _ in items) false],
            children: [
              for (final item in items)
                _RegisteredItemRow(
                  text: textOf(item),
                  onEdit: () => onEdit(item),
                  textStyle: styleOf?.call(item),
                ),
            ],
          ),
        if (canAdd) ...[
          const SizedBox(height: 8),
          GekigaJointedTileList(
            seeds: [addLabel.hashCode],
            selectedFlags: const [true],
            children: [
              GekigaButton(label: addLabel, icon: Icons.add, onPressed: onAdd),
            ],
          ),
        ],
      ],
    );
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final item in items)
        _RegisteredItemRow(
          text: textOf(item),
          onEdit: () => onEdit(item),
          textStyle: styleOf?.call(item),
        ),
      if (canAdd)
        if (ref.watch(appUiStyleProvider) == AppUiStyle.kinari)
          Builder(
            builder: (context) {
              // 紙肌: 追加は、紙色のへこみの中に、アクセントの面が嵌まる（主要操作）。選択中の一覧の行と
              // 同じ作り。アクセントの面だけでは、影が目立たず、へこんで見えない。
              final scheme = Theme.of(context).colorScheme;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: blockFitWidth(
                  KinariInset(
                    color: scheme.surface,
                    well: scheme.primary,
                    radius: 12,
                    depth: 2.2,
                    child: InkWell(
                      customBorder: appInkShape(
                        context,
                        BorderRadius.circular(12),
                      ),
                      onTap: onAdd,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add, size: 20, color: scheme.onPrimary),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                addLabel,
                                style: TextStyle(
                                  color: scheme.onPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          )
        else if (ref.watch(appUiStyleProvider).isBoxed)
          Builder(
            builder: (context) {
              // 版画: 追加も、アクセントで塗った太枠の箱（主要操作）。
              final scheme = Theme.of(context).colorScheme;
              return Padding(
                padding: const EdgeInsets.fromLTRB(2, 4, 6, 8),
                child: blockFitWidth(
                  blockMaterialBox(
                    context,
                    color: scheme.primary,
                    child: InkWell(
                      onTap: onAdd,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add, size: 20, color: scheme.onPrimary),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                addLabel,
                                style: TextStyle(
                                  color: scheme.onPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          )
        else
          TextButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: Text(addLabel),
          ),
    ],
  );
}

class _StatusMessageSection extends ConsumerWidget {
  const _StatusMessageSection({
    required this.strings,
    required this.vocab,
    required this.messages,
    required this.onAdd,
    required this.onEdit,
  });

  final Strings strings;
  final Vocabulary vocab;
  final List<StatusMessage> messages;
  final VoidCallback onAdd;
  final ValueChanged<StatusMessage> onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GekigaSectionHeader(
          '${vocab.statusMessage}（${messages.length}/$kMaxStatusMessages）',
        ),
        const SizedBox(height: 4),
        _registeredItemsSection(
          ref: ref,
          items: messages,
          idOf: (m) => m.id,
          textOf: (m) => m.text,
          onEdit: onEdit,
          canAdd: messages.length < kMaxStatusMessages,
          onAdd: onAdd,
          addLabel: strings.profileAddStatusMessage(vocab.statusMessage),
        ),
      ],
    );
  }
}

class _NicknameSection extends ConsumerWidget {
  const _NicknameSection({
    required this.strings,
    required this.vocab,
    required this.nicknames,
    required this.onAdd,
    required this.onEdit,
  });

  final Strings strings;
  final Vocabulary vocab;
  final List<Nickname> nicknames;
  final VoidCallback onAdd;
  final ValueChanged<Nickname> onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uiStyle = ref.watch(appUiStyleProvider);
    final isGekiga = uiStyle == AppUiStyle.gekiga;
    final isGlass = uiStyle == AppUiStyle.glass;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GekigaSectionHeader(
          '${vocab.nickname}（${nicknames.length}/$kMaxNicknames）',
        ),
        Text(
          strings.profileNicknameHint(vocab.nickname),
          style: TextStyle(
            fontSize: 12,
            color: isGekiga
                ? gekigaTextColor(context).withValues(alpha: 0.75)
                : resolveTertiaryTextColor(context, isGlass: isGlass),
          ),
        ),
        const SizedBox(height: 4),
        _registeredItemsSection(
          ref: ref,
          items: nicknames,
          idOf: (n) => n.id,
          textOf: (n) => n.text,
          onEdit: onEdit,
          canAdd: nicknames.length < kMaxNicknames,
          onAdd: onAdd,
          addLabel: strings.profileAddNickname(vocab.nickname),
        ),
      ],
    );
  }
}

/// 蔵に登録する他のSNSのURL。最大[kMaxSnsLinks]件まで登録でき、そのうち
/// 工房のプロフィールカードに掲載出来るのは最大[kMaxProfileCardSnsLinks]件
/// （カード側の選択は`_CardZoomEditor._pickSnsLinks`で行う）。
class _SnsLinkSection extends ConsumerWidget {
  const _SnsLinkSection({
    required this.strings,
    required this.links,
    required this.maxLinks,
    required this.onAdd,
    required this.onEdit,
  });

  final Strings strings;
  final List<SnsLink> links;

  /// 登録できる上限（極みは多い、2026-11-14）。
  final int maxLinks;
  final VoidCallback onAdd;
  final ValueChanged<SnsLink> onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GekigaSectionHeader(
          '${strings.profileSnsLinkSectionTitle}（${links.length}/$maxLinks）',
        ),
        const SizedBox(height: 4),
        _registeredItemsSection(
          ref: ref,
          items: links,
          idOf: (l) => l.id,
          textOf: (l) => l.url,
          onEdit: onEdit,
          canAdd: links.length < maxLinks,
          onAdd: onAdd,
          addLabel: strings.profileAddSnsLink,
        ),
      ],
    );
  }
}

/// 蔵に登録するフォントデザイン（2026-09-26追加）。工房のカード編集画面
/// （`_CardZoomEditor._pickMaterial('fontDesign')`）でここに登録した素材から
/// 1つをカードに割り当てると、見る側の端末設定に関わらずそのカードの
/// 呼び名・一言・URLのフォントを固定出来る。一覧表示・登録数の仕組みは
/// ニックネーム等と同じ（[_registeredItemsSection]を共用）だが、自由入力
/// ではなく設定タブと同じセレクターで選ぶため、追加・編集ダイアログは
/// [_NicknameDialog]ではなく[_FontDesignMaterialDialog]を使う。
class _FontDesignMaterialSection extends ConsumerWidget {
  const _FontDesignMaterialSection({
    required this.strings,
    required this.materials,
    required this.onAdd,
    required this.onEdit,
  });

  final Strings strings;
  final List<FontDesignMaterial> materials;
  final VoidCallback onAdd;
  final ValueChanged<FontDesignMaterial> onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GekigaSectionHeader(
          '${strings.profileFontDesignSectionTitle}'
          '（${materials.length}/$kMaxFontDesigns）',
        ),
        const SizedBox(height: 4),
        _registeredItemsSection(
          ref: ref,
          items: materials,
          idOf: (m) => m.id,
          textOf: (m) => m.design == null
              ? strings.fontDesignSameAsSystemLabel
              : strings.fontDesignLabel(m.design!),
          onEdit: onEdit,
          canAdd: materials.length < kMaxFontDesigns,
          onAdd: onAdd,
          addLabel: strings.profileAddFontDesign,
          // 一覧の各行自体をそのフォントデザインで表示し、蔵に登録した時点で
          // 見た目を保てるようにする（「システムと同じ」はfontFamily未指定の
          // ままにして周囲のテーマを継承させる）。
          styleOf: (m) => m.design != null
              ? TextStyle(fontFamily: m.design!.fontFamily)
              : null,
        ),
      ],
    );
  }
}

/// ニックネーム・ステメの1行。テキスト部分をタップすると編集ポップアップ
/// （[_NicknameDialog]/[_StatusMessageDialog]）が開き、編集・削除の両方を
/// そこで行う。「使うものを選ぶ」機能は蔵では不要なため持たない
/// （表示にどれを使うかは登録順で自動的に決まる）。
class _RegisteredItemRow extends ConsumerWidget {
  const _RegisteredItemRow({
    required this.text,
    required this.onEdit,
    this.textStyle,
  });

  final String text;
  final VoidCallback onEdit;

  /// フォントデザイン素材のように、一覧表示自体がその素材の見た目を
  /// 表す場合に指定する（2026-09-26追加。未指定ならニックネーム等と同じ
  /// 既定のテキストスタイル）。
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(appUiStyleProvider) == AppUiStyle.gekiga) {
      return GekigaTileContent(
        leading: const Icon(Icons.edit_outlined),
        title: Text(text, overflow: TextOverflow.ellipsis, style: textStyle),
        onTap: onEdit,
      );
    }
    if (ref.watch(appUiStyleProvider) == AppUiStyle.kinari) {
      // 紙肌: 登録した項目を、へこんだ箱にする（押すと編集）。
      final scheme = Theme.of(context).colorScheme;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: blockFitWidth(
          KinariInset(
            color: scheme.surface,
            radius: 12,
            child: InkWell(
              customBorder: appInkShape(context, BorderRadius.circular(12)),
              onTap: onEdit,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.edit_outlined,
                      size: 20,
                      color: scheme.onSurface,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        text,
                        overflow: TextOverflow.ellipsis,
                        style: (textStyle ?? const TextStyle()).copyWith(
                          color: textStyle?.color ?? scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    if (ref.watch(appUiStyleProvider).isBoxed) {
      // 版画: 登録した項目を、太枠と硬い影の箱にする（押すと編集）。
      final scheme = Theme.of(context).colorScheme;
      return Padding(
        padding: const EdgeInsets.fromLTRB(2, 4, 6, 8),
        child: blockFitWidth(
          blockMaterialBox(
            context,
            color: Theme.of(context).brightness == Brightness.light
                ? Colors.white
                : scheme.surface,
            child: InkWell(
              onTap: onEdit,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.edit_outlined,
                      size: 20,
                      color: scheme.onSurface,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        text,
                        overflow: TextOverflow.ellipsis,
                        style: (textStyle ?? const TextStyle()).copyWith(
                          color: textStyle?.color ?? scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return InkWell(
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(text, overflow: TextOverflow.ellipsis, style: textStyle),
      ),
    );
  }
}

/// ニックネーム／ステメ編集ポップアップの結果。テキストの確定（[save]）と
/// 削除（[delete]）の両方を、ポップアップの中の完了・削除ボタンだけで
/// 完結させる為、単なる`String?`ではなくどちらの操作だったかを区別する。
/// カードに誕生日を載せる設定の時だけ、見ている人の言語で整形した誕生日を返す
/// （蔵に未登録・設定オフならnull、2026-10-23追加）。
String? _birthdayLabelFor(
  BuildContext context,
  AppUser user,
  ProfileCard card,
) {
  final birthday = user.birthday;
  if (birthday == null || !card.showBirthday) return null;
  return formatBirthday(
    birthday,
    AppLocale.fromLanguageCode(Localizations.localeOf(context).languageCode),
  );
}

/// 蔵に登録する誕生日（1件だけ、2026-10-23追加）。登録・変更・削除は
/// [_BirthdayDialog]で行い、カードに載せるかは工房のカード編集で選ぶ。
class _BirthdaySection extends ConsumerWidget {
  const _BirthdaySection({
    required this.strings,
    required this.birthday,
    required this.onEdit,
  });

  final Strings strings;
  final Birthday? birthday;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(appLocaleProvider);
    final current = birthday;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GekigaSectionHeader(strings.profileBirthdaySectionTitle),
        const SizedBox(height: 4),
        _registeredItemsSection<Birthday>(
          ref: ref,
          items: current == null ? const [] : [current],
          idOf: (_) => 'birthday',
          textOf: (b) => formatBirthday(b, locale),
          onEdit: (_) => onEdit(),
          canAdd: current == null,
          onAdd: onEdit,
          addLabel: strings.profileAddBirthday,
        ),
      ],
    );
  }
}

/// [_BirthdayDialog]の結果。[birthday]がnullなら削除。
class _BirthdayEdit {
  const _BirthdayEdit(this.birthday);
  final Birthday? birthday;
}

/// 誕生日の入力。年（任意）・月・日のドロップダウンを、表示言語の並び
/// （日本語は年月日、英語・フランス語は日月年）で出す。
class _BirthdayDialog extends ConsumerStatefulWidget {
  const _BirthdayDialog({this.initial});

  final Birthday? initial;

  @override
  ConsumerState<_BirthdayDialog> createState() => _BirthdayDialogState();
}

class _BirthdayDialogState extends ConsumerState<_BirthdayDialog> {
  late int? _year = widget.initial?.year;
  late int? _month = widget.initial?.month;
  late int? _day = widget.initial?.day;
  String? _errorText;

  bool get _isEdit => widget.initial != null;

  void _submit() {
    final strings = ref.read(appStringsProvider);
    final month = _month;
    final day = _day;
    if (month == null || day == null) {
      setState(() => _errorText = strings.fieldRequiredError);
      return;
    }
    final birthday = Birthday(year: _year, month: month, day: day);
    if (!birthday.isValid()) {
      setState(() => _errorText = strings.birthdayInvalidError);
      return;
    }
    Navigator.of(context).pop(_BirthdayEdit(birthday));
  }

  Widget _dropdown<T>({
    required String label,
    required T? value,
    required List<DropdownMenuItem<T?>> items,
    required ValueChanged<T?> onChanged,
    int flex = 1,
  }) {
    // 狭い画面（モバイル）で選択中の値（日の「23」等）が切れないよう、項目毎に
    // 幅の比率を変え、内側の余白も詰める（2026-10-31）。
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: DropdownButtonFormField<T?>(
          elevation: appElevationInt(context, 8),
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: label,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 12,
            ),
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final locale = ref.watch(appLocaleProvider);
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final thisYear = DateTime.now().year;
    final maxDay = Birthday.daysInMonth(_month ?? 1, _year);
    if (_day != null && _day! > maxDay) _day = null;

    Widget field(BirthdayField f) => switch (f) {
      BirthdayField.year => _dropdown<int>(
        flex: 5,
        label: strings.birthdayYearLabel,
        value: _year,
        items: [
          DropdownMenuItem<int?>(
            value: null,
            child: Text(strings.birthdayYearUnset),
          ),
          for (var y = thisYear; y >= kMinBirthdayYear; y--)
            DropdownMenuItem<int?>(value: y, child: Text('$y')),
        ],
        onChanged: (v) => setState(() {
          _year = v;
          _errorText = null;
        }),
      ),
      BirthdayField.month => _dropdown<int>(
        flex: 5,
        label: strings.birthdayMonthLabel,
        value: _month,
        items: [
          for (var m = 1; m <= 12; m++)
            DropdownMenuItem<int?>(
              value: m,
              child: Text(birthdayMonthLabel(m, locale)),
            ),
        ],
        onChanged: (v) => setState(() {
          _month = v;
          _errorText = null;
        }),
      ),
      BirthdayField.day => _dropdown<int>(
        flex: 4,
        label: strings.birthdayDayLabel,
        value: _day,
        items: [
          for (var d = 1; d <= maxDay; d++)
            DropdownMenuItem<int?>(value: d, child: Text('$d')),
        ],
        onChanged: (v) => setState(() {
          _day = v;
          _errorText = null;
        }),
      ),
    };

    final title = Text(strings.profileBirthdaySectionTitle);
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [for (final f in birthdayFieldOrder(locale)) field(f)],
        ),
        if (_errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _errorText!,
              style: TextStyle(color: Colors.red.shade700),
            ),
          ),
        _DialogActionRow(
          showDelete: _isEdit,
          onDelete: () => Navigator.of(context).pop(const _BirthdayEdit(null)),
          onSubmit: _submit,
          submitLabel: _isEdit ? strings.done : strings.add,
          deleteLabel: strings.delete,
        ),
      ],
    );
    return isGlass
        ? GlassAlertDialog(title: title, content: content)
        : KeyboardAlertDialog(title: title, content: content);
  }
}

class _EditResult {
  const _EditResult._({this.text, required this.isDelete});
  const _EditResult.save(String text) : this._(text: text, isDelete: false);
  const _EditResult.delete() : this._(isDelete: true);

  final String? text;
  final bool isDelete;
}

/// ニックネーム/ステメ/SNSリンクの各編集ダイアログで共通の、削除・保存
/// ボタンの行。劇画スタイルなら[GekigaButton]（単体ジグザグ枠）、
/// そうでなければ通常の[OutlinedButton]/[FilledButton]にする
/// （2026-08-04追加、3ダイアログで完全に同じ構造だったため切り出した）。
class _DialogActionRow extends ConsumerWidget {
  const _DialogActionRow({
    required this.showDelete,
    required this.onDelete,
    required this.onSubmit,
    required this.submitLabel,
    required this.deleteLabel,
  });

  final bool showDelete;
  final VoidCallback onDelete;
  final VoidCallback onSubmit;
  final String submitLabel;
  final String deleteLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (showDelete) ...[
          isGekiga
              ? GekigaJointedTileList(
                  seeds: [deleteLabel.hashCode],
                  selectedFlags: const [false],
                  children: [
                    GekigaButton(
                      label: deleteLabel,
                      selected: false,
                      onPressed: onDelete,
                    ),
                  ],
                )
              : OutlinedButton(onPressed: onDelete, child: Text(deleteLabel)),
          const SizedBox(width: 8),
        ],
        isGekiga
            ? GekigaJointedTileList(
                seeds: [submitLabel.hashCode],
                selectedFlags: const [true],
                children: [
                  GekigaButton(label: submitLabel, onPressed: onSubmit),
                ],
              )
            : FilledButton(onPressed: onSubmit, child: Text(submitLabel)),
      ],
    );
  }
}

class _NicknameDialog extends ConsumerStatefulWidget {
  const _NicknameDialog({this.initialText});

  /// 編集時は既存のテキストを渡す。nullなら新規追加。
  final String? initialText;

  @override
  ConsumerState<_NicknameDialog> createState() => _NicknameDialogState();
}

class _NicknameDialogState extends ConsumerState<_NicknameDialog> {
  late final _controller = TextEditingController(text: widget.initialText);
  String? _errorText;

  bool get _isEdit => widget.initialText != null;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // 未入力のまま完了ボタンを押しても、以前は何も起きたように見えなかった
  // （呼び出し元が空文字を無言でreturnしていた為）。押した結果が必ず
  // 見えるよう、ここでエラー表示してから閉じないようにする。
  void _submit() {
    if (_controller.text.trim().isEmpty) {
      setState(
        () => _errorText = ref.read(appStringsProvider).fieldRequiredError,
      );
      return;
    }
    Navigator.of(context).pop(_EditResult.save(_controller.text));
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final vocab = ref.watch(vocabularyProvider);
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final title = Text(
      _isEdit
          ? strings.profileNicknameDialogEditTitle(vocab.nickname)
          : strings.profileNicknameDialogTitle(vocab.nickname),
    );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClearableTextField(
          controller: _controller,
          autofocus: true,
          maxLength: kMaxNicknameLength,
          decoration: InputDecoration(
            hintText: strings.profileNicknameDialogHint(vocab.nickname),
            errorText: _errorText,
          ),
          onSubmitted: (_) => _submit(),
        ),
        _DialogActionRow(
          showDelete: _isEdit,
          onDelete: () => Navigator.of(context).pop(const _EditResult.delete()),
          onSubmit: _submit,
          submitLabel: _isEdit ? strings.done : strings.add,
          deleteLabel: strings.delete,
        ),
      ],
    );
    return isGlass
        ? GlassAlertDialog(title: title, content: content)
        : KeyboardAlertDialog(fillWidth: true, title: title, content: content);
  }
}

/// [_FontDesignMaterialDialog]の結果。保存（[design]、nullは「システムと同じ」）
/// と削除の両方を区別する（[_EditResult]と同じ考え方だが、フォントデザインの
/// 保存値自体がnullableなため専用の型にしている）。
class _FontDesignEditResult {
  const _FontDesignEditResult._({this.design, required this.isDelete});
  const _FontDesignEditResult.save(FontDesign? design)
    : this._(design: design, isDelete: false);
  const _FontDesignEditResult.delete() : this._(isDelete: true);

  final FontDesign? design;
  final bool isDelete;
}

/// 蔵のフォントデザイン素材の追加・編集ダイアログ（2026-09-26追加）。
/// ニックネーム等と違い自由入力ではなく、設定タブのフォントデザイン選択
/// （`_FontDesignFolder`）と全く同じ「システムと同じ＋25種からのRadioGroup
/// 選択、もっと見るで展開」というUIをそのまま流用する（ユーザー指示）。
class _FontDesignMaterialDialog extends ConsumerStatefulWidget {
  const _FontDesignMaterialDialog({this.initialDesign, this.isEdit = false});

  /// 編集時の現在値（「システムと同じ」ならnull）。[isEdit]がfalseの新規
  /// 追加時は無視し、選択初期値は常に「システムと同じ」にする。
  final FontDesign? initialDesign;
  final bool isEdit;

  @override
  ConsumerState<_FontDesignMaterialDialog> createState() =>
      _FontDesignMaterialDialogState();
}

class _FontDesignMaterialDialogState
    extends ConsumerState<_FontDesignMaterialDialog> {
  late FontDesign? _selected = widget.isEdit ? widget.initialDesign : null;

  void _submit() {
    Navigator.of(context).pop(_FontDesignEditResult.save(_selected));
  }

  /// フォントを選ぶ。極み限定のフォントは、極みの人だけが選べる（2026-10-17）。
  void _choose(FontDesign? value) {
    final userId = ref.read(authStateProvider).value?.uid;
    final kiwami = userId != null && ref.read(isKiwamiProvider(userId));
    if (value != null && value.isKiwamiExclusive && !kiwami) {
      showKiwamiOnlyDialog(
        context,
        ref.read(appStringsProvider),
        body: ref.read(appStringsProvider).kiwamiOnlyFontBody,
      );
      return;
    }
    setState(() => _selected = value);
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final isGekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    final title = Text(
      widget.isEdit
          ? strings.profileFontDesignDialogEditTitle
          : strings.profileFontDesignDialogTitle,
    );

    // 蔵での登録時点で毎回全件から選び直せるよう、設定タブと違い
    // 「もっと見る」による絞り込みは行わず最初から全件表示する（ユーザー指示）。
    Widget optionList;
    if (isGekiga) {
      optionList = GekigaJointedTileList(
        seeds: [
          'fontDesignSameAsSystem'.hashCode,
          for (final value in FontDesign.availableFor(
            ref.watch(appLocaleProvider),
          ))
            value.hashCode,
        ],
        selectedFlags: [
          _selected == null,
          for (final value in FontDesign.availableFor(
            ref.watch(appLocaleProvider),
          ))
            _selected == value,
        ],
        children: [
          GekigaTileContent(
            selected: _selected == null,
            leading: AppRadioMark(
              selected: _selected == null,
              color: (_selected == null)
                  ? GekigaColors.panel
                  : GekigaColors.onPanel,
            ),
            title: Text(strings.fontDesignSameAsSystemLabel),
            onTap: () => setState(() => _selected = null),
          ),
          for (final value in FontDesign.availableFor(
            ref.watch(appLocaleProvider),
          ))
            GekigaTileContent(
              selected: _selected == value,
              leading: AppRadioMark(
                selected: _selected == value,
                color: (_selected == value)
                    ? GekigaColors.panel
                    : GekigaColors.onPanel,
              ),
              title: Text(
                strings.fontDesignLabel(value),
                style: TextStyle(fontFamily: value.fontFamily),
              ),
              subtitle: value.isKiwamiExclusive
                  ? Text(
                      strings.fontDesignKiwamiExclusiveNotice,
                      style: TextStyle(fontFamily: value.fontFamily),
                    )
                  : null,
              onTap: () => _choose(value),
            ),
        ],
      );
    } else {
      optionList = RadioGroup<FontDesign?>(
        groupValue: _selected,
        onChanged: _choose,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppRadioListTile<FontDesign?>(
              value: null,
              title: Text(strings.fontDesignSameAsSystemLabel),
            ),
            for (final value in FontDesign.availableFor(
              ref.watch(appLocaleProvider),
            ))
              AppRadioListTile<FontDesign?>(
                value: value,
                title: Text(
                  strings.fontDesignLabel(value),
                  style: TextStyle(fontFamily: value.fontFamily),
                ),
                subtitle: value.isKiwamiExclusive
                    ? Text(
                        strings.fontDesignKiwamiExclusiveNotice,
                        style: TextStyle(fontFamily: value.fontFamily),
                      )
                    : null,
              ),
          ],
        ),
      );
    }

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 360),
          child: SingleChildScrollView(child: optionList),
        ),
        _DialogActionRow(
          showDelete: widget.isEdit,
          onDelete: () =>
              Navigator.of(context).pop(const _FontDesignEditResult.delete()),
          onSubmit: _submit,
          submitLabel: widget.isEdit ? strings.done : strings.add,
          deleteLabel: strings.delete,
        ),
      ],
    );
    return isGlass
        ? GlassAlertDialog(title: title, content: content)
        : KeyboardAlertDialog(title: title, content: content);
  }
}

class _StatusMessageDialog extends ConsumerStatefulWidget {
  const _StatusMessageDialog({this.initialText});

  /// 編集時は既存のテキストを渡す。nullなら新規追加。
  final String? initialText;

  @override
  ConsumerState<_StatusMessageDialog> createState() =>
      _StatusMessageDialogState();
}

class _StatusMessageDialogState extends ConsumerState<_StatusMessageDialog> {
  late final _controller = TextEditingController(text: widget.initialText);
  String? _errorText;

  bool get _isEdit => widget.initialText != null;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_controller.text.trim().isEmpty) {
      setState(
        () => _errorText = ref.read(appStringsProvider).fieldRequiredError,
      );
      return;
    }
    Navigator.of(context).pop(_EditResult.save(_controller.text));
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final vocab = ref.watch(vocabularyProvider);
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final title = Text(
      _isEdit
          ? strings.profileStatusMessageDialogEditTitle(vocab.statusMessage)
          : strings.profileStatusMessageDialogTitle(vocab.statusMessage),
    );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClearableTextField(
          controller: _controller,
          autofocus: true,
          maxLength: kMaxStatusMessageLength,
          decoration: InputDecoration(
            hintText: strings.profileStatusMessageDialogHint(
              vocab.statusMessage,
            ),
            errorText: _errorText,
          ),
          onSubmitted: (_) => _submit(),
        ),
        _DialogActionRow(
          showDelete: _isEdit,
          onDelete: () => Navigator.of(context).pop(const _EditResult.delete()),
          onSubmit: _submit,
          submitLabel: _isEdit ? strings.done : strings.add,
          deleteLabel: strings.delete,
        ),
      ],
    );
    return isGlass
        ? GlassAlertDialog(title: title, content: content)
        : KeyboardAlertDialog(fillWidth: true, title: title, content: content);
  }
}

/// URLの形式チェック。schemeとhostの両方を備えたURLのみ有効とする。
bool _isValidUrl(String value) {
  final uri = Uri.tryParse(value);
  return uri != null && uri.hasScheme && uri.host.isNotEmpty;
}

class _SnsLinkDialog extends ConsumerStatefulWidget {
  const _SnsLinkDialog({this.initialText});

  /// 編集時は既存のURLを渡す。nullなら新規追加。
  final String? initialText;

  @override
  ConsumerState<_SnsLinkDialog> createState() => _SnsLinkDialogState();
}

class _SnsLinkDialogState extends ConsumerState<_SnsLinkDialog> {
  late final _controller = TextEditingController(text: widget.initialText);
  String? _errorText;

  bool get _isEdit => widget.initialText != null;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final strings = ref.read(appStringsProvider);
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _errorText = strings.fieldRequiredError);
      return;
    }
    if (!_isValidUrl(text)) {
      setState(() => _errorText = strings.profileSnsLinkInvalidError);
      return;
    }
    Navigator.of(context).pop(_EditResult.save(text));
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final title = Text(
      _isEdit
          ? strings.profileSnsLinkDialogEditTitle
          : strings.profileSnsLinkDialogTitle,
    );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClearableTextField(
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            hintText: strings.profileSnsLinkDialogHint,
            errorText: _errorText,
          ),
          onSubmitted: (_) => _submit(),
        ),
        _DialogActionRow(
          showDelete: _isEdit,
          onDelete: () => Navigator.of(context).pop(const _EditResult.delete()),
          onSubmit: _submit,
          submitLabel: _isEdit ? strings.done : strings.add,
          deleteLabel: strings.delete,
        ),
      ],
    );
    return isGlass
        ? GlassAlertDialog(title: title, content: content)
        : KeyboardAlertDialog(fillWidth: true, title: title, content: content);
  }
}

/// 工房: プロフィールカードの編集画面。カードそのものをズームインした形で表示し、
/// カード上の各素材（背景画像・アイコン・ニックネーム・ステメ）を直接タップすると、
/// その種類だけの登録済み素材一覧がポップアップし、選ぶとその場で即時保存される。
/// カード名だけは自由入力のためポップの対象外（編集アイコンから編集する）。
class _CardZoomEditor extends StatefulWidget {
  const _CardZoomEditor({
    this.originRect,
    required this.user,
    required this.strings,
    required this.vocab,
    required this.initialCard,
    required this.onCreate,
    required this.onUpdate,
    required this.onDelete,
    required this.onFocalConfirmed,
    super.key,
  });

  /// 一覧のカードの画面上の矩形。ここから編集画面のカードの位置へ飛ぶ動きを
  /// 付ける（nullなら動き無し）。
  final Rect? originRect;
  final AppUser user;
  final Strings strings;
  final Vocabulary vocab;

  /// nullなら空き枠（まだFirestoreに存在しないカード）。
  final ProfileCard? initialCard;

  /// 新規カードで名前・素材のいずれかを初めて変更した時点で1回だけ呼ばれる
  /// （名前を確定する前でも素材を選べる為、どちらが先になるかは決まっていない）。
  final Future<void> Function(ProfileCard card) onCreate;

  /// 既存カードのフィールドを1つ変更するたびに呼ばれる。
  final Future<void> Function(ProfileCard card) onUpdate;
  final Future<void> Function(ProfileCard card) onDelete;

  /// 画像の中心・拡大率の編集で「完了」を押した時（変更の有無に関わらず）に
  /// 呼ぶ。招待リンクを書き換える（取り消し・他の操作での離脱では呼ばない）。
  final VoidCallback onFocalConfirmed;

  @override
  State<_CardZoomEditor> createState() => _CardZoomEditorState();
}

/// 狭い幅でも折り返さず1行に収めるボタン文言（収まらない時だけ縮む）。
Widget _oneLine(String text) => FittedBox(
  fit: BoxFit.scaleDown,
  child: Text(text, maxLines: 1, softWrap: false),
);

class _CardZoomEditorState extends State<_CardZoomEditor> {
  // 名前を確定するまで素材（アイコン・背景・ニックネーム・ステメ）を
  // 選べないと、初めて使う人が「先ず名前を決めないと何も触れない」と
  // 戸惑うため、空き枠でも最初からローカルの下書きカードを持たせ、
  // 名前確定前から全項目を編集可能にする。Firestoreへの実際の保存
  // （[widget.onCreate]の呼び出し）は、名前・素材のいずれかを初めて
  // 変更したタイミングまで遅らせる（[_persisted]で管理）。
  late ProfileCard _card;
  bool _persisted = false;

  // 一覧のカードが編集画面のカードの位置へ飛ぶ動き（[widget.originRect]）。
  // 最終位置は最初のフレームの後に計測する（計測前はカードを見せない）。
  final _cardKey = GlobalKey();
  Rect? _flyTarget;
  Animation<double>? _fly;
  Animation<double> _restFade = const AlwaysStoppedAnimation(1);

  // 更新の保存（[widget.onUpdate]）は「古い値をarrayRemoveで消す→新しい値を
  // arrayUnionで足す」という2手順で、この2手順セット自体はFirestore側で
  // 原子的にまとまっていない。[_persist]を待たずに連続で呼ぶと（例:
  // カードに載せるURLのチェックボックスを立て続けに2つチェックした場合）、
  // 後発の呼び出しのarrayRemoveが「先発の呼び出しのarrayUnionがまだ反映されて
  // いない古い値」を狙ってしまい何もマッチせず素通りし、結果として先発の
  // 中間状態と後発の最終状態の両方がprofileCards配列に残ってしまう
  // （ページをリロードしても消えない、本物のデータ重複）不具合があった。
  // [_persist]呼び出しをこのFutureチェーンで直列化し、常に前回の保存が
  // 完全に完了してから次を始めるようにして解消する。
  Future<void> _pendingPersist = Future<void>.value();
  late final TextEditingController _nameController;
  // 新規カードは開いた瞬間から名前を入力してほしいのでキーボードを出す。
  // 既存カードは開くたびに勝手にキーボードが出ると煩わしいので出さない。
  late final bool _isNewCard;
  Offset? _lastTapPosition;

  /// 画像の位置の調整（長押しで開く）。カードとは別のポップアップ（[showAppDialog]、画面遷移の
  /// 設定に従って開閉）で行う。「完了」で確定し、外側のタップ・戻る操作は変更を捨てて
  /// ポップアップだけを閉じる（編集画面は閉じない、2026-11-14）。
  Future<void> _startFocalEdit(String field, String imageUrl) async {
    final box = _cardKey.currentContext?.findRenderObject();
    final size = box is RenderBox && box.hasSize
        ? box.size
        : const Size(kProfileCardDesignWidth, kProfileCardDesignHeight);
    final initial =
        (field == 'background' ? _card.backgroundFocal : _card.iconFocal) ??
        ImageFocal.center;
    final strings = widget.strings;
    final result = await showAppDialog<ImageFocal>(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => _FocalEditDialog(
        imageUrl: imageUrl,
        circle: field == 'icon',
        initial: initial,
        size: size,
        strings: strings,
      ),
    );
    if (result == null || !mounted) return;
    widget.onFocalConfirmed();
    final focal = result.isDefault ? null : result;
    setState(() {
      _card = field == 'background'
          ? _card.copyWith(
              backgroundFocal: focal,
              clearBackgroundFocal: focal == null,
            )
          : _card.copyWith(iconFocal: focal, clearIconFocal: focal == null);
    });
    _persist();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (_fly == null && widget.originRect != null && route != null) {
      _fly = CurvedAnimation(
        parent: route.animation!,
        curve: Curves.easeInOutCubic,
      );
      _restFade = CurvedAnimation(
        parent: route.animation!,
        curve: const Interval(0.55, 1, curve: Curves.easeOut),
      );
    }
  }

  /// 編集画面のカード[card]を、一覧のカードの位置から飛んでくる動きで包む。
  Widget _flyFromList(Widget card) {
    final origin = widget.originRect;
    final fly = _fly;
    if (origin == null || fly == null) return card;
    final target = _flyTarget;
    if (target == null) return Opacity(opacity: 0, child: card);
    return AnimatedBuilder(
      animation: fly,
      child: card,
      builder: (context, child) => Transform(
        alignment: Alignment.center,
        transform: cardFlyTransform(origin, target, fly.value),
        child: child,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.originRect != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _cardKey.currentContext;
        if (!mounted || ctx == null) return;
        setState(() => _flyTarget = _originRectOf(ctx));
      });
    }
    final existing = widget.initialCard;
    _card = existing ?? ProfileCard(id: _newLocalId(), name: '');
    _persisted = existing != null;
    _nameController = TextEditingController(text: existing?.name);
    _isNewCard = existing == null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  /// まだ一度もFirestoreに保存していなければ[widget.onCreate]で新規作成、
  /// 既に保存済みなら[widget.onUpdate]でフィールド更新する。
  /// 直前の保存が完了するまで待ってから実行する（[_pendingPersist]参照）。
  Future<void> _persist() {
    final card = _card;
    final next = _pendingPersist.then((_) async {
      if (_persisted) {
        await widget.onUpdate(card);
      } else {
        _persisted = true;
        await widget.onCreate(card);
      }
    });
    _pendingPersist = next;
    return next;
  }

  /// 閉じる直前に、入力途中のカード名を確定する（外側タップで閉じる時の
  /// `onTapOutside`と同じ扱い）。
  void confirmNameBeforeClose() {
    FocusManager.instance.primaryFocus?.unfocus();
    _confirmName();
  }

  Future<void> _confirmName() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || name == _card.name) return;

    setState(() {
      _card = _card.copyWith(name: name);
    });
    await _persist();
  }

  /// 蔵の誕生日をこのカードに載せるかを切り替える（2026-10-23）。蔵に未登録の時は
  /// 切り替えず、登録を促す。
  Future<void> _toggleBirthday() async {
    if (widget.user.birthday == null) {
      await showAppDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(widget.strings.workshopBirthdayNotRegisteredHint),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(widget.strings.done),
            ),
          ],
        ),
      );
      return;
    }
    setState(() {
      _card = _card.copyWith(showBirthday: !_card.showBirthday);
    });
    await _persist();
  }

  /// 自分のRhing Seedをこのカードに載せるかを切り替える（2026-10-31）。誕生日と違い
  /// 蔵への登録は要らない（常に持っている）。
  Future<void> _toggleRhingSeed() async {
    setState(() {
      _card = _card.copyWith(showRhingSeed: !_card.showRhingSeed);
    });
    await _persist();
  }

  /// 文字色をカラーコード・プリセットで選ぶ（2026-10-31）。決定ボタンは無く、
  /// 6桁・8桁を入力し終えた時やプリセットを選んだ時に、その場で反映する。
  Future<void> _pickFontColor() async {
    await showAppDialog<void>(
      context: context,
      builder: (_) => _FontColorDialog(
        initial: _card.fontColor ?? Colors.white,
        strings: widget.strings,
        onApply: _applyFontColor,
      ),
    );
  }

  /// 文字色をカードへ反映して保存する。標準（不透明の#FFFFFF）は値を持たず
  /// `null`に戻す（保存データ・招待プレビューを増やさない）。
  void _applyFontColor(Color color) {
    if (!mounted) return;
    final argb = color.toARGB32();
    if (argb == (_card.fontColorArgb ?? 0xFFFFFFFF)) return;
    setState(() {
      _card = argb == 0xFFFFFFFF
          ? _card.copyWith(clearFontColor: true)
          : _card.copyWith(fontColorArgb: argb);
    });
    _persist();
  }

  Future<void> _pickMaterial(String field) async {
    final card = _card;

    final overlayBox =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final tapPosition = _lastTapPosition ?? overlayBox.size.center(Offset.zero);
    final position = RelativeRect.fromRect(
      Rect.fromPoints(tapPosition, tapPosition),
      Offset.zero & overlayBox.size,
    );
    final strings = widget.strings;

    String? result;
    switch (field) {
      case 'icon':
        result = await _showImageMaterialMenu(
          context,
          position,
          widget.user.icons,
          card.iconId,
          strings,
          adjustLabel: strings.workshopFocalIconAdjust,
        );
      case 'background':
        result = await _showImageMaterialMenu(
          context,
          position,
          widget.user.backgroundImages,
          card.backgroundImageId,
          strings,
          roundedSquareThumbnail: true,
          adjustLabel: strings.workshopFocalBackgroundAdjust,
        );
      case 'nickname':
        result = await _showTextMaterialMenu(
          context,
          position,
          [for (final n in widget.user.nicknames) (n.id, n.text)],
          card.nicknameId,
          strings,
        );
      case 'statusMessage':
        result = await _showTextMaterialMenu(
          context,
          position,
          [for (final m in widget.user.statusMessages) (m.id, m.text)],
          card.statusMessageId,
          strings,
        );
      case 'fontDesign':
        result = await _showTextMaterialMenu(
          context,
          position,
          [
            for (final m in widget.user.fontDesignMaterials)
              (
                m.id,
                m.design == null
                    ? strings.fontDesignSameAsSystemLabel
                    : strings.fontDesignLabel(m.design!),
              ),
          ],
          card.fontDesignId,
          strings,
          fontFamilies: {
            for (final m in widget.user.fontDesignMaterials)
              m.id: m.design?.fontFamily,
          },
          // フォントは「なし」ではなく「システム」（見る側の端末の設定を継承）。
          noneLabel: strings.workshopFontChoiceSystem,
        );
    }
    if (result == null || !mounted) return;
    if (result == _kAdjustFocalChoice) {
      final url = field == 'icon'
          ? _findById(widget.user.icons, card.iconId)?.url
          : _findById(
              widget.user.backgroundImages,
              card.backgroundImageId,
            )?.url;
      if (url != null) await _startFocalEdit(field, url);
      return;
    }

    final id = result.isEmpty ? null : result;
    final updated = switch (field) {
      // 素材を選び直したら、旧素材の構図（位置・拡大率）は引き継が無い。
      'icon' => card.copyWith(
        iconId: id,
        clearIconId: id == null,
        clearIconFocal: true,
      ),
      'background' => card.copyWith(
        backgroundImageId: id,
        clearBackgroundImageId: id == null,
        clearBackgroundFocal: true,
      ),
      'nickname' => card.copyWith(nicknameId: id, clearNicknameId: id == null),
      'statusMessage' => card.copyWith(
        statusMessageId: id,
        clearStatusMessageId: id == null,
      ),
      _ => card.copyWith(fontDesignId: id, clearFontDesignId: id == null),
    };
    setState(() => _card = updated);
    await _persist();
  }

  /// カードに掲載するSNSのURLを選ぶ。アイコン・ニックネーム等（[_pickMaterial]、
  /// showMenuベースの単一選択）と同じくタップ位置にポップアップを出すが、
  /// こちらは最大[kMaxProfileCardSnsLinks]件までのチェックボックス選択の為、
  /// 1件選ぶたびに閉じさせず、外側タップで閉じるまで複数選べるようにする。
  Future<void> _pickSnsLinks() async {
    final overlayBox =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final tapPosition = _lastTapPosition ?? overlayBox.size.center(Offset.zero);
    final position = RelativeRect.fromRect(
      Rect.fromPoints(tapPosition, tapPosition),
      Offset.zero & overlayBox.size,
    );
    final strings = widget.strings;
    final selected = List<String>.of(_card.snsLinkIds);

    await showMenu<void>(
      context: context,
      position: position,
      items: [
        if (widget.user.snsLinks.isEmpty)
          PopupMenuItem<void>(
            enabled: false,
            child: Text(strings.workshopEmptyMaterialHint),
          ),
        for (final link in widget.user.snsLinks)
          PopupMenuItem<void>(
            child: StatefulBuilder(
              builder: (context, setMenuState) => AppCheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: selected.contains(link.id),
                title: Text(
                  displaySnsLinkUrl(link.url),
                  overflow: TextOverflow.ellipsis,
                ),
                onChanged: (checked) {
                  setMenuState(() {
                    if (checked ?? false) {
                      if (selected.length <
                          widget.user.maxProfileCardSnsLinks) {
                        selected.add(link.id);
                      }
                    } else {
                      selected.remove(link.id);
                    }
                  });
                  setState(
                    () => _card = _card.copyWith(snsLinkIds: List.of(selected)),
                  );
                  _persist();
                },
              ),
            ),
          ),
      ],
    );
  }

  /// カード内のフォント行に出す、現在のフォントデザインの名前
  /// （未選択は「システムと同じ」）。
  String _fontLabel(ProfileCard card, Strings strings) {
    final material = _findById(
      widget.user.fontDesignMaterials,
      card.fontDesignId,
    );
    final design = material?.design;
    return design == null
        ? strings.fontDesignSameAsSystemLabel
        : strings.fontDesignLabel(design);
  }

  Future<void> _handleDelete() async {
    // ゴミ箱ボタンの押し間違いで消してしまわないよう、確認ダイアログを挟む
    // （2026-10-11追加）。まだ保存していない新規の下書きも同じ操作なので確認する。
    final confirmed = await _confirmDelete();
    if (confirmed != true || !mounted) return;
    if (_persisted) await widget.onDelete(_card);
    if (mounted) Navigator.of(context).pop();
  }

  Future<bool?> _confirmDelete() {
    final strings = widget.strings;
    final isGlass =
        ProviderScope.containerOf(
          context,
          listen: false,
        ).read(appUiStyleProvider) ==
        AppUiStyle.glass;
    return showAppDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final title = Text(strings.workshopDeleteCardTitle(_card.name));
        final content = Text(strings.workshopDeleteCardBody);
        final actions = [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          // 後戻り出来ない選択の確定ボタンは、他の削除確認と同じ鮮やかな赤。
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.delete),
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
  }

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width * 0.8).clamp(240.0, 420.0);
    final height = width * 1.25;
    final strings = widget.strings;
    final vocab = widget.vocab;
    final card = _card;
    final colorScheme = Theme.of(context).colorScheme;

    final icon = _findById(widget.user.icons, card.iconId);
    final background = _findById(
      widget.user.backgroundImages,
      card.backgroundImageId,
    );
    final nickname = _findById(widget.user.nicknames, card.nicknameId);
    final statusMessage = _findById(
      widget.user.statusMessages,
      card.statusMessageId,
    );
    final selectedSnsLinks = _selectedSnsLinksFor(widget.user, card.snsLinkIds);
    final fontFamily = _findById(
      widget.user.fontDesignMaterials,
      card.fontDesignId,
    )?.design?.fontFamily;
    // ニックネーム・ステメはカード内（背景画像や暗いオーバーレイの上）に
    // 表示する為、背景の有無で見やすい色を切り替える。カード名はカードの
    // 外（下、暗転した背景の上）に表示するため常に白系の固定色にする。
    final cardFontColor = card.fontColor ?? Colors.white;
    final nicknameColor = cardFontColor;
    final statusColor = cardFontColor.withValues(alpha: cardFontColor.a * 0.75);
    // カード内のニックネーム（[kProfileCardNicknameFontSize]）に近い比率で、
    // カードの主見出しとして十分読める大きさにする（以前の「既定サイズの8割」
    // だと逆に小さすぎた）。カード名自体はカード内要素ではなくカードの外
    // （下）に表示する為、[kProfileCardNicknameFontSize]と揃える対象では
    // なく、widthに応じて可変のままにする。
    final nameFontSize = (width * 0.06).clamp(16.0, 22.0);

    // カード名欄の配色（2026-10-11）。ボックスの塗りはテーマ任せだが、文字は
    // 以前は常に白で、ライトモードの白いボックスでは読めなかった。ライトは
    // 黒文字、ダークは白文字、劇画（常に同じ見た目）は黒でなくダークモードと
    // 同じ灰色のボックス＋白文字にする。
    final nameFieldGekiga =
        ProviderScope.containerOf(
          context,
          listen: false,
        ).read(appUiStyleProvider) ==
        AppUiStyle.gekiga;
    final nameFieldLight =
        !nameFieldGekiga && Theme.of(context).brightness == Brightness.light;
    final nameFieldFg = nameFieldLight ? Colors.black : Colors.white;

    // カード名がズーム中も取り残されず一緒に移動して見えるよう、カード本体と
    // カード名（下の[SizedBox]）をまとめて1つのHeroにする
    // （[_WorkshopCardSlot]側も同じtagで同じ構成にしてある）。削除ボタンだけは
    // Heroの外側の[Stack]に置き、始点/終点でツリーが変わらないようにする。
    return Stack(
      clipBehavior: Clip.none,
      children: [
        KeyedSubtree(
          key: const ValueKey('card-zoom-editor'),
          // Hero飛行中はこのchild（Column以下）がOverlay直下へ一時的に
          // 付け替えられ、外側の`_openCardZoom`で用意したMaterial祖先から
          // 切り離される。中のTextFieldがMaterial祖先を必要とする為、
          // 飛行中も自前でMaterial祖先を持たせておく（"No Material widget
          // found"が一瞬だけ出ていた不具合の原因）。
          // また、Hero飛行はMaterialRectArcTweenで対角2頂点をそれぞれ独立の
          // 円弧で補間する為、矩形の幅・高さが始点・終点どちらより一瞬
          // 小さくなることがある（単純な直線補間ではない）。カード＋名前欄の
          // 固定サイズレイアウトはその一瞬だけ収まりきらずオーバーフロー警告が
          // 出ていた為、ClipRectで見た目上だけ吸収する。
          child: Material(
            type: MaterialType.transparency,
            // 以前はClipRectで視覚的にオーバーフローを吸収していたが、
            // ClipRectは「はみ出た描画を切り取る」だけで、RenderFlex自体が
            // 出す「BOTTOM OVERFLOWED」の警告バナーは吸収出来ず、Hero飛行が
            // 一瞬小さいサイズを取った際に警告が出てしまっていた
            // （カードを閉じる時にエラーが出る不具合として報告された）。
            // FittedBoxならオーバーフローそのものが起きない為、こちらに変更。
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    key: _cardKey,
                    width: width,
                    height: height,
                    child: _flyFromList(
                      Material(
                        clipBehavior: Clip.antiAlias,
                        shape: appRoundShape(
                          context,
                          BorderRadius.circular(24),
                        ),
                        color: colorScheme.surfaceContainerHighest,
                        // カードは基準サイズ（400×500）で組み、表示幅へ縮小する
                        // （一覧・ホバー等と同じ比率にそろえる）。
                        child: SizedBox(
                          width: width,
                          height: height,
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: SizedBox(
                              width: kProfileCardDesignWidth,
                              height: kProfileCardDesignHeight,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  GestureDetector(
                                    // 背景レイヤーはStack(fit: expand)でカード全面を覆っており、
                                    // アイコン・ニックネーム・ステメの各タップ領域以外（＝
                                    // カードの何も無い箇所）は全てここに落ちてくる。
                                    // behavior: opaqueで、子（ColoredBox等）の描画内容に
                                    // 関わらず領域全体を確実にタップ可能にする。
                                    behavior: HitTestBehavior.opaque,
                                    onTapDown: (details) => _lastTapPosition =
                                        details.globalPosition,
                                    onTap: () => _pickMaterial('background'),
                                    // 長押しで画像の位置調整（短いタップは素材の変更）。
                                    onLongPress: background == null
                                        ? null
                                        : () => _startFocalEdit(
                                            'background',
                                            background.url,
                                          ),
                                    child: background != null
                                        ? FocalImage(
                                            url: background.url,
                                            focal: card.backgroundFocal,
                                          )
                                        : ColoredBox(
                                            color: colorScheme
                                                .surfaceContainerHighest,
                                          ),
                                  ),
                                  if (background != null)
                                    // 単なる装飾のグラデーションのはずが、子を持たない
                                    // DecoratedBoxが背景タップより上のStack層で
                                    // ヒットテストを奪ってしまい、背景を一度設定すると
                                    // 以降タップしても何も起きない不具合になっていた
                                    // （ウィジェットテストで再現・特定）。IgnorePointerで
                                    // ヒットテストの対象から明示的に外す。
                                    IgnorePointer(
                                      child: DecoratedBox(
                                        decoration: profileCardScrimDecoration(
                                          card.layoutPreset,
                                        ),
                                      ),
                                    ),
                                  ProfileCardContent(
                                    layoutPreset: card.layoutPreset,
                                    textAlign: card.textAlign,
                                    children: [
                                      GestureDetector(
                                        onTapDown: (details) =>
                                            _lastTapPosition =
                                                details.globalPosition,
                                        onTap: () => _pickMaterial('icon'),
                                        onLongPress: icon == null
                                            ? null
                                            : () => _startFocalEdit(
                                                'icon',
                                                icon.url,
                                              ),
                                        child: ProfileCardAvatar(
                                          icon: icon,
                                          radius: kProfileCardAvatarRadius,
                                          focal: card.iconFocal,
                                        ),
                                      ),
                                      const SizedBox(
                                        height: kProfileCardPadding * 0.6,
                                      ),
                                      // カード内はニックネームを主役として表示し、
                                      // その下にステメを補足として表示する。
                                      GestureDetector(
                                        onTapDown: (details) =>
                                            _lastTapPosition =
                                                details.globalPosition,
                                        onTap: () => _pickMaterial('nickname'),
                                        child: Text(
                                          nickname?.text ?? vocab.nickname,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize:
                                                kProfileCardNicknameFontSize,
                                            fontWeight: FontWeight.bold,
                                            color: nicknameColor,
                                            fontFamily: fontFamily,
                                          ),
                                        ),
                                      ),
                                      GestureDetector(
                                        onTapDown: (details) =>
                                            _lastTapPosition =
                                                details.globalPosition,
                                        onTap: () =>
                                            _pickMaterial('statusMessage'),
                                        child: Text(
                                          statusMessage?.text ??
                                              vocab.statusMessage,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize:
                                                kProfileCardStatusFontSize,
                                            color: statusColor,
                                            fontFamily: fontFamily,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(
                                        height: kProfileCardPadding * 0.3,
                                      ),
                                      SnsLinksInline(
                                        links: selectedSnsLinks,

                                        fontSize:
                                            kProfileCardStatusFontSize * 0.9,
                                        color: statusColor,
                                        placeholder:
                                            strings.workshopSnsLinkFieldLabel,
                                        onTap: _pickSnsLinks,
                                        fontFamily: fontFamily,
                                        crossAxisAlignment:
                                            (card.textAlign ??
                                                    CardTextAlign.start)
                                                .crossAxisAlignment,
                                      ),
                                      const SizedBox(
                                        height: kProfileCardPadding * 0.3,
                                      ),
                                      // 誕生日（下のスイッチがオンで、蔵に登録済みの時だけ
                                      // プレビューとして出す。カード上のタップでは切り替えない、
                                      // 2026-11-01）。
                                      if (card.showBirthday &&
                                          widget.user.birthday != null)
                                        ProfileCardBirthdayLine(
                                          label: formatBirthday(
                                            widget.user.birthday!,
                                            AppLocale.fromLanguageCode(
                                              Localizations.localeOf(
                                                context,
                                              ).languageCode,
                                            ),
                                          ),
                                          fontSize:
                                              kProfileCardStatusFontSize * 0.9,
                                          color: statusColor,
                                          fontFamily: fontFamily,
                                          crossAxisAlignment:
                                              (card.textAlign ??
                                                      CardTextAlign.start)
                                                  .crossAxisAlignment,
                                        ),
                                      // Rhing Seed（下のスイッチがオンの時だけ、誕生日の下に
                                      // プレビューとして出す、2026-10-31）。
                                      if (card.showRhingSeed) ...[
                                        const SizedBox(
                                          height: kProfileCardPadding * 0.3,
                                        ),
                                        ProfileCardRhingSeedLine(
                                          label: '@${widget.user.rhingSeed}',
                                          fontSize:
                                              kProfileCardStatusFontSize * 0.9,
                                          color: statusColor,
                                          fontFamily: fontFamily,
                                          crossAxisAlignment:
                                              (card.textAlign ??
                                                      CardTextAlign.start)
                                                  .crossAxisAlignment,
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // カード以外は、カードが飛んでいる間は隠して後から現れる。
                  FadeTransition(
                    opacity: _restFade,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ...[
                          const SizedBox(height: 8),
                          _CardLayoutPicker(
                            width: width,
                            showBirthday: card.showBirthday,
                            onShowBirthdayChanged: (_) => _toggleBirthday(),
                            showRhingSeed: card.showRhingSeed,
                            onShowRhingSeedChanged: (_) => _toggleRhingSeed(),
                            layoutPreset:
                                card.layoutPreset ??
                                CardLayoutPreset.bottomLeft,
                            textAlign: card.textAlign ?? CardTextAlign.start,
                            strings: strings,
                            onLayoutChanged: (preset) {
                              setState(() {
                                _card = preset == CardLayoutPreset.bottomLeft
                                    ? _card.copyWith(clearLayoutPreset: true)
                                    : _card.copyWith(layoutPreset: preset);
                              });
                              _persist();
                            },
                            onAlignChanged: (align) {
                              setState(() {
                                _card = align == CardTextAlign.start
                                    ? _card.copyWith(clearTextAlign: true)
                                    : _card.copyWith(textAlign: align);
                              });
                              _persist();
                            },
                          ),
                          // フォントデザインはカードの見た目そのものではなく編集用の
                          // 操作なので、配置・揃えと同じくカードの外で変更する。
                          _CardFontRow(
                            width: width,
                            label: strings.workshopFontLabel,
                            shortLabel: strings.workshopFontShortLabel,
                            fontName: _fontLabel(card, strings),
                            fontFamily: fontFamily,
                            onTapDown: (position) =>
                                _lastTapPosition = position,
                            onTap: () => _pickMaterial('fontDesign'),
                          ),
                          // 文字色（カード内の文字全て）。
                          _CardFontColorRow(
                            width: width,
                            label: strings.workshopFontColorLabel,
                            shortLabel: strings.workshopFontColorShortLabel,
                            color: card.fontColor ?? Colors.white,
                            onTap: _pickFontColor,
                          ),
                          // 背景・アイコンの位置の調整（領域編集）を開く行。画像が設定済みの
                          // 時だけ出す（2026-11-14）。
                          if (background != null)
                            _CardFocalRow(
                              width: width,
                              icon: Icons.open_with,
                              label: strings.workshopFocalBackgroundAdjust,
                              onTap: () =>
                                  _startFocalEdit('background', background.url),
                            ),
                          if (icon != null)
                            _CardFocalRow(
                              width: width,
                              icon: Icons.open_with,
                              label: strings.workshopFocalIconAdjust,
                              onTap: () => _startFocalEdit('icon', icon.url),
                            ),
                        ],
                        const SizedBox(height: 12),
                        // カード名はカードの直下、半透明の暗転バリアの上に表示する。
                        // 以前は白系→黒系と切り替えたが、バリアの不透明度が低今まだと
                        // 下に見えるページの背景色（ライト/ダークモードで大きく異なる）が
                        // 透ける為、どちらの固定色でも片方のモードで読みづらくなって
                        // いた（2026-07-29修正）。バリア自体を常に暗く保つ
                        // （barrierColor: Colors.black87、上記_openCardZoom参照）ことで
                        // 背景の明るさをモードに依存させず安定させ、白系の文字色に
                        // 統一した。編集ボタンは置かず、最初から常にTextFieldを表示する
                        // （新規カードは自動でフォーカスする）。
                        SizedBox(
                          width: width,
                          child: ClearableTextField(
                            controller: _nameController,
                            autofocus: _isNewCard,
                            maxLength: kMaxWorkshopCardNameLength,
                            textAlign: TextAlign.center,
                            // 指定しないとWeb版でブラウザが「名前欄」と誤認識し、
                            // 独自のオートフィル黄色ハイライトを重ねてくることが
                            // あった為、明示的に空にしてブラウザ側の自動補完
                            // 候補付けそのものを無効化する。
                            autofillHints: const [],
                            style: TextStyle(
                              color: nameFieldFg,
                              fontWeight: FontWeight.bold,
                              fontSize: nameFontSize,
                            ),
                            decoration: InputDecoration(
                              // 劇画は黒のボックスだと視認性が悪い為、ダークモードと
                              // 同じ灰色に統一する（2026-10-11）。
                              filled: nameFieldGekiga ? true : null,
                              fillColor: nameFieldGekiga
                                  ? AppTheme.darkSurface
                                  : null,
                              counterText: '',
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                              hintText: strings.workshopCardNameLabel,
                              hintStyle: TextStyle(
                                color: nameFieldLight
                                    ? Colors.black54
                                    : Colors.white70,
                                fontSize: nameFontSize,
                              ),
                              enabledBorder: UnderlineInputBorder(
                                borderSide: BorderSide(
                                  color: nameFieldLight
                                      ? Colors.black45
                                      : Colors.white54,
                                  width: 1.5,
                                ),
                              ),
                              focusedBorder: UnderlineInputBorder(
                                borderSide: BorderSide(
                                  color: nameFieldLight
                                      ? Colors.black87
                                      : Colors.white,
                                  width: 2,
                                ),
                              ),
                            ),
                            onSubmitted: (_) => _confirmName(),
                            onTapOutside: (_) => _confirmName(),
                          ),
                        ),
                        // 削除はカード名の下に独立した行として置く（位置調整中は出さない）。
                        if (_persisted) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: width,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red.shade300,
                                side: BorderSide(color: Colors.red.shade300),
                              ),
                              onPressed: _handleDelete,
                              icon: const Icon(Icons.delete_outline, size: 18),
                              label: Text(strings.workshopDeleteCardButton),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // 閉じるボタンは置かず、外側（黒い半透明のバリア部分）をタップして
        // 閉じる（`_openCardZoom`の`barrierDismissible: true`）。
        // 削除は下の独立した行、フォントはカード内の行に移した（2026-10-11、
        // 角にはみ出した丸ボタンが他の要素と操作の流儀が違い悪目立ちした為）。
      ],
    );
  }
}

/// 画像の位置の調整ポップアップ（2026-11-14）。カードと同じ比率・角丸の枠の中で、ドラッグで
/// 位置、ピンチ（PCはホイール）で拡大率を変える。「完了」で調整後の[ImageFocal]を返し、
/// 外側のタップ・戻る操作は何も返さず（変更なし）閉じる。
class _FocalEditDialog extends StatefulWidget {
  const _FocalEditDialog({
    required this.imageUrl,
    required this.circle,
    required this.initial,
    required this.size,
    required this.strings,
  });

  final String imageUrl;
  final bool circle;
  final ImageFocal initial;
  final Size size;
  final Strings strings;

  @override
  State<_FocalEditDialog> createState() => _FocalEditDialogState();
}

class _FocalEditDialogState extends State<_FocalEditDialog> {
  late ImageFocal _draft = widget.initial;

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final media = MediaQuery.sizeOf(context);
    // カードと同じ比率のまま、画面に収まる大きさにする（ボタン行の分を引く）。
    final scale = min(
      1.0,
      min(
        (media.width - 32) / widget.size.width,
        (media.height - 120) / widget.size.height,
      ),
    );
    final width = widget.size.width * scale;
    final height = widget.size.height * scale;
    return Center(
      child: SingleChildScrollView(
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: width,
                height: height,
                child: appClipRRect(
                  context,
                  borderRadius: BorderRadius.circular(24),
                  child: FocalEditOverlay(
                    imageUrl: widget.imageUrl,
                    circle: widget.circle,
                    focal: _draft,
                    onChanged: (f) => setState(() => _draft = f),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: width,
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          side: const BorderSide(color: Colors.white70),
                        ),
                        onPressed: () =>
                            setState(() => _draft = ImageFocal.center),
                        child: _oneLine(strings.workshopFocalReset),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                        onPressed: () => Navigator.of(context).pop(_draft),
                        child: _oneLine(strings.workshopFocalDone),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// アイコン・背景画像用のポップアップ（同じ種類の素材だけを一覧表示する）。
/// 戻り値は素材id、空文字列は「なし」の選択、nullはポップを閉じただけ（変更なし）。
/// 素材メニューの「位置を調整」を選んだ時の戻り値（素材idとは衝突しない）。
const _kAdjustFocalChoice = '__adjust_focal__';

Future<String?> _showImageMaterialMenu(
  BuildContext context,
  RelativeRect position,
  List<ProfileMaterial> materials,
  String? selectedId,
  Strings strings, {
  // 背景はアイコン（円）と見分けがつくよう、角丸の正方形で見せる（2026-10-31）。
  bool roundedSquareThumbnail = false,
  // 画像が設定済みの時だけ、末尾に「位置を調整」の項目を出す（値は[_kAdjustFocalChoice]、
  // 2026-11-14）。
  String? adjustLabel,
}) {
  return showMenu<String>(
    context: context,
    position: position,
    items: [
      PopupMenuItem<String>(
        value: '',
        child: _MaterialMenuRow(
          selected: selectedId == null,
          label: strings.workshopChoiceNone,
        ),
      ),
      if (materials.isEmpty)
        PopupMenuItem<String>(
          enabled: false,
          child: Text(strings.workshopEmptyMaterialHint),
        ),
      for (final material in materials)
        PopupMenuItem<String>(
          value: material.id,
          child: _MaterialMenuRow(
            selected: selectedId == material.id,
            label: '',
            thumbnail: _NetworkThumbImage(url: material.url),
            roundedSquareThumbnail: roundedSquareThumbnail,
          ),
        ),
      if (adjustLabel != null && selectedId != null) ...[
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          value: _kAdjustFocalChoice,
          child: Row(
            children: [
              const Icon(Icons.open_with, size: 18),
              const SizedBox(width: 8),
              Flexible(child: Text(adjustLabel)),
            ],
          ),
        ),
      ],
    ],
  );
}

/// ニックネーム・ステメ用のポップアップ（同じ種類の素材だけを一覧表示する）。
/// 戻り値の意味は[_showImageMaterialMenu]と同じ。
Future<String?> _showTextMaterialMenu(
  BuildContext context,
  RelativeRect position,
  List<(String, String)> items,
  String? selectedId,
  Strings strings, {
  // 項目毎の表示フォント（フォントデザイン選択で、各項目をそのフォントで見せる）。
  Map<String, String?> fontFamilies = const {},
  // 「選ばない」選択肢の表示名（未指定は「なし」）。
  String? noneLabel,
}) {
  return showMenu<String>(
    context: context,
    position: position,
    items: [
      PopupMenuItem<String>(
        value: '',
        child: _MaterialMenuRow(
          selected: selectedId == null,
          label: noneLabel ?? strings.workshopChoiceNone,
        ),
      ),
      if (items.isEmpty)
        PopupMenuItem<String>(
          enabled: false,
          child: Text(strings.workshopEmptyMaterialHint),
        ),
      for (final (id, text) in items)
        PopupMenuItem<String>(
          value: id,
          child: _MaterialMenuRow(
            selected: selectedId == id,
            label: text,
            fontFamily: fontFamilies[id],
          ),
        ),
    ],
  );
}

class _MaterialMenuRow extends StatelessWidget {
  const _MaterialMenuRow({
    required this.selected,
    required this.label,
    this.thumbnail,
    this.fontFamily,
    this.roundedSquareThumbnail = false,
  });

  final bool roundedSquareThumbnail;
  final bool selected;
  final String label;
  final String? fontFamily;
  final Widget? thumbnail;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 20,
          child: selected ? const Icon(Icons.check, size: 18) : null,
        ),
        if (thumbnail != null) ...[
          SizedBox(
            width: 28,
            height: 28,
            child: roundedSquareThumbnail
                ? appClipRRect(
                    context,
                    borderRadius: BorderRadius.circular(6),
                    child: thumbnail,
                  )
                : appClipOval(context, child: thumbnail),
          ),
          const SizedBox(width: 8),
        ],
        if (label.isNotEmpty)
          Text(label, style: TextStyle(fontFamily: fontFamily)),
      ],
    );
  }
}

/// カード編集画面で、カードの外に置くフォントデザインの変更行
/// （[_CardLayoutPicker]と同じ見た目）。タップで蔵のフォントデザイン素材の
/// メニューを開く。
class _CardFontRow extends StatelessWidget {
  const _CardFontRow({
    required this.width,
    required this.label,
    required this.shortLabel,
    required this.fontName,
    required this.fontFamily,
    required this.onTapDown,
    required this.onTap,
  });

  final double width;
  final String label;
  final String shortLabel;
  final String fontName;
  final String? fontFamily;
  final ValueChanged<Offset> onTapDown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _cardEditRowWidth(width),
      child: Row(
        children: [
          SizedBox(
            width: _cardEditLabelWidth(width),
            child: Text(
              _cardEditLabel(width, label, shortLabel),
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
          Flexible(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => onTapDown(d.globalPosition),
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: appBoxDecoration(
                  context,
                  border: Border.all(color: Colors.white54),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        fontName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontFamily: fontFamily,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 工房のズーム編集で、カード内のアイコン＋文字ブロックの配置と文字の揃えを
/// 選ぶ行（2026-10-12）。暗転したバリアの上に置くため、文字は白、選択中は
/// 白地に黒文字の中立色（アクセントカラーは文字に使わない）。
class _CardLayoutPicker extends StatelessWidget {
  const _CardLayoutPicker({
    required this.width,
    required this.layoutPreset,
    required this.textAlign,
    required this.strings,
    required this.onLayoutChanged,
    required this.onAlignChanged,
    required this.showBirthday,
    required this.onShowBirthdayChanged,
    required this.showRhingSeed,
    required this.onShowRhingSeedChanged,
  });

  final double width;

  /// このカードに誕生日を載せるか（Rhing Seedの上のトグル、2026-11-01）。
  final bool showBirthday;
  final ValueChanged<bool> onShowBirthdayChanged;

  /// このカードにRhing Seedを載せるか（配置の上のトグル、2026-10-31）。
  final bool showRhingSeed;
  final ValueChanged<bool> onShowRhingSeedChanged;
  final CardLayoutPreset layoutPreset;
  final CardTextAlign textAlign;
  final Strings strings;
  final ValueChanged<CardLayoutPreset> onLayoutChanged;
  final ValueChanged<CardTextAlign> onAlignChanged;

  String _layoutLabel(CardLayoutPreset preset) => switch (preset) {
    CardLayoutPreset.bottomLeft => strings.workshopLayoutBottomLeft,
    CardLayoutPreset.bottomCenter => strings.workshopLayoutBottomCenter,
    CardLayoutPreset.topLeft => strings.workshopLayoutTopLeft,
    CardLayoutPreset.topRight => strings.workshopLayoutTopRight,
    CardLayoutPreset.center => strings.workshopLayoutCenter,
    CardLayoutPreset.bottomRight => strings.workshopLayoutBottomRight,
  };

  String _alignLabel(CardTextAlign align) => switch (align) {
    CardTextAlign.start => strings.workshopAlignStart,
    CardTextAlign.center => strings.workshopAlignCenter,
    CardTextAlign.end => strings.workshopAlignEnd,
  };

  /// ラベル＋現在の値のボタン。タップで選択肢のポップアップ（プルダウン）が開き、選ぶと
  /// その場で反映される（2026-10-31、以前はチップを横に並べていた）。フォントデザイン・
  /// フォントカラーの行と同じ見た目。
  Widget _dropdownRow<T>({
    required BuildContext context,
    required String title,
    required T value,
    required List<T> options,
    required String Function(T) labelOf,
    required ValueChanged<T> onSelected,
  }) {
    return Row(
      children: [
        SizedBox(
          width: _cardEditLabelWidth(width),
          child: Text(
            title,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ),
        Flexible(
          child: PopupMenuButton<T>(
            tooltip: '',
            initialValue: value,
            onSelected: onSelected,
            itemBuilder: (context) => [
              for (final option in options)
                PopupMenuItem<T>(
                  value: option,
                  child: _MaterialMenuRow(
                    selected: option == value,
                    label: labelOf(option),
                  ),
                ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: appBoxDecoration(
                context,
                border: Border.all(color: Colors.white54),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      labelOf(value),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_drop_down,
                    color: Colors.white70,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _cardEditRowWidth(width),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: _cardEditLabelWidth(width),
                child: Text(
                  strings.workshopBirthdayFieldLabel,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
              AppSwitch(value: showBirthday, onChanged: onShowBirthdayChanged),
            ],
          ),
          Row(
            children: [
              SizedBox(
                width: _cardEditLabelWidth(width),
                child: Text(
                  _cardEditLabel(
                    width,
                    strings.workshopRhingSeedFieldLabel,
                    strings.workshopRhingSeedFieldShortLabel,
                  ),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
              AppSwitch(
                value: showRhingSeed,
                onChanged: onShowRhingSeedChanged,
              ),
            ],
          ),
          _dropdownRow<CardLayoutPreset>(
            context: context,
            title: strings.workshopLayoutLabel,
            value: layoutPreset,
            // 並び: 左下・中央下・右下・中央・左上・右上（2026-10-31）。
            options: const [
              CardLayoutPreset.bottomLeft,
              CardLayoutPreset.bottomCenter,
              CardLayoutPreset.bottomRight,
              CardLayoutPreset.center,
              CardLayoutPreset.topLeft,
              CardLayoutPreset.topRight,
            ],
            labelOf: _layoutLabel,
            onSelected: onLayoutChanged,
          ),
          const SizedBox(height: 4),
          _dropdownRow<CardTextAlign>(
            context: context,
            title: strings.workshopAlignLabel,
            value: textAlign,
            options: CardTextAlign.values,
            labelOf: _alignLabel,
            onSelected: onAlignChanged,
          ),
        ],
      ),
    );
  }
}

/// カード編集の下の各行（配置・揃え・フォントデザイン・フォントカラー）のラベル欄の幅
/// （カードの幅[cardWidth]から決める、2026-10-31）。カードが狭くて正式名称が入り切らない
/// 時は狭い欄にし、フォントの2行は略称（[_cardEditLabel]）にする。全行で幅を揃える。
double _cardEditLabelWidth(double cardWidth) => cardWidth >= 320 ? 112 : 56;

/// カード編集の下の各行（ラベル＋プルダウン・スイッチ）全体の幅。カードの幅いっぱいには
/// 広げず、ラベル欄＋操作欄の幅にして、親の中央に寄せる（2026-10-31）。全行で揃える。
double _cardEditRowWidth(double cardWidth) =>
    (_cardEditLabelWidth(cardWidth) + 168).clamp(0.0, cardWidth);

/// ラベル欄に入り切るなら正式名称、入り切らなければ略称。
String _cardEditLabel(double cardWidth, String full, String short) =>
    cardWidth >= 320 ? full : short;

/// カード編集で、背景・アイコンの位置の調整（領域編集のポップアップ）を開く行
/// （2026-11-14）。他の行と同じ幅・枠の流儀で、カードの外に置く。
class _CardFocalRow extends StatelessWidget {
  const _CardFocalRow({
    required this.width,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final double width;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: SizedBox(
        width: _cardEditRowWidth(width),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: appBoxDecoration(
              context,
              border: Border.all(color: Colors.white54),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 14, color: Colors.white),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// カード編集で、文字色の行（色の見本＋カラーコード、タップで[_FontColorDialog]）。
class _CardFontColorRow extends StatelessWidget {
  const _CardFontColorRow({
    required this.width,
    required this.label,
    required this.shortLabel,
    required this.color,
    required this.onTap,
  });

  final double width;
  final String label;
  final String shortLabel;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _cardEditRowWidth(width),
      child: Row(
        children: [
          SizedBox(
            width: _cardEditLabelWidth(width),
            child: Text(
              _cardEditLabel(width, label, shortLabel),
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
          Flexible(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: appBoxDecoration(
                  context,
                  border: Border.all(color: Colors.white54),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: appBoxDecoration(
                        context,
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white54),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      color.toHexString(),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 文字色をカラーコード（`#RRGGBB`／末尾2桁が透明度の`#RRGGBBAA`）かプリセットで
/// 選ぶダイアログ（アクセントカラーと同じ操作）。ボタンは無く、6桁・8桁を入力し終えた
/// 時とプリセットを選んだ時に、その場で[onApply]が呼ばれる。コード欄の右端の「＋」で、
/// 今の色を文字色のプリセットへ登録でき、登録色は長押しで削除出来る。
class _FontColorDialog extends ConsumerStatefulWidget {
  const _FontColorDialog({
    required this.initial,
    required this.strings,
    required this.onApply,
  });

  final Color initial;
  final Strings strings;
  final ValueChanged<Color> onApply;

  @override
  ConsumerState<_FontColorDialog> createState() => _FontColorDialogState();
}

class _FontColorDialogState extends ConsumerState<_FontColorDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial.toHexString().replaceFirst('#', ''),
  );
  late Color _current = widget.initial;
  String? _errorText;
  Timer? _bannerTimer;

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    final length = text.replaceFirst('#', '').length;
    if (length != 6 && length != 8) {
      if (_errorText != null) setState(() => _errorText = null);
      return;
    }
    final color = tryParseHexColor(text);
    if (color == null) {
      setState(() => _errorText = widget.strings.settingsHexColorFormatError);
      return;
    }
    setState(() {
      _errorText = null;
      _current = color;
    });
    widget.onApply(color);
  }

  void _selectPreset(Color color, String hex) {
    setState(() {
      _controller.text = hex;
      _errorText = null;
      _current = color;
    });
    widget.onApply(color);
  }

  /// 今の色を、文字色のプリセット（登録色）へ加える。
  Future<void> _register() async {
    final fixed = [for (final hex in kFontColorPresets) tryParseHexColor(hex)!];
    if (fixed.contains(_current)) return;
    final added = await ref
        .read(customFontColorsProvider.notifier)
        .addColor(_current);
    if (!added && mounted) {
      _bannerTimer = showAutoDismissBanner(
        context,
        message: widget.strings.settingsCustomColorLimitReachedTemplate(
          kMaxCustomFontColors,
        ),
        previousTimer: _bannerTimer,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final custom = ref.watch(customFontColorsProvider);
    final presets = [
      for (final hex in kFontColorPresets)
        (hex: hex, color: tryParseHexColor(hex)!, isCustom: false),
      // 固定プリセットと同じ色の登録色は、並べない（同じカラーコードを2つ出さない）。
      for (final color in custom)
        if (!kFontColorPresets.any((hex) => tryParseHexColor(hex) == color))
          (
            hex: color.toHexString().replaceFirst('#', ''),
            color: color,
            isCustom: true,
          ),
    ];
    final title = Text(strings.workshopFontColorLabel);
    final content = SizedBox(
      width: 360,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BlockFieldFrame(
            label: isKinariTheme(context) ? strings.settingsColorCode : null,
            child: ClearableTextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9a-fA-F]')),
                LengthLimitingTextInputFormatter(8),
              ],
              decoration: InputDecoration(
                labelText: isKinariTheme(context)
                    ? null
                    : strings.settingsColorCode,
                prefixText: '#',
                hintText: 'FFFFFF',
                errorText: _errorText,
                counterText: '',
                filled: isKinariTheme(context) ? false : null,
                border: isKinariTheme(context) ? InputBorder.none : null,
                enabledBorder: isKinariTheme(context) ? InputBorder.none : null,
                focusedBorder: isKinariTheme(context) ? InputBorder.none : null,
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HoneycombColorButton(
                      current: _current,
                      onPicked: (picked) => _selectPreset(
                        picked,
                        picked.toHexString().replaceFirst('#', ''),
                      ),
                    ),
                    CopyIconButton(
                      textBuilder: () => hexCopyText(_controller.text),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add),
                      tooltip: '',
                      onPressed: _register,
                    ),
                  ],
                ),
              ),
              onChanged: _onChanged,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            strings.settingsColorPresets,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final entry in presets)
                PresetColorSwatch(
                  hex: entry.hex,
                  selected: entry.color == _current,
                  onTap: () => _selectPreset(entry.color, entry.hex),
                  onLongPress: entry.isCustom
                      ? () async {
                          final confirmed = await confirmDeletePresetColor(
                            context,
                            strings,
                          );
                          if (!confirmed) return;
                          await ref
                              .read(customFontColorsProvider.notifier)
                              .removeColor(entry.color);
                        }
                      : null,
                ),
            ],
          ),
        ],
      ),
    );
    return isGlass
        ? GlassAlertDialog(title: title, content: content)
        : KeyboardAlertDialog(title: title, content: content);
  }
}
