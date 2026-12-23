import '../../widgets/preserved_motion.dart';
import '../../theme/block/block_theme.dart';
import '../../theme/kinari/kinari_theme.dart';
import '../../widgets/kinari_surface.dart';
import 'dart:typed_data';

import 'package:camera/camera.dart' show availableCameras;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/strings.dart';
import '../../models/app_ui_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../theme/gekiga/gekiga_colors.dart';
import '../../theme/popup_surface_colors.dart';
import '../../models/message.dart';
import '../../utils/camera_presence/camera_presence.dart';
import '../../utils/drag_menu_geometry.dart';
import '../../widgets/transitioned_overlay.dart';
import '../../widgets/gekiga/gekiga_icon_badge.dart';
import '../../models/image_send_quality.dart';
import '../../l10n/attachment_quality_strings.dart';
import '../../utils/attachment_kind.dart';
import 'camera_capture_screen.dart';
import '../../theme/slant/slant_theme.dart';

/// 選択済みの添付データ（`ChatScreen.onSendAttachment`に渡す）。
class PickedAttachment {
  const PickedAttachment({
    required this.bytes,
    required this.fileName,
    required this.contentType,
    this.syncId,
    this.quality = ImageSendQuality.standard,
  });

  final Uint8List bytes;
  final String fileName;

  /// file | image | video
  final String contentType;

  /// 入力欄の下書きとして、他の端末へ同期済みの時の、ファイルのid（`DraftFile.id`、2026-11-27）。
  /// 同期していない（上限を超える、同期がオフ）時は`null`。
  final String? syncId;

  /// 画像の送信品質。極みの人だけ、標準以外になる。
  final ImageSendQuality quality;

  PickedAttachment withSyncId(String id) => PickedAttachment(
    bytes: bytes,
    fileName: fileName,
    contentType: contentType,
    syncId: id,
    quality: quality,
  );

  PickedAttachment withQuality(ImageSendQuality value) => PickedAttachment(
    bytes: bytes,
    fileName: fileName,
    contentType: contentType,
    syncId: syncId,
    quality: value,
  );
}

enum _AttachmentMenuItem { file, media, capture, scheduleList }

/// ポインター位置がこの距離未満しか動かないまま指が離れた場合、
/// 「押した瞬間にポップアップを開くだけの単純なタップ」とみなし、
/// メニューを閉じずに開いたままにする（続けて項目を個別にタップして
/// 選べるようにする為）。これを超えて動いた場合のみ、長押しメニューと
/// 同じ「指を離さず滑らせて選ぶ」ドラッグ選択として扱う。
const double _tapSlop = 12.0;

/// メッセージ入力欄の＋ボタン。押すと即座に（長押し不要）直ぐ上にポップアップが
/// 開き、「ファイル・画像・動画・撮影」の4項目から選べる（技術仕様書5.6参照、
/// 2026-08-10追加）。項目選択は、メッセージの長押しメニュー
/// （`_MessageBubbleTapArea`、chat_screen.dart）と同じ「指を触れたまま
/// スワイプして選ぶ」ドラッグ選択にも対応する（[DragMenuGeometry]を共有）。
/// メニューが開いた状態で項目を個別にタップして選ぶ通常の操作にも対応する
/// （各項目自体が[InkWell]を持つため）。
class AttachmentPopupButton extends StatefulWidget {
  const AttachmentPopupButton({
    required this.strings,
    required this.isGekiga,
    required this.onPicked,
    this.onScheduleList,
    this.scheduleListLabel,
    super.key,
  });

  final Strings strings;

  /// 劇画スタイル選択時、他のモノクロボックス意匠（寄合追加ボタン等）と
  /// 統一感を持たせる為、アイコンを[GekigaIconBadge]に差し替える
  /// （2026-08-10追加）。ドラッグ選択のジオメトリ計算・ポップアップメニュー
  /// 自体の見た目はスタイル分岐しない。
  final bool isGekiga;

  /// 選ばれた添付（複数選択に対応、1件のこともある、2026-10-16変更）。
  /// 上限（[kMaxMultiAttachments]）の切り詰めは呼び出し側が行う。
  final void Function(List<PickedAttachment> attachments) onPicked;

