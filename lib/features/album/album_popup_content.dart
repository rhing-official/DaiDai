import '../../utils/media_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/strings.dart';
import '../../models/album.dart';
import '../../models/app_ui_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/repository_providers.dart';
import '../../theme/popup_surface_colors.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../widgets/glass/glass_surface.dart';
import '../chat/button_anchored_menu.dart';
import '../../widgets/dialog_keyboard_shortcuts.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/clearable_text_field.dart';
import '../../theme/slant/slant_theme.dart';

/// アルバムボタンの真下にアルバム一覧をポップアップ表示する（2026-08-30、
/// `chat_screen.dart`のピン留めポップアップ（`_openPinnedMessagesPopup`/
/// `_PinnedMessagesPopupContent`）と同じ構成に合わせた、ユーザー指示による
/// 変更）。フルスクリーン遷移だった`AlbumListScreen`を置き換え、位置計算
/// 済みの[position]の元で`showMenu`を開き、選ばれたアルバムを返す
/// （呼び出し元がそれを使って`AlbumDetailScreen`へ遷移する）。
Future<Album?> showAlbumPopup(
  BuildContext context, {
  required RelativeRect position,
  GlobalKey? anchorKey,
  required bool isDm,
  required String conversationId,
  required String roomId,
  required String currentUserId,
}) {
  return showAnchoredMenu<Album>(
    context: context,
    position: position,
    anchorKey: anchorKey,
    color: Colors.transparent,
    shadowColor: Colors.transparent,
    elevation: 0,
    items: [
      PopupMenuItem<Album>(
        enabled: false,
        padding: EdgeInsets.zero,
        // メニューは呼び出し元の外のルートに描かれる為、呼び出し元と同じ
        // プロバイダーの範囲（使い方ガイドの練習用の画面など）を引き継ぐ。
        child: UncontrolledProviderScope(
          container: ProviderScope.containerOf(context),
          child: _AlbumPopupContent(
            isDm: isDm,
            conversationId: conversationId,
            roomId: roomId,
            currentUserId: currentUserId,
          ),
        ),
      ),
    ],
  );
}

class _AlbumPopupContent extends ConsumerStatefulWidget {
  const _AlbumPopupContent({
    required this.isDm,
    required this.conversationId,
    required this.roomId,
    required this.currentUserId,
  });

  final bool isDm;
  final String conversationId;
  final String roomId;
  final String currentUserId;

  @override
  ConsumerState<_AlbumPopupContent> createState() => _AlbumPopupContentState();
}

class _AlbumPopupContentState extends ConsumerState<_AlbumPopupContent> {
  late final Stream<List<Album>> _albumsStream = ref
      .read(albumRepositoryProvider)
      .watchAlbums(
        isDm: widget.isDm,
        conversationId: widget.conversationId,
        roomId: widget.roomId,
      );

