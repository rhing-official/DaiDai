import 'sticker_image.dart';
import '../utils/forward_icon.dart';
import '../utils/attachment_kind.dart';
import '../utils/media_cache.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'dart:async';

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../models/slide_transition_style.dart';
import '../theme/motion.dart' show activeSlideTransitionStyle;
import '../utils/fullscreen/fullscreen.dart';
import '../features/chat/forward_target_dialog.dart';
import '../providers/repository_providers.dart';
import '../utils/auto_dismiss_banner.dart';
import '../utils/forward_message.dart';
import '../utils/share_attachment.dart';
import 'swipe_gestures.dart' show PinchPriorityPageView, ZoomReporter;
import 'video_thumbnail.dart';
import '../l10n/strings.dart';
import 'blurred_viewer_route.dart';
import 'share_progress.dart';
import '../utils/download_url.dart';
import 'confirm_download_dialog.dart';
import 'viewer_nav_arrows.dart';
import '../theme/slant/slant_theme.dart';

/// [MediaViewerScreen]で表示する画像・動画1件分（2026-09-07追加、
/// `chat_screen.dart`の`_MediaViewerScreen`から`Message`依存を取り除いて
/// 切り出した共有ウィジェット）。メッセージの添付ファイルにも投票の選択肢
/// 添付にも使えるよう、表示に必要な最小限の3フィールドのみを持つ。
/// [contentType]は'image'|'video'。
class MediaViewerItem {
  const MediaViewerItem({
    required this.id,
    required this.url,
    required this.contentType,
    this.fileName,
    this.bytes,
    this.thumbnailUrl,
    this.playbackUrl,
  });

  final String id;
  final String url;
  final String contentType;

  /// 送信時のファイル名（ダウンロードの確認ダイアログに出す）。分からなければ
  /// null（[mediaDownloadFileName]がURL等から補う）。
  final String? fileName;

  /// 送信前の画像のバイト列（送信前のトレイの拡大表示用、2026-10-31）。あれば[url]ではなく
  /// これを表示する。サーバーにまだ無い為、ダウンロード・共有は何もしない。
  final Uint8List? bytes;

  /// 動画のサムネイル画像（あれば）。「吸い込み」の開閉中、実物の動画の代わりに
  /// 縮む静止画として出す（2026-11-05）。
  final String? thumbnailUrl;

  /// 動画の再生用の軽い版のURL（2026-11-08、サーバーが重い動画にだけ作る）。あれば
  /// 再生にはこれを使い、ダウンロード・共有・外部アプリで開く時は元の[url]のまま。
  final String? playbackUrl;
}

/// ダウンロード確認に出すファイル名。[MediaViewerItem.fileName]があればそれ、
/// 無ければURLの末尾のパス部分（Firebase StorageのURLは`%2F`区切りで、復号した
/// 最後の要素）、それも取れなければ種類に応じた既定名（image/video）。
String mediaDownloadFileName(MediaViewerItem item) {
  final given = item.fileName;
  if (given != null && given.isNotEmpty) return given;
  final segments = Uri.tryParse(item.url)?.pathSegments ?? const <String>[];
  if (segments.isNotEmpty) {
    final last = segments.last.split('/').last;
    if (last.isNotEmpty) return last;
  }
  return item.contentType == 'video' ? 'video' : 'image';
}

/// [MediaViewerScreen]を開く（2026-09-07追加）。動画再生非対応環境
/// （Linux/Windows、[videoPlaybackSupported]参照）で対象が動画の場合は
/// ビューアを開かず`launchUrl`で外部アプリに委譲する（以前
/// `chat_screen.dart`の添付タップハンドラと`media_fullscreen_viewer.dart`の
/// `showMediaFullscreenViewer`にそれぞれ個別実装されていた同一ロジックを
/// ここに統一した）。
Future<void> openMediaViewer(
  BuildContext context, {
  required List<MediaViewerItem> items,
  required int initialIndex,
}) {
  final target = items[initialIndex.clamp(0, items.length - 1)];
  if (target.contentType == 'video' && !videoPlaybackSupported) {
    return launchUrl(
      Uri.parse(target.url),
      mode: LaunchMode.externalApplication,
    );
  }
  return Navigator.of(context).push(
    blurredViewerRoute(
      (_) => MediaViewerScreen(items: items, initialIndex: initialIndex),
    ),
  );
}

/// 画像・動画の全画面ビューア（2026-08-10追加、2026-08-14に前後スワイプ・
/// 矢印キーでのナビゲーション対応に伴い統合、2026-09-07に`chat_screen.dart`
/// から`lib/widgets/`へ切り出して公開ウィジェット化。投票の選択肢添付
/// 画像・動画にもメッセージ画面の添付画像・動画と全く同じ挙動を持たせる
/// ため、`Message`ではなく軽量な[MediaViewerItem]のリストを受け取る形に
/// した）。[items]を`PageView`でめくる。右スワイプ（＝`PageView`の前ページ
/// 方向）で前、左スワイプで後に切り替わる。コンピューターでは矢印キーでも
/// 同様に操作出来る。動画は、最初に開いた対象（[initialIndex]）の時だけ
/// 自動再生し、スワイプ/矢印キーで切り替えた先の動画は自動再生せず、中央の
/// 再生ボタンをタップして再生を始める（[_VideoViewerPage]参照）。ページを
/// 離れた動画は自動的に一時停止する為、一度再生した動画のページへ
/// スワイプ/矢印キーで戻ってきても自動再生されたままにはならず、常に
/// 一時停止から始まる。
class MediaViewerScreen extends ConsumerStatefulWidget {
  const MediaViewerScreen({
    required this.items,
    required this.initialIndex,
    super.key,
  });

  final List<MediaViewerItem> items;
  final int initialIndex;

