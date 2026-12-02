import 'dart:math' as math;
import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/strings.dart';
import '../../models/app_ui_style.dart';
import '../../models/group.dart';
import '../../models/group_emoji.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/group_emoji_providers.dart';
import '../../providers/kiwami_providers.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/group_emoji_repository.dart';
import '../../services/app_functions.dart';
import '../../utils/auto_dismiss_banner.dart';
import '../../theme/motion.dart';
import '../../widgets/app_dialog.dart';
import '../admin/icon_crop_dialog.dart';
import '../../widgets/custom_emoji_image.dart';
import '../../widgets/dialog_keyboard_shortcuts.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../widgets/clearable_text_field.dart';

/// 広場のカスタム絵文字の管理画面（2026-12-01、広場の設定からのポップアップの中身）。
/// 権限`manageEmojis`を持つ人（長を含む）だけが開ける（呼び出し側で出し分ける）。
/// 一覧・追加・名前の変更・削除と、使っている枠の数（無料20、広場に極みの人がいれば50）。
class GroupEmojiManagePopup extends ConsumerStatefulWidget {
  const GroupEmojiManagePopup({required this.group, super.key});

  final Group group;

  @override
  ConsumerState<GroupEmojiManagePopup> createState() =>
      _GroupEmojiManagePopupState();
}

class _GroupEmojiManagePopupState extends ConsumerState<GroupEmojiManagePopup> {
  bool _busy = false;

  /// 保存中の絵文字のid。追加中は空文字、無ければnull。その行を骨組みで見せる。
  String? _pendingId;

  String get _groupId => widget.group.groupId;

  String _errorMessage(Strings strings, Object error) {
    if (error is AppFunctionsException) {
      switch (error.code) {
        case 'resource-exhausted':
          return strings.emojiErrorFull;
        case 'already-exists':
          return strings.emojiErrorDuplicate;
        case 'permission-denied':
          return strings.emojiErrorNoPermission;
        case 'not-found':
        case 'unimplemented':
        case 'unavailable':
          return strings.emojiErrorUnavailable;
      }
    }
    if (error is EmojiImageException) return error.message;
    // 関数・ルールが本番に無い（未デプロイ）時は、保存の失敗ではなく、準備中として伝える。
    if (error is FirebaseException && error.plugin == 'firebase_storage') {
      if (error.code == 'unauthorized' || error.code == 'unauthenticated') {
        return strings.emojiErrorUnavailable;
      }
    }
    return strings.emojiErrorGeneric;
  }

  Future<String?> _askName(
    Strings strings, {
    required String initial,
    required String title,
    Uint8List? preview,
  }) {
    final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
    return showAppDialog<String>(
      context: context,
      builder: (_) => EmojiNameDialog(
        strings: strings,
        title: title,
        initial: initial,
        preview: preview,
        isGlass: isGlass,
      ),
    );
  }

  /// 選んだ画像のファイル名から、名前の初期値を作る（使えない文字は`_`にする）。
  String _suggestName(String fileName) {
    final base = fileName
        .split('.')
        .first
        .replaceAll(RegExp(r'[^\p{L}\p{N}\p{M}_]', unicode: true), '_');
    final trimmed = base.length > kEmojiNameMaxLength
        ? base.substring(0, kEmojiNameMaxLength)
        : base;
    return trimmed.length >= kEmojiNameMinLength ? trimmed : '';
  }