  Future<void> _createAlbum() async {
    final strings = ref.read(appStringsProvider);
    final controller = TextEditingController();
    final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
    final name = await showAppDialog<String>(
      context: context,
      builder: (dialogContext) {
        final title = Text(strings.albumCreateDialogTitle);
        final content = ClearableTextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: strings.albumNameFieldHint),
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value.trim()),
        );
        final actions = [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(strings.commonCreate),
          ),
        ];
        return isGlass
            ? GlassAlertDialog(title: title, content: content, actions: actions)
            : KeyboardAlertDialog(
                fillWidth: true,
                title: title,
                content: content,
                actions: actions,
              );
      },
    );
    if (name == null || name.isEmpty) return;
    await ref
        .read(albumRepositoryProvider)
        .createAlbum(
          isDm: widget.isDm,
          conversationId: widget.conversationId,
          roomId: widget.roomId,
          name: name,
          createdBy: widget.currentUserId,
        );
  }

  Future<void> _deleteAlbum(Album album) async {
    final strings = ref.read(appStringsProvider);
    final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (_) {
        final title = Text(strings.albumDeleteConfirmTitle);
        final content = Text(strings.albumDeleteConfirmMessage);
        final actions = [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            // colorScheme.errorはダークテーマ下でコントラストが不十分に
            // なるため固定の濃い赤にする（CLAUDE.md記載の既存の教訓）。
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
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
    if (confirmed != true) return;
    await ref
        .read(albumRepositoryProvider)
        .deleteAlbum(
          isDm: widget.isDm,
          conversationId: widget.conversationId,
          roomId: widget.roomId,
          albumId: album.albumId,
        );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final brightness = Theme.of(context).brightness;
    final uiStyle = ref.watch(appUiStyleProvider);
    final onInverse = popupCardForeground(context, brightness, uiStyle);

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.photo_library_outlined, size: 16, color: onInverse),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                strings.albumListTitle,
                style: TextStyle(color: onInverse, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              icon: Icon(Icons.add, size: 20, color: onInverse),
              tooltip: '',
              onPressed: _createAlbum,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
        const SizedBox(height: 8),
        StreamBuilder<List<Album>>(
          stream: _albumsStream,
          builder: (context, snapshot) {
            final albums = snapshot.data ?? const <Album>[];
            if (albums.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  strings.albumListEmptyMessage,
                  style: TextStyle(color: onInverse),
                ),
              );
            }
            return ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final album in albums)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _AlbumPopupCard(
                          album: album,
                          uiStyle: uiStyle,
                          strings: strings,
                          onTap: () => Navigator.of(context).pop(album),
                          onDelete: () => _deleteAlbum(album),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );

    final padded = Padding(padding: const EdgeInsets.all(12), child: content);

    return SizedBox(
      width: 300,
      child: Container(
        decoration: popupCardDecoration(context, brightness, uiStyle),
        child: padded,
      ),
    );
  }
}

/// ポップアップ内のアルバム1件分のカード。`_PinnedMessageCard`
/// （`chat_screen.dart`）と同じ見た目の構成（カード本体タップで選択・
/// 右上にゴミ箱ボタン）。改名機能は2026-09-07に廃止した（このメニュー
/// 以外に改名する手段が無かった為、ゴミ箱ボタン直接配置への統一と
/// あわせてユーザー指示により削除）。アルバムの削除は寄合の全メンバーが
/// 対等（firestore.rules参照、ノート・投票と異なり作成者限定ではない）
/// ため、[onDelete]は常に渡される。
class _AlbumPopupCard extends StatelessWidget {
  const _AlbumPopupCard({
    required this.album,
    required this.uiStyle,
    required this.strings,
    required this.onTap,
    required this.onDelete,
  });

  final Album album;
  final AppUiStyle uiStyle;
  final Strings strings;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isGlass = uiStyle == AppUiStyle.glass;
    final brightness = Theme.of(context).brightness;
    final onInverse = popupCardForeground(context, brightness, uiStyle);
    final coverUrl = album.coverThumbnailUrl;

    final body = Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 32, 10),
      child: Row(
        children: [
          appClipRRect(
            context,
            borderRadius: BorderRadius.circular(6),
            child: coverUrl != null
                ? Image(
                    image: cachedNetworkImage(coverUrl),
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                  )
                : Container(
                    width: 40,
                    height: 40,
                    color: onInverse.withValues(alpha: 0.12),
                    child: Icon(Icons.photo_library_outlined, color: onInverse),
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  album.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: onInverse,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  strings.albumItemCountLabel(album.itemCount),
                  style: TextStyle(
                    color: onInverse.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final card = isGlass
        ? GlassSurface(
            variant: GlassVariant.card,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              customBorder: appInkShape(context, BorderRadius.circular(12)),
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: body,
            ),
          )
        : Material(
            color: onInverse.withValues(alpha: 0.08),
            shape: appRoundShape(context, BorderRadius.circular(12)),
            child: InkWell(
              customBorder: appInkShape(context, BorderRadius.circular(12)),
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: body,
            ),
          );

    return Stack(
      children: [
        card,
        Positioned(
          top: 4,
          right: 4,
          child: InkWell(
            customBorder: appCircle(context),
            onTap: onDelete,
            child: Container(
              width: 22,
              height: 22,
              decoration: appBoxDecoration(
                context,
                shape: BoxShape.circle,
                color: onInverse.withValues(alpha: 0.15),
              ),
              child: Icon(Icons.delete_outline, size: 14, color: onInverse),
            ),
          ),
        ),
      ],
    );
  }
}