  /// 送信予定（2026-11-10）。「送信予定の一覧」の項目を足す。nullなら出さない。
  final VoidCallback? onScheduleList;
  final String? scheduleListLabel;

  @override
  State<AttachmentPopupButton> createState() => _AttachmentPopupButtonState();
}

class _AttachmentPopupButtonState extends State<AttachmentPopupButton> {
  final _highlightIndex = ValueNotifier<int>(-1);
  TransitionedOverlayHandle? _overlay;
  DragMenuGeometry? _geometry;
  List<({_AttachmentMenuItem item, String label, IconData icon})> _items =
      const [];
  Offset? _pointerDownPosition;

  /// 端末にカメラがあるか（2026-10-31追加）。無ければメニューから撮影を外す。
  /// 確認出来るまで・確認に失敗した時は、従来どおり表示する。
  static Future<bool>? _hasCameraFuture;
  bool _hasCamera = true;

  static Future<bool> _detectCamera() async {
    if (kIsWeb) return await webHasCamera() ?? true;
    try {
      return (await availableCameras()).isNotEmpty;
    } catch (_) {
      return true;
    }
  }

  @override
  void initState() {
    super.initState();
    _hasCameraFuture ??= _detectCamera();
    _hasCameraFuture!.then((has) {
      if (mounted) _hasCamera = has;
    });
  }

  @override
  void dispose() {
    _removeOverlay(immediate: true);
    _highlightIndex.dispose();
    super.dispose();
  }

  /// メニューを閉じる。閉じる動き（アプリの画面遷移の設定に従う、2026-11-21）を再生して
  /// から取り除く。`dispose`の中など、動きを待てない時は[immediate]で直ちに取り除く。
  void _removeOverlay({bool immediate = false}) {
    _geometry = null;
    if (immediate) {
      // 動き中のメニューが、破棄した強調の通知を触らないよう、直ちに外す。
      _overlay?.removeNow();
      _overlay = null;
    } else {
      // 閉じ始めても参照は保つ（動きの間に破棄された時、直ちに外す為）。
      _overlay?.close();
    }
  }

  List<({_AttachmentMenuItem item, String label, IconData icon})> _buildItems(
    Strings strings,
  ) {
    return [
      (
        item: _AttachmentMenuItem.file,
        label: strings.chatAttachFile,
        icon: Icons.attach_file,
      ),
      // スマホだけ、OSの写真選択（サムネイル付き）を、書類の選択とは別に出す。PC・Webは、
      // OSのファイル選択が1つだけで、写真ライブラリの仕組みが無いので、「ファイル」に統合する。
      // どちらから選んでも、画像・動画は拡張子と中身で、画像・動画として送る（2026-12-04）。
      if (_isPhone)
        (
          item: _AttachmentMenuItem.media,
          label: ProviderScope.containerOf(
            context,
          ).read(attachmentQualityStringsProvider).photosAndVideos,
          icon: Icons.photo_library_outlined,
        ),
      if (_hasCamera)
        (
          item: _AttachmentMenuItem.capture,
          label: strings.chatAttachCapture,
          icon: Icons.photo_camera_outlined,
        ),
      if (widget.onScheduleList != null)
        (
          item: _AttachmentMenuItem.scheduleList,
          label: widget.scheduleListLabel ?? strings.scheduledListTitle,
          icon: Icons.event_note_outlined,
        ),
    ];
  }

  Future<void> _handleSelection(_AttachmentMenuItem? item) async {
    if (!mounted || item == null) return;
    switch (item) {
      case _AttachmentMenuItem.file:
        await _pickFile();
      case _AttachmentMenuItem.media:
        await _pickMedia();
      case _AttachmentMenuItem.capture:
        await _openCamera();
      case _AttachmentMenuItem.scheduleList:
        widget.onScheduleList?.call();
    }
  }