  Future<void> _add(Strings strings) async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;
    final original = await picked.readAsBytes();
    if (!mounted) return;
    // 使う範囲を、四角の枠の中で選ぶ（トリミング）。決めた範囲を256px四方にして使う。
    final bytes = await showIconCropDialog(
      context,
      original,
      circle: false,
      outputSize: 256,
      texts: IconCropTexts(
        title: strings.emojiCropTitle,
        hint: strings.emojiCropHint,
        changeImage: strings.emojiCropChangeImage,
        cancel: strings.emojiCancelButton,
        confirm: strings.emojiCropConfirm,
      ),
    );
    if (bytes == null || !mounted) return;
    final name = await _askName(
      strings,
      initial: _suggestName(picked.name),
      title: strings.emojiAddButton,
      preview: bytes,
    );
    if (name == null || !mounted) return;
    setState(() {
      _busy = true;
      _pendingId = '';
    });
    try {
      await ref
          .read(groupEmojiRepositoryProvider)
          .createEmoji(groupId: _groupId, name: name, imageBytes: bytes);
    } catch (e) {
      if (mounted) {
        showAutoDismissBanner(context, message: _errorMessage(strings, e));
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _pendingId = null;
        });
      }
    }
  }

  Future<void> _rename(Strings strings, GroupEmoji emoji) async {
    final name = await _askName(
      strings,
      initial: emoji.name,
      title: strings.emojiRenameTitle,
    );
    if (name == null || name == emoji.name || !mounted) return;
    setState(() {
      _busy = true;
      _pendingId = emoji.emojiId;
    });
    try {
      await ref
          .read(groupEmojiRepositoryProvider)
          .renameEmoji(groupId: _groupId, emojiId: emoji.emojiId, name: name);
    } catch (e) {
      if (mounted) {
        showAutoDismissBanner(context, message: _errorMessage(strings, e));
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _pendingId = null;
        });
      }
    }
  }

  Future<void> _delete(Strings strings, GroupEmoji emoji) async {
    final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final title = Text(strings.emojiDeleteButton);
        final content = Text(strings.emojiDeleteConfirm(emoji.name));
        final actions = [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.emojiCancelButton),
          ),
          // 後戻りしにくい確定ボタンは鮮やかな赤（CLAUDE.mdのボタン配色の規約）。
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.emojiDeleteButton),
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
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _pendingId = emoji.emojiId;
    });
    try {
      await ref.read(groupEmojiRepositoryProvider).deleteEmoji(emoji);
    } catch (e) {
      if (mounted) {
        showAutoDismissBanner(context, message: _errorMessage(strings, e));
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _pendingId = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final emojis = ref.watch(groupEmojisProvider(_groupId)).value ?? const [];
    final memberKey = ([...widget.group.memberIds]..sort()).join(',');
    final anyKiwami = ref.watch(conversationHasKiwamiProvider(memberKey));
    final limit = emojiSlotLimit(anyMemberKiwami: anyKiwami);
    final full = emojis.length >= limit;
    final colorScheme = Theme.of(context).colorScheme;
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
                  strings.emojiManageTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              IconButton(
                tooltip: '',
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            strings.emojiSlotsUsed(emojis.length, limit),
            style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
          ),
        ),
        const Divider(height: 1),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              if (emojis.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(child: Text(strings.emojiEmpty)),
                ),
              for (final emoji in emojis)
                if (_pendingId == emoji.emojiId)
                  const _EmojiSkeletonRow()
                else
                  ListTile(
                    leading: CustomEmojiImage(
                      path: emoji.storagePath,
                      size: 32,
                    ),
                    title: Text(':${emoji.name}:'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: '',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: _busy
                              ? null
                              : () => _rename(strings, emoji),
                        ),
                        IconButton(
                          tooltip: '',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: _busy
                              ? null
                              : () => _delete(strings, emoji),
                        ),
                      ],
                    ),
                  ),
              if (_pendingId == '') const _EmojiSkeletonRow(),
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              icon: const Icon(Icons.add),
              label: Text(strings.emojiAddButton),
              onPressed: (_busy || full) ? null : () => _add(strings),
            ),
          ),
        ),
        if (full)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(
              strings.emojiErrorFull,
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

/// 絵文字の名前を入力するダイアログ（2026-12-01）。名前が条件（2〜32文字の英数字と`_`）に
/// 合う時だけ「保存」が押せる。合わない時は、理由を入力欄の下に出す（押せない理由が分かるように）。
class EmojiNameDialog extends StatefulWidget {
  const EmojiNameDialog({
    required this.strings,
    required this.title,
    required this.initial,
    this.preview,
    this.isGlass = false,
    super.key,
  });

  final Strings strings;
  final String title;
  final String initial;
  final Uint8List? preview;
  final bool isGlass;

  @override
  State<EmojiNameDialog> createState() => _EmojiNameDialogState();
}

class _EmojiNameDialogState extends State<EmojiNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _name => _controller.text.trim();

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final name = _name;
        final valid = isValidEmojiName(name);
        // 空・入力途中（1文字）は、まだ急かさない。使えない文字が有る時だけ、理由を出す。
        final showError = name.isNotEmpty && !valid;
        final content = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.preview != null) ...[
              Image.memory(widget.preview!, width: 64, height: 64),
              const SizedBox(height: 12),
            ],
            ClearableTextField(
              controller: _controller,
              autofocus: true,
              maxLength: kEmojiNameMaxLength,
              decoration: InputDecoration(
                labelText: strings.emojiNameLabel,
                helperText: strings.emojiNameHelp,
                helperMaxLines: 3,
                // 下の説明・エラーが「…」で途切れないよう、小さく・3行まで出す。
                helperStyle: const TextStyle(fontSize: 11),
                errorText: showError ? strings.emojiNameInvalid : null,
                errorMaxLines: 3,
                errorStyle: const TextStyle(fontSize: 11),
              ),
              onSubmitted: (_) {
                if (valid) Navigator.of(context).pop(name);
              },
            ),
          ],
        );
        final actions = [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(strings.emojiCancelButton),
          ),
          FilledButton(
            onPressed: valid ? () => Navigator.of(context).pop(name) : null,
            child: Text(strings.emojiSaveButton),
          ),
        ];
        final titleWidget = Text(widget.title);
        return widget.isGlass
            ? GlassAlertDialog(
                title: titleWidget,
                content: content,
                actions: actions,
              )
            : KeyboardAlertDialog(
                fillWidth: true,
                title: titleWidget,
                content: content,
                actions: actions,
              );
      },
    );
  }
}

/// 絵文字の保存中に、その行の代わりに出す骨組み（2026-12-01）。絵文字の画像の四角と、名前の
/// 帯が、文字を打つように左から右へ1コマずつ伸びて現れる（横丁の骨組みと同じ動き）。
class _EmojiSkeletonRow extends StatefulWidget {
  const _EmojiSkeletonRow();

  @override
  State<_EmojiSkeletonRow> createState() => _EmojiSkeletonRowState();
}

class _EmojiSkeletonRowState extends State<_EmojiSkeletonRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!reduceMotion(context)) _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    final still = reduceMotion(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        Widget block(double width, double height, double start, double radius) {
          final p = still
              ? 1.0
              : ((_controller.value - start) / 0.5).clamp(0.0, 1.0);
          // 幅に応じたコマ数で区切り、1文字ずつ増えるように見せる。
          final steps = math.max(4, (width / 9).round());
          final w = p >= 1 ? width : width * ((p * steps).floor() / steps);
          return SizedBox(
            width: width,
            height: height,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: w,
                height: height,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(radius),
                ),
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              block(32, 32, 0, 8),
              const SizedBox(width: 16),
              block(140, 16, 0.12, 6),
              const Spacer(),
              block(24, 24, 0.24, 12),
              const SizedBox(width: 16),
              block(24, 24, 0.3, 12),
            ],
          ),
        );
      },
    );
  }
}