  @override
  ConsumerState<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends ConsumerState<MediaViewerScreen> {
  late final int _safeInitialIndex = widget.initialIndex.clamp(
    0,
    widget.items.length - 1,
  );
  late final PageController _pageController = PageController(
    initialPage: _safeInitialIndex,
  );
  late int _currentIndex = _safeInitialIndex;

  /// モバイルで表示物を1回タップすると、右上のメニュー・前後の矢印・映像の中央ボタンを
  /// 隠す（もう一度タップで戻る、2026-11-06）。
  bool _chromeHidden = false;

  void _toggleChrome() => setState(() => _chromeHidden = !_chromeHidden);

  // 動画ページの`GlobalKey`（アイテムid基準）。スペースキーで現在表示中の
  // 動画の再生/一時停止をトグルする為に、`_VideoViewerPageState`へ
  // 直接アクセスする（2026-08-14追加）。`PageView.builder`のindexではなく
  // アイテムidをキーにするのは、ウィジェット自身の`key:`としても兼用し、
  // スワイプ中の内部再構築でも同じ`_VideoViewerPageState`（＝
  // `VideoPlayerController`）が保たれるようにするため（GlobalKeyはツリー内
  // での位置に関わらず同一のStateを保持し続ける）。同じ理由で、ページを
  // 離れる動画を`onPageChanged`から一時停止する際にもこのマップ経由で
  // アクセスする（2026-09-06追加、GlobalKeyでStateが保持され続ける副作用で
  // 「一度再生した動画」だけ戻ってきた時に再生中のまま＝自動再生された
  // ように見えてしまう不具合の修正）。
  final Map<String, GlobalKey<_VideoViewerPageState>> _videoPageKeys = {};

  static const _pageChangeDuration = Duration(milliseconds: 200);

  // Esc/Space等のキーボード操作を受け取る`Focus`用に明示的に持つ
  // `FocusNode`（2026-09-05追加）。以前は`autofocus: true`のみに任せて
  // 暗黙生成のFocusNodeを使っていたが、シークバーの`Slider`や中央ボタンの
  // `InkWell`など子孫のフォーカス可能なウィジェットをタップすると
  // フォーカスがそちらへ移ったまま戻らず、以後Esc/Spaceキーが反応しなく
  // なる不具合があった。以下の`onPointerDown`で毎回このノードへ
  // フォーカスを戻すことで解消する。
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// `f`キーでのブラウザ本来の全画面表示トグル（[fullscreen.dart]参照、
  /// 2026-08-18追加）。Web以外ではstub実装が何もしないため無害。
  Future<void> _toggleFullscreen() async {
    if (isDocumentFullscreen) {
      await exitDocumentFullscreen();
    } else {
      await requestDocumentFullscreen();
    }
  }

  /// 表示中の画像・動画をダウンロードする（ファイル添付と同じ、確認ダイアログ→
  /// `launchUrl`、2026-10-30追加）。
  Future<void> _downloadCurrent() async {
    final item = widget.items[_currentIndex];
    if (item.bytes != null) return;
    if (!await confirmDownload(
      context,
      ref,
      fileName: mediaDownloadFileName(item),
    )) {
      return;
    }
    if (!mounted) return;
    await downloadWithBanner(
      context,
      ref.read(appStringsProvider),
      url: item.url,
      fileName: mediaDownloadFileName(item),
    );
  }

  /// 表示中の1件を、選んだ一対・広場の寄合へ転送する（2026-11-05）。送信前のトレイの
  /// 拡大（サーバーに無い）では何もしない。
  Future<void> _forwardCurrent() async {
    final item = widget.items[_currentIndex];
    if (item.bytes != null) return;
    final strings = ref.read(appStringsProvider);
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    final target = await showForwardTargetDialog(
      context,
      currentUserId: uid,
      preview: ForwardPreview(
        media: [
          ForwardPreviewMedia(
            url: item.contentType == 'video'
                ? (item.thumbnailUrl ?? item.url)
                : item.url,
            name: mediaDownloadFileName(item),
            isVideo: item.contentType == 'video',
          ),
        ],
      ),
    );
    if (target == null || !mounted) return;
    showAutoDismissBanner(
      context,
      message: strings.forwardSending,
      kind: BannerKind.success,
    );
    try {
      final me = await ref.read(userRepositoryProvider).getUser(uid);
      await forwardFile(
        ref: ref,
        url: item.url,
        fileName: mediaDownloadFileName(item),
        contentType: item.contentType,
        target: target,
        senderId: uid,
        senderRhingSeed: me?.rhingSeed ?? '',
      );
      if (mounted) {
        showAutoDismissBanner(
          context,
          message: strings.forwardDone,
          kind: BannerKind.success,
        );
      }
    } catch (e, st) {
      debugPrint('転送に失敗: $e\n$st');
      if (mounted) {
        showAutoDismissBanner(context, message: strings.forwardFailed);
      }
    }
  }

  Future<void> _shareCurrent() async {
    final item = widget.items[_currentIndex];
    if (item.bytes != null) return;
    return runWithShareProgress(
      context,
      label: ref.read(appStringsProvider).sharePreparing,
      task: (onProgress) => shareFiles([
        (url: item.url, name: mediaDownloadFileName(item), mimeType: null),
      ], onProgress: onProgress),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    return Scaffold(
      // 背景は透明（ぼかしたメッセージ画面が透ける、[blurredViewerRoute]）。
      backgroundColor: Colors.transparent,
      // AppBarの裏まで本体を広げ、書面・画像を画面の縦中央に置く（2026-10-31）。
      extendBodyBehindAppBar: true,
      appBar: TapToCloseAppBar(
        onClose: () => Navigator.of(context).pop(),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          // 版画テーマのAppBar下の線を出さない（ビューアは背景が透ける）。
          shape: const Border(),
          foregroundColor: Colors.white,
          elevation: 0,
          // 戻る矢印は出さない（Esc・下スワイプ・外側タップ・戻る操作で閉じる、
          // 2026-10-30）。
          automaticallyImplyLeading: false,
          // 右上のツールバー（2026-10-30追加）。転送・共有・ダウンロード。
          actions: [
            AnimatedOpacity(
              opacity: _chromeHidden ? 0 : 1,
              duration: kViewerChromeFade,
              child: IgnorePointer(
                ignoring: _chromeHidden,
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(kForwardIcon),
                      tooltip: strings.mediaForwardTooltip,
                      onPressed: _forwardCurrent,
                    ),
                    IconButton(
                      icon: const Icon(Icons.share),
                      tooltip: strings.mediaShareTooltip,
                      onPressed: _shareCurrent,
                    ),
                    IconButton(
                      icon: const Icon(Icons.download),
                      tooltip: strings.downloadConfirmButton,
                      onPressed: _downloadCurrent,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      // Escキー・矢印キー（コンピューター向け前後ナビゲーション、
      // 2026-08-14追加）・スペースキー（現在表示中の動画の再生/一時停止、
      // 2026-08-14追加）・下スワイプで一覧画面へ戻れるようにする
      // （Escキー・下スワイプは2026-08-11から踏襲）。
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          if (event.logicalKey == LogicalKeyboardKey.escape) {
            Navigator.of(context).pop();
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            _pageController.previousPage(
              duration: _pageChangeDuration,
              curve: Curves.easeInOut,
            );
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            _pageController.nextPage(
              duration: _pageChangeDuration,
              curve: Curves.easeInOut,
            );
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.space) {
            final currentItemId = widget.items[_currentIndex].id;
            _videoPageKeys[currentItemId]?.currentState?._togglePlayback();
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.keyF) {
            _toggleFullscreen();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        // マウスホイール/トラックパッドのスクロールで閉じる操作は廃止した
        // （2026-09-14変更、ユーザー指示。代わりにコンピューター・モバイル
        // 共通でメディア範囲外のクリック/タップで閉じる方式に統一した。
        // `_ImageViewerPage`/`_VideoViewerPage`参照）。モバイルのフリックに
        // よる`SwipeDownToDismiss`は引き続き維持する。
        child: Listener(
          // 配下のどこをクリック/タップしても（シークバーのドラッグ開始・
          // 中央ボタン・動画本体タップ含め）ダウン時点で必ずこのノードへ
          // フォーカスを戻す（2026-09-05追加、上記`_focusNode`のdoc参照）。
          onPointerDown: (_) => _focusNode.requestFocus(),
          child: Stack(
            children: [
              PinchPriorityPageView(
                controller: _pageController,
                onDismiss: () => Navigator.of(context).pop(),
                itemCount: widget.items.length,
                onPageChanged: (index) {
                  // 離れる動画は一時停止する（2026-09-06追加）。GlobalKeyで
                  // Stateを保持し続けている為、これをしないと「一度再生した
                  // 動画」だけ戻ってきた時に再生中のまま＝自動再生されたように
                  // 見えてしまう（上記`_videoPageKeys`のdoc参照）。
                  final previousItem = widget.items[_currentIndex];
                  if (previousItem.contentType == 'video') {
                    _videoPageKeys[previousItem.id]?.currentState?._pause();
                  }
                  setState(() => _currentIndex = index);
                },
                itemBuilder: (context, index) {
                  final item = widget.items[index];
                  if (item.contentType == 'video') {
                    return _VideoViewerPage(
                      key: _videoPageKeys.putIfAbsent(
                        item.id,
                        GlobalKey<_VideoViewerPageState>.new,
                      ),
                      url: item.playbackUrl ?? item.url,
                      thumbnailUrl: item.thumbnailUrl,
                      autoPlay: index == _safeInitialIndex,
                      chromeHidden: _chromeHidden,
                      onToggleChrome: isMobileViewer(context)
                          ? _toggleChrome
                          : null,
                    );
                  }
                  return _ImageViewerPage(
                    url: item.url,
                    bytes: item.bytes,
                    onToggleChrome: isMobileViewer(context)
                        ? _toggleChrome
                        : null,
                  );
                },
              ),
              // 縦の中央・左右の端の前後矢印（先頭は左、末尾は右を隠す）。
              ViewerNavArrows(
                visible: !_chromeHidden,
                index: _currentIndex,
                count: widget.items.length,
                onPrevious: () => _pageController.previousPage(
                  duration: _pageChangeDuration,
                  curve: Curves.easeInOut,
                ),
                onNext: () => _pageController.nextPage(
                  duration: _pageChangeDuration,
                  curve: Curves.easeInOut,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [MediaViewerScreen]の1ページ分（画像）。Escキー・下スワイプ・画面全体の
/// `Scaffold`/`AppBar`は[MediaViewerScreen]側が共通で持つため、ここでは
/// 画像本体と「タップで閉じる」ジェスチャーのみを持つ（2026-08-10追加、
/// 2026-08-14に[MediaViewerScreen]への統合に伴い`_ImageViewerScreen`から
/// 改名）。
///
/// `InteractiveViewer`には画面いっぱいの制約（[SizedBox.expand]）をそのまま
/// 渡す。以前は画像本来のアスペクト比で計算した`AspectRatio`矩形の中に
/// `InteractiveViewer`ごと閉じ込めており、「矩形の外側（レターボックス部分）
/// をタップした時だけ閉じる」というヒットテストには都合が良かったが、
/// 副作用として`InteractiveViewer`自体のレイアウト制約もその矩形に縮まり、
/// 他のSNS（Instagram/Twitter等）のように画面いっぱいまでズームすることが
/// できなかった（2026-09-16修正）。
///
/// 画面いっぱいの制約を与えると「矩形の外側だけ閉じる」ヒットテストの前提
/// （静止時の矩形＝実際に見えている画像の範囲）が、ズーム後は画像が矩形の
/// 外まで広がるため崩れてしまう。そのため閉じる判定自体を単純化し、
/// [TransformationController]でズーム倍率（≈1.0=等倍）を見て、ズームして
/// いない時だけ画面のどこをタップしても閉じる、ズーム中はタップで閉じない
/// （パン操作の邪魔をしない）方式にした。
class _ImageViewerPage extends StatefulWidget {
  const _ImageViewerPage({required this.url, this.bytes, this.onToggleChrome});

  final String url;
  final Uint8List? bytes;

  /// モバイルで画像自身をタップした時（操作部品の表示/非表示の切り替え）。
  final VoidCallback? onToggleChrome;

  @override
  State<_ImageViewerPage> createState() => _ImageViewerPageState();
}

class _ImageViewerPageState extends State<_ImageViewerPage> {
  final _transformationController = TransformationController();

  /// 画像の縦横比（読み込み後）。画像の実際の表示範囲だけをタップで閉じない
  /// 領域にする為に使う（余白のタップだけで閉じる、2026-10-31）。
  double? _aspectRatio;
  ImageStream? _stream;
  ImageStreamListener? _listener;

  @override
  void initState() {
    super.initState();
    final listener = ImageStreamListener((info, _) {
      final image = info.image;
      if (mounted && image.height > 0) {
        setState(() => _aspectRatio = image.width / image.height);
      }
    }, onError: (_, _) {});
    _listener = listener;
    _stream = _provider.resolve(ImageConfiguration.empty)
      ..addListener(listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener!);
    _transformationController.dispose();
    super.dispose();
  }

  ImageProvider get _provider => widget.bytes != null
      ? MemoryImage(widget.bytes!)
      : cachedNetworkImage(widget.url);

  Widget _buildImage(BoxFit fit) => widget.bytes != null
      ? (looksLikeSvgBytes(widget.bytes!)
            ? SvgPicture.memory(widget.bytes!, fit: fit)
            : Image.memory(widget.bytes!, fit: fit))
      : StickerImage(widget.url, fit: fit);

  /// 余白（画像の外側）のタップで閉じる。拡大中でも閉じる（パン・ピンチは
  /// タップとは別のジェスチャーのため邪魔にならない）。
  void _handleTap() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final ratio = _aspectRatio;
    final Widget image = ratio == null
        ? _buildImage(BoxFit.contain)
        : Center(
            child: AspectRatio(
              aspectRatio: ratio,
              // 画像自身のタップでは閉じない（外側＝余白のタップだけが閉じる）。
              // モバイルでは操作部品の表示/非表示を切り替える。
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onToggleChrome ?? () {},
                child: _buildImage(BoxFit.fill),
              ),
            ),
          );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: SizedBox.expand(
        child: ZoomReporter(
          controller: _transformationController,
          child: InteractiveViewer(
            transformationController: _transformationController,
            // 上下はバー（約56px）の分も含め、端にぴったり付かない余白を取る。
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
              child: image,
            ),
          ),
        ),
      ),
    );
  }
}

/// [MediaViewerScreen]の1ページ分（動画）。Escキー・下スワイプ・画面全体の
/// `Scaffold`/`AppBar`は[MediaViewerScreen]側が共通で持つため、ここでは
/// 動画本体・再生コントロールのみを持つ（2026-08-11追加、2026-08-14に
/// [MediaViewerScreen]への統合に伴い`_VideoViewerScreen`から改名）。
/// `video_player`はiOS/Android/Web/macOSのみ対応の為、Linux/Windowsでは
/// この画面を開かず外部アプリで開く（呼び出し元の[openMediaViewer]側で
/// 分岐済み）。[autoPlay]がtrueの時だけ初期化後に自動再生する（プレビューから
/// 直接開いた対象のみtrue。スワイプ/矢印キーで切り替えた先はfalseになり、
/// 中央の再生ボタン（[_CenterControls]）をタップするまで一時停止のまま、
/// 2026-08-14追加）。再生/一時停止は、動画の実際の表示範囲（レターボックス
/// の余白は含まない、2026-09-14変更）をタップしても、またスペースキーでも
/// 切り替えられる（[_togglePlayback]、スペースキーは[MediaViewerScreen]の
/// `Focus`から`GlobalKey`経由で呼び出す、2026-08-14追加）。レターボックス
/// 部分（動画の外側）をタップした場合は、画像ページ（[_ImageViewerPage]）と
/// 同様にビューア自体を閉じる（2026-09-14追加）。ページを離れる際は[_pause]が
/// `_MediaViewerScreenState`の`onPageChanged`から同様に`GlobalKey`経由で
/// 呼ばれ、常に一時停止した状態でページを離れる（2026-09-06追加）。
class _VideoViewerPage extends StatefulWidget {
  const _VideoViewerPage({
    super.key,
    required this.url,
    required this.autoPlay,
    this.thumbnailUrl,
    this.chromeHidden = false,
    this.onToggleChrome,
  });

  final String url;
  final String? thumbnailUrl;
  final bool autoPlay;

  /// trueの間は、中央の再生・10秒戻し・10秒送りボタンを出さない（モバイル）。
  final bool chromeHidden;

  /// モバイルで動画本体をタップした時（操作部品の表示/非表示の切り替え）。
  final VoidCallback? onToggleChrome;

  @override
  State<_VideoViewerPage> createState() => _VideoViewerPageState();
}

class _VideoViewerPageState extends State<_VideoViewerPage> {
  late VideoPlayerController _controller;
  Future<void>? _initializeFuture;

  /// 中央の再生/一時停止＋10秒送り/戻しボタンの表示状態
  /// （2026-08-18追加）。一時停止中は常時`true`（`build`側で
  /// `!isPlaying`と合わせて判定）、再生中はポインター移動のたびに
  /// `_resetControlsVisibility`で`true`に戻り、[_hideTimer]で数秒後に
  /// `false`へフェードアウトする。
  bool _controlsVisible = true;
  Timer? _hideTimer;

  /// シークバーのドラッグ中だけ使うローカルの再生位置（ミリ秒、
  /// 2026-08-18追加）。ドラッグ中は`ValueListenableBuilder`が拾う
  /// `_controller`側の位置と競合させず、この値をそのまま`Slider`へ
  /// 表示する。ドラッグ終了で`null`に戻す。
  double? _dragPositionMs;

  /// モバイル限定のダブルタップ10秒送り/戻し操作時に表示する
  /// フラッシュ文言（`+10秒`/`−10秒`、2026-08-18追加）。
  String? _skipFlashLabel;
  Timer? _skipFlashTimer;

  /// ダブルタップでの10秒送り/戻しをモバイル（Android/iOS）限定にする
  /// 判定（2026-08-18追加）。デスクトップ/Webで`onDoubleTapDown`を
  /// 常設すると、既存の動画本体クリック（`onTap: _togglePlayback`）が
  /// ダブルタップ判定待ちのため約300ms遅延してしまうため、モバイル以外
  /// では`onDoubleTapDown`自体を渡さない。`defaultTargetPlatform`は
  /// ネイティブアプリだけでなくWeb上でもUser-Agentから推測した実機OSを
  /// 返すため（`webrtc_media_constraints.dart`の`buildAudioConstraints`と
  /// 同じ前提）、モバイル版ブラウザ（Android Chrome・iOS Safari等）も
  /// ここに含まれる。デスクトップブラウザでは`defaultTargetPlatform`が
  /// windows/macOS/linuxを返すため対象外のまま（2026-09-12変更、以前は
  /// `!kIsWeb`でWebを一律除外しており、モバイル版ブラウザだけデスクトップと
  /// 同じ「タップで即トグル」挙動になっていた）。
  bool get _isMobilePlatform =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
  }

  /// キャッシュ済みの動画なら、ファイルから再生する（オフラインでも見られる）。
  /// 未取得なら、ネットワークから再生しつつ、裏でキャッシュへ保存する。
  Future<void> _useCachedFile() async {
    if (!MediaCache.enabled) return;
    final fresh = await MediaCache.videoController(widget.url);
    if (!mounted) {
      await fresh.dispose();
      return;
    }
    final old = _controller;
    _controller = fresh;
    await old.dispose();
  }

  /// 動画の初期化（読み込み・デコーダーの用意）を始める。「吸い込み」で開く間は、
  /// 開き終わるまで待つ（重い処理がアニメーションと重なってカクつくため、2026-11-05）。
  void _startInitializing() {
    if (_initializeFuture != null) return;
    _initializeFuture = _useCachedFile()
        .then((_) => _controller.initialize())
        .then((_) {
          if (widget.autoPlay) _controller.play();
          if (mounted) setState(() {});
          _resetControlsVisibility();
        });
  }

  /// 開閉のアニメーション中は動画を隠す（2026-11-05）。Webの`<video>`は
  /// プラットフォームビューで、縮小・ぼかし・フェード・液状化が掛からず、
  /// 「吸い込み」の間だけ動画が元の大きさのまま残って見える為。画面遷移が
  /// 「吸い込み」の時だけ隠す（木の形は変えず`Visibility`で切り替える）。
  Animation<double>? _routeAnimation;
  bool _routeSettled = true;
  bool get _hideVideo =>
      !_routeSettled && activeSlideTransitionStyle == SlideTransitionStyle.suck;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animation = ModalRoute.of(context)?.animation;
    if (animation == _routeAnimation) return;
    _routeAnimation?.removeStatusListener(_onRouteStatus);
    _routeAnimation = animation;
    animation?.addStatusListener(_onRouteStatus);
    _routeSettled = animation == null || animation.isCompleted;
    if (!_hideVideo) _startInitializing();
  }

  void _onRouteStatus(AnimationStatus status) {
    final settled = status == AnimationStatus.completed;
    if (settled != _routeSettled && mounted) {
      setState(() => _routeSettled = settled);
      if (settled) _startInitializing();
    }
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_onRouteStatus);
    _hideTimer?.cancel();
    _skipFlashTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _togglePlayback() {
    setState(() {
      _controller.value.isPlaying ? _controller.pause() : _controller.play();
    });
    _resetControlsVisibility();
  }

  /// ページを離れる際に呼ばれる一時停止（2026-09-06追加、
  /// `_MediaViewerScreenState.onPageChanged`参照）。既に一時停止中なら
  /// 何もしない。
  void _pause() {
    if (_controller.value.isPlaying) {
      setState(() => _controller.pause());
    }
  }

  /// 中央コントロールを表示状態にし、再生中なら数秒後に自動的に
  /// 非表示へ戻すタイマーを（張り直して）セットする（2026-08-18追加）。
  /// 一時停止中はタイマーをセットしない（`build`側の`!isPlaying`判定で
  /// 常時表示になる為）。ポインター移動・タップでの再生/一時停止・
  /// 10秒送り/戻し操作のたびに呼び出す。
  void _resetControlsVisibility() {
    _hideTimer?.cancel();
    _hideTimer = null;
    setState(() => _controlsVisible = true);
    if (_controller.value.isPlaying) {
      _hideTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _controlsVisible = false);
      });
    }
  }

  /// 再生位置を[offset]分早送り/巻き戻しする（2026-08-14追加、
  /// `_buildControlBar`の10秒送り/戻しボタンで使う）。0秒〜動画の長さの
  /// 範囲にクランプする。`_controller`は`ValueNotifier`なので、
  /// `seekTo`後の位置反映は`_buildControlBar`の`ValueListenableBuilder`が
  /// 自動的に拾う（setState不要）。
  void _skip(Duration offset) {
    final target = _controller.value.position + offset;
    final duration = _controller.value.duration;
    _controller.seekTo(
      target < Duration.zero
          ? Duration.zero
          : (target > duration ? duration : target),
    );
  }

  /// モバイル限定のダブルタップ操作（2026-08-18追加）。タップ位置が
  /// 動画エリア（[areaWidth]、レターボックス含む）の右半分なら10秒送り、
  /// 左半分なら10秒戻し、あわせて[_showSkipFlash]で一瞬のフラッシュ表示。
  void _handleDoubleTapSkip(TapDownDetails details, double areaWidth) {
    final isRightHalf = details.localPosition.dx > areaWidth / 2;
    _skip(Duration(seconds: isRightHalf ? 10 : -10));
    _showSkipFlash(forward: isRightHalf);
    _resetControlsVisibility();
  }

  /// 「+10秒」「−10秒」を一瞬フラッシュ表示する（2026-08-18追加）。
  void _showSkipFlash({required bool forward}) {
    _skipFlashTimer?.cancel();
    final strings = Strings.ofContext(context);
    setState(
      () => _skipFlashLabel = forward
          ? strings.mediaSkipForwardLabel
          : strings.mediaSkipBackwardLabel,
    );
    _skipFlashTimer = Timer(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _skipFlashLabel = null);
    });
  }

  static String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// 再生/一時停止ボタン・現在位置/合計時間・白色のプログレスバー
  /// （2026-08-11追加）。再生位置は再生中も連続的に進むため、`_controller`
  /// （それ自体が`ValueNotifier<VideoPlayerValue>`）を`ValueListenableBuilder`
  /// で購読し、位置・再生状態の変化のたびに再描画する。
  Widget _buildControlBar() {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: _controller,
      builder: (context, value, _) {
        final durationMs = value.duration.inMilliseconds.toDouble();
        final sliderMax = durationMs <= 0 ? 1.0 : durationMs;
        final sliderValue =
            (_dragPositionMs ?? value.position.inMilliseconds.toDouble()).clamp(
              0.0,
              sliderMax,
            );
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Text(
                _formatDuration(value.position),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Expanded(
                // 現在の再生位置に丸（つまみ）を表示し、ドラッグでの
                // ホールドをしやすくする（2026-08-18追加）。背景の
                // `VideoProgressIndicator`（再生済み/バッファ済みの色分け、
                // `allowScrubbing: false`でジェスチャーを持たせない）に、
                // トラックを透明にした`Slider`を重ねてつまみとドラッグ
                // 操作だけを担わせる構成。両者はそれぞれ独自にトラック幅を
                // 計算するため水平方向のピクセル完全一致までは追求しない。
                child: SizedBox(
                  height: 32,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // 再生済み・バッファ済みの色分けのバー（太さ8px、2026-10-31に
                      // 細くて見づらいため太くした）。操作は上の`Slider`が担う。
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: appClipRRect(
                          context,
                          borderRadius: BorderRadius.circular(4),
                          child: Stack(
                            children: [
                              LinearProgressIndicator(
                                value: durationMs <= 0
                                    ? 0
                                    : ((value.buffered.isEmpty
                                                  ? 0
                                                  : value
                                                        .buffered
                                                        .last
                                                        .end
                                                        .inMilliseconds) /
                                              durationMs)
                                          .clamp(0.0, 1.0),
                                minHeight: 8,
                                color: Colors.white38,
                                backgroundColor: Colors.white24,
                              ),
                              LinearProgressIndicator(
                                value: durationMs <= 0
                                    ? 0
                                    : (sliderValue / sliderMax),
                                minHeight: 8,
                                color: Colors.white,
                                backgroundColor: Colors.transparent,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliderTheme(
                        data: SliderThemeData(
                          trackHeight: 0,
                          activeTrackColor: Colors.transparent,
                          inactiveTrackColor: Colors.transparent,
                          thumbColor: Colors.white,
                          thumbShape: RoundSliderThumbShape(
                            enabledThumbRadius: 9,
                            elevation: appElevation(context, 1),
                            pressedElevation: appElevation(context, 6),
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 22,
                          ),
                          overlayColor: Colors.white24,
                        ),
                        child: Slider(
                          min: 0,
                          max: sliderMax,
                          value: sliderValue,
                          onChanged: durationMs <= 0
                              ? null
                              : (v) {
                                  setState(() => _dragPositionMs = v);
                                  _controller.seekTo(
                                    Duration(milliseconds: v.round()),
                                  );
                                },
                          onChangeEnd: (_) =>
                              setState(() => _dragPositionMs = null),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Text(
                _formatDuration(value.duration),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initializeFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          // 「吸い込み」で開く間は動画の読み込みがまだ終わっていないことが多い。
          // 何も出さないと、読み込み後に動画が突然その場に現れる為、代役の静止画
          // （サムネイル、無ければ黒い面）を出して一緒に広がらせる（2026-11-05）。
          if (activeSlideTransitionStyle != SlideTransitionStyle.suck) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
            child: Center(
              child: widget.thumbnailUrl == null
                  ? const AspectRatio(
                      aspectRatio: 16 / 9,
                      child: ColoredBox(color: Colors.black),
                    )
                  : Image(
                      image: cachedNetworkImage(widget.thumbnailUrl!),
                      // 画像の本来の大きさ（小さい）のままにならないよう、枠いっぱいに
                      // 広げる（動画の表示サイズに近づけ、読み込み後の飛びを減らす）。
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const AspectRatio(
                        aspectRatio: 16 / 9,
                        child: ColoredBox(color: Colors.black),
                      ),
                    ),
            ),
          );
        }
        if (snapshot.hasError) {
          return const Center(
            child: Icon(Icons.error_outline, color: Colors.white, size: 48),
          );
        }
        // `AspectRatio`をそのまま`Center`直下に置くと、`Column`が
        // 主軸（縦）方向に無制限の高さを子へ渡すため、縦長（ポート
        // レート）動画で画面の高さを大きく超えるオーバーフローが
        // 発生した（2026-08-11発覚）。`Expanded`で明示的に高さを
        // 画面残り分に制限し、`AspectRatio`が幅・高さ両方の制約内で
        // 収まるサイズを計算出来るようにする。
        //
        // タップ判定を「動画の実際の矩形（`AspectRatio`の内側）」と
        // 「その外側＝レターボックスの余白」で分ける（2026-09-14変更、
        // ユーザー指示。以前はレターボックス部分も動画本体と同じ
        // 再生/一時停止トグルの対象にしており、動画ページには「タップで
        // 閉じる」ジェスチャー自体が無かった。画像ページ（[_ImageViewerPage]）
        // と挙動を揃え、レターボックス＝範囲外タップで閉じるようにした）。
        // 外側の`GestureDetector`が`Expanded`全体（レターボックス含む）を
        // 覆って`onTap`で閉じ、`AspectRatio`の内側にトグル用の
        // `GestureDetector`を新たに設けて外側へのタップ伝播を止める
        // （`opaque`のためヒットテストが内側で止まる）。
        //
        // モバイル（`_isMobilePlatform`）では動画本体タップで再生/一時停止を
        // トグルしない（2026-09-07変更）。動画本体タップはデスクトップ/Webで
        // ポインターを動かした時と同じ`_resetControlsVisibility`（操作
        // パネルの表示のみ）にする。再生/一時停止は`_CenterControls`の
        // 中央ボタン（下記、独立した`InkWell`を持つ）を押した時のみ行う。
        // これにより、以前はタップ用`onTap`とダブルタップ用
        // `onDoubleTapDown`が同じ`GestureDetector`上で競合し、ダブル
        // タップのつもりが「タップ2回」（一時停止→再生）としてしか
        // 認識されない不具合があったが、`onTap`が単なる表示更新になった
        // ことで解消する。デスクトップ/Webでは従来通りタップでのトグルを
        // 維持する（ユーザー要望の対象外の為）。
        return Column(
          children: [
            Expanded(
              // レターボックス部分（動画の外側）をタップすると閉じる
              // （2026-09-14追加）。`MouseRegion`はレターボックス上での
              // ポインター移動でも操作パネルを表示させたい為、この
              // 「閉じる」ジェスチャーの内側に置く。
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pop(),
                child: MouseRegion(
                  onHover: (_) => _resetControlsVisibility(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 64,
                      horizontal: 24,
                    ),
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: _controller.value.aspectRatio,
                        // ダブルタップの左右判定に動画の実際の幅が要るため
                        // `LayoutBuilder`で包む（2026-08-18追加、2026-09-14に
                        // 対象を`Expanded`全体から動画の実際の矩形に変更
                        // ——レターボックス込みの幅で左右判定すると、画面が
                        // 動画よりずっと横長の場合に判定の境界が動画本体の
                        // 中心とずれてしまうため、より正確になった）。
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap:
                                  widget.onToggleChrome ??
                                  (_isMobilePlatform
                                      ? _resetControlsVisibility
                                      : _togglePlayback),
                              // モバイル以外では`onDoubleTapDown`自体を渡さない
                              // （`_isMobilePlatform`のdocコメント参照。常設すると
                              // 全プラットフォームでシングルタップの確定が
                              // ダブルタップ判定待ちの分だけ遅延してしまうため）。
                              onDoubleTapDown: _isMobilePlatform
                                  ? (details) => _handleDoubleTapSkip(
                                      details,
                                      constraints.maxWidth,
                                    )
                                  : null,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // 開閉中は木から外す（Webの`<video>`が確実に消える。
                                  // コントローラーは別に保持しているので再生位置は保たれる）。
                                  _hideVideo
                                      ? const SizedBox.shrink()
                                      : VideoPlayer(_controller),
                                  // 映像が無い（映像の形式をこの環境で復号できず、音声だけ再生される）
                                  // 時は、その旨を出す（2026-11-07）。
                                  if (!_hideVideo &&
                                      _controller.value.isInitialized &&
                                      _controller.value.size.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Text(
                                        Strings.ofContext(
                                          context,
                                        ).mediaVideoUnplayableNotice,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  // 動画を隠している間の代役（縮む・液状化する静止画。
                                  // サムネイルが無ければ黒い面）。
                                  Positioned.fill(
                                    child: Visibility(
                                      visible: _hideVideo,
                                      child: widget.thumbnailUrl == null
                                          ? const ColoredBox(
                                              color: Colors.black,
                                            )
                                          : Image(
                                              image: cachedNetworkImage(
                                                widget.thumbnailUrl!,
                                              ),
                                              fit: BoxFit.contain,
                                              errorBuilder: (_, _, _) =>
                                                  const ColoredBox(
                                                    color: Colors.black,
                                                  ),
                                            ),
                                    ),
                                  ),
                                  // Web（video_player_web）は<video>要素を直接
                                  // DOMへ描画するプラットフォームビューの為、
                                  // 動画のピクセル上のクリックがFlutterの
                                  // ジェスチャー検出まで届かないことがある
                                  // （2026-08-19判明。レターボックス部分は
                                  // Flutterが直接描画しているため外側の
                                  // GestureDetectorで問題無く反応するが、動画
                                  // 本体は無反応だった）。動画と同じ範囲を覆う
                                  // 透明なオーバーレイをVideoPlayerの直後
                                  // （＝より手前）に重ね、タップ/ダブルタップを
                                  // こちらで捕捉し直す。外側のGestureDetector
                                  // （レターボックス部分用）は引き続き維持する。
                                  // ネイティブモバイル（`_isMobilePlatform`）は
                                  // テクスチャ描画でこの問題が起きない為、
                                  // このオーバーレイの`onTap`/`onDoubleTapDown`
                                  // 自体を持たせない（2026-09-07変更）。外側と
                                  // 内側の両方が同じ座標で`TapGestureRecognizer`/
                                  // `DoubleTapGestureRecognizer`を二重に
                                  // ジェスチャーアリーナへ登録してしまい、
                                  // ダブルタップが安定して認識されなかった
                                  // 不具合の根本原因だった為。
                                  Positioned.fill(
                                    child: LayoutBuilder(
                                      builder: (context, videoConstraints) {
                                        return GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: widget.onToggleChrome != null
                                              ? widget.onToggleChrome
                                              : (_isMobilePlatform
                                                    ? null
                                                    : _togglePlayback),
                                          // ダブルタップ10秒送り/戻しはモバイル
                                          // 限定の機能で、モバイルでは外側の
                                          // `GestureDetector`だけが担う
                                          // （上記コメント参照）ため、ここでは
                                          // プラットフォームに関わらず常に
                                          // 設定しない。
                                          onDoubleTapDown: null,
                                        );
                                      },
                                    ),
                                  ),
                                  // 一時停止中は常時、再生中はポインター移動から
                                  // 数秒間だけ、中央に再生/一時停止＋10秒送り/戻し
                                  // ボタンを表示する（2026-08-14追加・2026-08-18に
                                  // 10秒送り/戻し追加＋ポインター連動化）。個々の
                                  // ボタンは実際にタップを受け取る為、外側の
                                  // `onTap: _togglePlayback`（動画本体タップでの
                                  // トグル）とは独立して共存する。
                                  if (!widget.chromeHidden &&
                                      (!_controller.value.isPlaying ||
                                          _controlsVisible))
                                    _CenterControls(
                                      isPlaying: _controller.value.isPlaying,
                                      onTogglePlayback: _togglePlayback,
                                      onSkipBack: () {
                                        _skip(const Duration(seconds: -10));
                                        _resetControlsVisibility();
                                      },
                                      onSkipForward: () {
                                        _skip(const Duration(seconds: 10));
                                        _resetControlsVisibility();
                                      },
                                    ),
                                  // モバイルでのダブルタップ10秒送り/戻し操作の
                                  // フィードバック（2026-08-18追加）。中央の
                                  // `_CenterControls`と重ならないよう上寄せに
                                  // 配置する。
                                  if (_skipFlashLabel != null)
                                    Align(
                                      alignment: const Alignment(0, -0.5),
                                      child: IgnorePointer(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 8,
                                          ),
                                          decoration: appBoxDecoration(
                                            context,
                                            color: Colors.black54,
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Text(
                                            _skipFlashLabel!,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // 中央の再生/一時停止＋10秒送り/戻しボタンと同じ条件で
            // 表示/非表示を切り替える（2026-09-05変更、以前は常時表示
            // だった）。`Column`の兄弟要素のため単純に`if`で取り除くと
            // 動画エリアが伸びてガタつくので、`maintainSize`で領域だけ
            // 保持したまま非表示にする。
            Visibility(
              visible: !_controller.value.isPlaying || _controlsVisible,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: _buildControlBar(),
            ),
          ],
        );
      },
    );
  }
}

/// 動画中央に表示する再生/一時停止＋10秒送り/戻しの3ボタン
/// （[_VideoViewerPage]参照、2026-08-14追加・2026-08-18に10秒送り/戻し
/// ボタンを追加）。各ボタンは[_CircleIconButton]で実際にタップを
/// 受け取る為、外側の`GestureDetector`（動画本体タップ、デスクトップ/Webは
/// `_togglePlayback`・モバイルは`_resetControlsVisibility`、2026-09-07
/// 変更）とは独立して動作する。モバイルでは再生/一時停止はこの中央ボタン
/// からのみ行える。
class _CenterControls extends StatelessWidget {
  const _CenterControls({
    required this.isPlaying,
    required this.onTogglePlayback,
    required this.onSkipBack,
    required this.onSkipForward,
  });

  final bool isPlaying;
  final VoidCallback onTogglePlayback;
  final VoidCallback onSkipBack;
  final VoidCallback onSkipForward;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _CircleIconButton(
          icon: Icons.replay_10,
          size: 44,
          iconSize: 26,
          onTap: onSkipBack,
        ),
        const SizedBox(width: 20),
        _CircleIconButton(
          icon: isPlaying ? Icons.pause : Icons.play_arrow,
          size: 64,
          iconSize: 40,
          onTap: onTogglePlayback,
        ),
        const SizedBox(width: 20),
        _CircleIconButton(
          icon: Icons.forward_10,
          size: 44,
          iconSize: 26,
          onTap: onSkipForward,
        ),
      ],
    );
  }
}

/// [_CenterControls]の3ボタンで共通に使う黒45%円・白アイコンの
/// タップ可能なボタン（2026-08-18追加）。
class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.size,
    required this.iconSize,
    required this.onTap,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black45,
      shape: appCircle(context),
      child: InkWell(
        customBorder: appCircle(context),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: Colors.white, size: iconSize),
        ),
      ),
    );
  }
}