  /// スマホ（ブラウザ含む）か。Android・iOSで判定する。
  bool get _isPhone =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  /// 選んだファイルを、画像・動画・ファイルに振り分けて、送信前のトレイへ渡す。
  Future<List<PickedAttachment>> _classify(
    List<({Uint8List bytes, String name, String? mimeType})> files,
  ) async => [
    for (final f in files)
      PickedAttachment(
        bytes: f.bytes,
        fileName: f.name,
        contentType: classifyAttachmentKind(
          fileName: f.name,
          bytes: f.bytes,
          mimeType: f.mimeType,
        ),
      ),
  ];

  Future<void> _pickFile() async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return;
    final picked = await _classify([
      for (final file in files)
        (bytes: await file.readAsBytes(), name: file.name, mimeType: null),
    ]);
    widget.onPicked(picked);
  }

  /// 写真・動画の複数選択（スマホ）。`image_picker`には画像と動画をまとめて複数選べる
  /// `pickMultipleMedia`を使い、種別は拡張子・MIME・中身で判定する。
  Future<void> _pickMedia() async {
    final picked = await ImagePicker().pickMultipleMedia(
      limit: kMaxMultiAttachments,
    );
    if (picked.isEmpty) return;
    final files = <({Uint8List bytes, String name, String? mimeType})>[];
    for (final file in picked) {
      files.add((
        bytes: await file.readAsBytes(),
        name: file.name,
        mimeType: file.mimeType,
      ));
    }
    widget.onPicked(await _classify(files));
  }

  Future<void> _openCamera() async {
    if (!mounted) return;
    final captured = await Navigator.of(context).push<CapturedMedia>(
      AppMaterialPageRoute(builder: (_) => const CameraCaptureScreen()),
    );
    if (captured == null) return;
    widget.onPicked([
      PickedAttachment(
        bytes: captured.bytes,
        fileName: captured.fileName,
        contentType: captured.isVideo ? 'video' : 'image',
      ),
    ]);
  }

  void _onPointerDown(PointerDownEvent event) {
    // メッセージ入力欄で文字入力中にこのボタンを押した場合、既に開いている
    // ソフトウェアキーボードをまず閉じる。開いたままだとレイアウトが
    // 変化し、この直後に計算するポップアップの表示位置がズレてしまう
    // （2026-08-10追加、＋ボタンでキーボードが開いてポップアップの位置が
    // おかしくなる不具合の対策）。
    FocusScope.of(context).unfocus();
    _pointerDownPosition = event.position;
    final items = _buildItems(widget.strings);
    final colorScheme = Theme.of(context).colorScheme;
    final overlayBox =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final screenSize = overlayBox.size;
    final textStyle = Theme.of(context).textTheme.bodyLarge!;
    final textScaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);

    const hPad = 16.0;
    var maxLabelWidth = 0.0;
    for (final item in items) {
      final painter = TextPainter(
        text: TextSpan(text: item.label, style: textStyle),
        textDirection: direction,
        textScaler: textScaler,
      )..layout();
      if (painter.width > maxLabelWidth) maxLabelWidth = painter.width;
    }
    // アイコン（20）と間隔（12）の分を足す。
    final menuWidth = (maxLabelWidth + hPad * 2 + 32).clamp(140.0, 280.0);
    final menuHeight = kDragMenuItemHeight * items.length;

    // ポップアップは＋ボタンのすぐ上に開く（技術仕様書5.6参照）。
    const screenPad = 8.0;
    final left = event.position.dx.clamp(
      screenPad,
      screenSize.width - menuWidth - screenPad,
    );
    final top = (event.position.dy - menuHeight - 8).clamp(
      screenPad,
      screenSize.height - menuHeight - screenPad,
    );

    final geometry = DragMenuGeometry(
      left: left,
      top: top,
      width: menuWidth,
      itemCount: items.length,
    );
    _items = items;
    _geometry = geometry;
    _highlightIndex.value = -1;

    // 文字・アイコンはアクセントカラーにせず、UIスタイルごとの固定色（他のポップアップと共通）。
    final uiStyle = ProviderScope.containerOf(context).read(appUiStyleProvider);
    final brightness = Theme.of(context).brightness;
    final fg = popupCardForeground(context, brightness, uiStyle);
    final highlightColor = uiStyle == AppUiStyle.gekiga
        ? GekigaColors.onPanel.withValues(alpha: 0.2)
        : colorScheme.primary.withValues(alpha: 0.15);

    _overlay = showTransitionedOverlayHandle(
      Overlay.of(context),
      builder: (overlayContext, _) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _removeOverlay,
              child: const ColoredBox(color: Colors.transparent),
            ),
          ),
          Positioned(
            left: geometry.left,
            top: geometry.top,
            width: geometry.width,
            height: geometry.height,
            child: DecoratedBox(
              decoration: popupCardDecoration(context, brightness, uiStyle),
              child: appClipRRect(
                context,
                borderRadius: BorderRadius.circular(14),
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: appBoxDecoration(
                    context,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: popupCardBorder(brightness, uiStyle),
                      width: uiStyle == AppUiStyle.block
                          ? BlockTheme.borderWidth
                          : 1,
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: ValueListenableBuilder<int>(
                      valueListenable: _highlightIndex,
                      builder: (_, highlighted, _) => Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < items.length; i++)
                            InkWell(
                              // 押したまま項目へなぞる間も、指の形にする（2026-12-14）。
                              mouseCursor: SystemMouseCursors.click,
                              onTap: () {
                                _removeOverlay(immediate: true);
                                _handleSelection(items[i].item);
                              },
                              child: Container(
                                height: kDragMenuItemHeight,
                                alignment: AlignmentDirectional.centerStart,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: hPad,
                                ),
                                color: i == highlighted
                                    ? highlightColor
                                    : Colors.transparent,
                                child: Row(
                                  children: [
                                    Icon(items[i].icon, size: 20, color: fg),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        items[i].label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textStyle.copyWith(color: fg),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onPointerMove(PointerMoveEvent event) {
    final geometry = _geometry;
    if (geometry == null) return;
    _highlightIndex.value = geometry.hitTest(event.position);
  }

  void _onPointerUp(PointerUpEvent event) {
    final downPosition = _pointerDownPosition;
    _pointerDownPosition = null;
    // 殆ど動かずに指が離れた場合は「押した瞬間に開くだけの単純な
    // タップ」とみなし、メニューを閉じずに開いたままにする。続けて項目を
    // 個別にタップして選べるようにするため（各項目のInkWellが処理する）。
    if (downPosition != null &&
        (event.position - downPosition).distance < _tapSlop) {
      _highlightIndex.value = -1;
      return;
    }

    final geometry = _geometry;
    final items = _items;
    _removeOverlay(immediate: true);
    if (geometry == null) return;
    final index = geometry.hitTest(event.position);
    if (index < 0) return;
    _highlightIndex.value = -1;
    _handleSelection(items[index].item);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      // 送信ボタン（chat_screen.dartのIcons.send）とタップ領域の大きさを
      // 揃える為のpadding。
      child: widget.isGekiga
          ? const Padding(
              padding: EdgeInsets.all(6),
              child: GekigaIconBadge(icon: Icons.add, size: 32),
            )
          : isBlockTheme(context)
          // 版画: 太枠と硬い影の箱に＋（タップは外側のListenerが受ける）。
          ? Padding(
              padding: const EdgeInsets.all(6),
              child: blockIconButton(context, icon: Icons.add, size: 32),
            )
          : isKinariTheme(context)
          // 紙肌: 浮いた丸に＋（タップは外側のListenerが受ける）。
          ? Padding(
              padding: const EdgeInsets.all(6),
              child: KinariInsetCircle(
                color: Theme.of(context).colorScheme.surface,
                lineColor: Theme.of(context).colorScheme.onSurface,
                size: 36,
                child: Icon(
                  Icons.add,
                  size: 22,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            )
          : Padding(
              // 周りの丸は付けず、大きい＋だけにする（2026-10-31）。タップ領域の
              // 大きさは送信ボタンと同じ（32+8*2=48）。
              padding: const EdgeInsets.all(8),
              child: Icon(
                Icons.add,
                size: 32,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
    );
  }
}
