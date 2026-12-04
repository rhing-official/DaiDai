import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../l10n/strings.dart';
import '../../theme/block/block_theme.dart';
import '../../utils/attachment_kind.dart';
import '../../widgets/blurred_viewer_route.dart';
import '../../widgets/media_viewer_screen.dart';
import '../../l10n/attachment_quality_strings.dart';
import '../../models/image_send_quality.dart';
import 'attachment_popup_button.dart';

/// 送信前の添付のトレイ（2026-10-31追加）。画像・動画・撮影で選んだものは、直ぐ送らず
/// 入力欄の上の吹き出しにサムネイルで並べ、×で外す・タップで拡大（画像のみ）
/// が出来る。送るのは入力欄の送信ボタン・送信キー（Enter等）で、トレイが先、入力欄の文字が
/// 後の別メッセージになる。
class PendingAttachmentTray extends StatefulWidget {
  const PendingAttachmentTray({
    required this.attachments,
    required this.strings,
    required this.onRemove,
    required this.onRemoveMany,
    this.enabled = true,
    this.isGekiga = false,
    this.isGlass = false,
    this.onViewerClosed,
    this.onQualityChanged,
    this.qualityStrings,
    super.key,
  });

  final List<PickedAttachment> attachments;
  final Strings strings;
  final ValueChanged<int> onRemove;

  /// 選んだものをまとめて外す（左上の丸いチェックで複数選択）。
  final ValueChanged<List<PickedAttachment>> onRemoveMany;

  /// 送信中などで操作出来ない間はfalse。
  final bool enabled;

  /// 劇画スタイルは、呼び出し側が手描き風の白い箱（入力欄と同じ）で包むため、ここでは
  /// 面を描かず、文字を黒にする。
  final bool isGekiga;

  /// ガラススタイルは、トレイ自身の面を持たずサムネイルだけを並べる。
  final bool isGlass;

  /// 拡大ビューアを閉じた時（入力欄へフォーカスを戻すため）。
  final VoidCallback? onViewerClosed;

  /// 画像の送信品質を、この送信の分だけ変える（極みの人にだけ渡す。nullなら切り替えを出さない）。
  final ValueChanged<ImageSendQuality>? onQualityChanged;
  final AttachmentQualityStrings? qualityStrings;

  @override
  State<PendingAttachmentTray> createState() => _PendingAttachmentTrayState();
}

class _PendingAttachmentTrayState extends State<PendingAttachmentTray> {
  static const double _thumbSize = 96;

  /// 選択中の添付（同じインスタンスで見分ける）。
  final List<PickedAttachment> _selected = [];

  List<PickedAttachment> get attachments => widget.attachments;
  Strings get strings => widget.strings;
  bool get enabled => widget.enabled;
  bool get isGekiga => widget.isGekiga;

  void _toggle(PickedAttachment a) {
    setState(() {
      if (_selected.any((s) => identical(s, a))) {
        _selected.removeWhere((s) => identical(s, a));
      } else {
        _selected.add(a);
      }
    });
  }

  void _deleteSelected() {
    final items = List<PickedAttachment>.of(_selected);
    setState(_selected.clear);
    widget.onRemoveMany(items);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final borderColor = isGekiga ? Colors.black : colorScheme.outlineVariant;
    // 外れたり差し替わったりしたものは、選択から外す。
    _selected.removeWhere((s) => !attachments.any((a) => identical(a, s)));
    final textColor = isGekiga ? Colors.black : colorScheme.onSurface;
    final bar = _selected.isEmpty
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Text(
                  strings.chatPendingTraySelectedCount(_selected.length),
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(color: textColor),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(_selected.clear),
                  child: Text(strings.chatPendingTrayClearSelection),
                ),
                const SizedBox(width: 4),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: enabled ? _deleteSelected : null,
                  child: Text(strings.chatPendingTrayDeleteSelected),
                ),
              ],
            ),
          );
    final list = SizedBox(
      height: _thumbSize + (isBlockTheme(context) ? 14 : 8),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: attachments.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) => _Thumb(
          attachment: attachments[index],
          size: _thumbSize,
          borderColor: borderColor,
          removeTooltip: strings.chatPendingTrayRemoveTooltip,
          onRemove: enabled ? () => widget.onRemove(index) : null,
          selected: _selected.any((s) => identical(s, attachments[index])),
          selectLabel: strings.chatPendingTraySelectLabel,
          onToggleSelect: enabled ? () => _toggle(attachments[index]) : null,
          onOpen: attachments[index].contentType == 'image'
              ? () => _openViewer(context, index)
              : null,
        ),
      ),
    );
    final firstImage = attachments
        .where((a) => a.contentType == 'image' && !isSvgFileName(a.fileName))
        .firstOrNull;
    final qualityRow =
        (widget.onQualityChanged == null ||
            widget.qualityStrings == null ||
            firstImage == null)
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 2),
            child: Row(
              children: [
                Text(
                  widget.qualityStrings!.trayLabel,
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(color: textColor),
                ),
                const SizedBox(width: 8),
                for (final q in ImageSendQuality.values) ...[
                  ChoiceChip(
                    label: Text(widget.qualityStrings!.nameOf(q)),
                    selected: firstImage.quality == q,
                    onSelected: enabled
                        ? (_) => widget.onQualityChanged!(q)
                        : null,
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          );
    final content = (bar == null && qualityRow == null)
        ? list
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [?bar, list, ?qualityRow],
          );
    if (isGekiga) return content;
    // フラット・ガラスは、トレイ自身の面を持たずサムネイルだけを並べる（入力欄エリアの
    // 背景がそのまま背景になる。ガラスは不透明な面を重ねると透け感が消える、2026-11-01）。
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: content,
    );
  }

  /// 画像だけを順にめくって拡大して見る（動画は拡大に対応しない）。
  void _openViewer(BuildContext context, int index) {
    final images = [
      for (final a in attachments)
        if (a.contentType == 'image') a,
    ];
    final initial = images.indexOf(attachments[index]);
    // メッセージ画面から開いた時と同じビューア（[MediaViewerScreen]）を使う。
    Navigator.of(context)
        .push(
          blurredViewerRoute(
            (_) => MediaViewerScreen(
              items: [
                for (var i = 0; i < images.length; i++)
                  MediaViewerItem(
                    id: 'pending-$i',
                    url: '',
                    contentType: 'image',
                    fileName: images[i].fileName,
                    bytes: images[i].bytes,
                  ),
              ],
              initialIndex: initial < 0 ? 0 : initial,
            ),
          ),
        )
        .then((_) => widget.onViewerClosed?.call());
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.attachment,
    required this.size,
    required this.borderColor,
    required this.removeTooltip,
    required this.onRemove,
    required this.onOpen,
    required this.selected,
    required this.selectLabel,
    required this.onToggleSelect,
  });

  final PickedAttachment attachment;
  final double size;
  final Color borderColor;
  final String removeTooltip;
  final VoidCallback? onRemove;
  final VoidCallback? onOpen;
  final bool selected;
  final String selectLabel;
  final VoidCallback? onToggleSelect;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isImage = attachment.contentType == 'image';
    // 版画は、サムネイルを太枠と硬い影の箱にする（影の分だけ下に余白を足す）。
    final block = isBlockTheme(context);
    final theme = Theme.of(context);
    final line = BlockTheme.lineColor(theme.brightness);
    return SizedBox(
      width: size + 8,
      height: size + (block ? 14 : 8),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            bottom: block ? 6 : 0,
            width: size,
            height: size,
            child: GestureDetector(
              onTap: onOpen,
              child: DecoratedBox(
                position: DecorationPosition.background,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: block
                      ? BlockTheme.shadow(
                              theme.colorScheme.primary,
                              theme.brightness,
                            )
                            .map(
                              (b) => BoxShadow(
                                color: b.color,
                                offset: const Offset(3, 3),
                              ),
                            )
                            .toList()
                      : null,
                ),
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: block
                        ? Border.all(color: line, width: BlockTheme.borderWidth)
                        : Border.all(color: borderColor),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: isImage && looksLikeSvgBytes(attachment.bytes)
                        ? SvgPicture.memory(attachment.bytes, fit: BoxFit.cover)
                        : isImage
                        ? Image.memory(
                            attachment.bytes,
                            fit: BoxFit.cover,
                            cacheWidth: (size * 2).round(),
                            errorBuilder: (_, _, _) =>
                                _placeholder(colorScheme),
                          )
                        : attachment.contentType == 'video'
                        ? _placeholder(colorScheme, video: true)
                        : _filePlaceholder(context, colorScheme),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            width: 24,
            height: 24,
            child: Semantics(
              button: true,
              checked: selected,
              label: selectLabel,
              child: GestureDetector(
                onTap: onToggleSelect,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: selected
                        ? theme.colorScheme.primary
                        : Colors.black54,
                    shape: BoxShape.circle,
                    border: block
                        ? Border.all(color: line, width: 2)
                        : Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: selected
                      ? Icon(
                          Icons.check,
                          size: 15,
                          color: theme.colorScheme.onPrimary,
                        )
                      : null,
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            width: 24,
            height: 24,
            child: Semantics(
              button: true,
              label: removeTooltip,
              child: GestureDetector(
                onTap: onRemove,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: block ? theme.colorScheme.primary : Colors.black87,
                    shape: BoxShape.circle,
                    border: block
                        ? Border.all(color: line, width: 2)
                        : Border.all(color: Colors.white70),
                  ),
                  child: Icon(
                    Icons.close,
                    size: 14,
                    color: block ? theme.colorScheme.onPrimary : Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// ファイル（画像・動画以外）: ファイルのアイコンとファイル名。
  Widget _filePlaceholder(BuildContext context, ColorScheme colorScheme) {
    return ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.insert_drive_file_outlined,
              color: colorScheme.onSurfaceVariant,
              size: 28,
            ),
            const SizedBox(height: 4),
            Text(
              attachment.fileName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder(ColorScheme colorScheme, {bool video = false}) {
    return ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          video ? Icons.play_circle_outline : Icons.image_outlined,
          color: colorScheme.onSurfaceVariant,
          size: 28,
        ),
      ),
    );
  }
}
