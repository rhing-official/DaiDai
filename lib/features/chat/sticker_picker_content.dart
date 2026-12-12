import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/strings.dart';
import '../../models/app_ui_style.dart';
import '../../models/sticker.dart';
import '../../widgets/sticker_image.dart';
import '../../widgets/transitioned_overlay.dart';
import 'sticker_carousel.dart';
import 'sticker_panel_surface.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../theme/chalk/chalk_paint.dart';
import '../../models/sticker_send_mode.dart';
import '../../providers/last_sticker_tab_provider.dart';
import '../../providers/owned_sticker_packs_provider.dart';
import '../../providers/recent_stickers_provider.dart';
import '../../providers/sticker_picker_mode_provider.dart';
import '../../models/emoji_catalog.dart' show EmojiGroup;
import '../../providers/recent_emojis_provider.dart';
import 'emoji_picker_pane.dart';
import '../../providers/repository_providers.dart';
import '../../providers/sticker_send_mode_provider.dart';
import '../../widgets/clearable_text_field.dart';
import '../../theme/slant/slant_theme.dart';

/// ぺったんピッカーの本体（検索バー＋ぺったん別レール＋グリッド、2026-08-11
/// 追加）。モバイル用ボトムシート（`StickerPickerSheet`）とデスクトップ用
/// アンカーポップアップ（`sticker_picker_popup.dart`）の両方から共有される。
/// [railAxis]で、ぺったん切り替えレールを左サイド（`Axis.vertical`）に
/// 出すか下部（`Axis.horizontal`）に出すかを切り替える。
/// 「最近使った」タブを表す[StickerPickerContent]内部のタブid。
const _kRecentTab = kStickerTabRecent;

class StickerPickerContent extends ConsumerStatefulWidget {
  const StickerPickerContent({
    required this.railAxis,
    required this.onStickerSelected,
    this.initialPackId,
    this.conversationKey,
    this.scrollLocked = false,
    this.onGridVerticalDragUpdate,
    this.onGridVerticalDragEnd,
    this.dismissing,
    this.customEmojis = const {},
    this.onEmojiSelected,
    this.emojiOnly = false,
    super.key,
  });

  final Axis railAxis;

  /// trueなら、ぺったんは出さず、絵文字だけを出す（切り替えも無し）。リアクションの選択用（2026-12-02）。
  /// [onEmojiSelected]が要る。
  final bool emojiOnly;

  /// この広場のカスタム絵文字（名前→Storageのパス）。[onEmojiSelected]と共に渡された時だけ、
  /// ぺったんと絵文字を切り替えるトグルを出す（2026-12-01）。
  final Map<String, String> customEmojis;
  final void Function(String name)? onEmojiSelected;

  /// 語らい（寄合）毎に、直前に開いたタブを記憶・復元するキー
  /// （`stickerTabKey`）。nullなら記憶しない（2026-10-30）。
  final String? conversationKey;

  /// trueの間は、グリッドの縦スクロールを止める（モバイルのドックが半分の状態）。
  /// 代わりにグリッド領域の縦ドラッグを[onGridVerticalDragUpdate]・
  /// [onGridVerticalDragEnd]（ドックの高さの変更）へ回す（2026-10-30）。
  final bool scrollLocked;
  final void Function(double dy)? onGridVerticalDragUpdate;
  final void Function(double velocity)? onGridVerticalDragEnd;

  /// trueになったら、ポップアップが閉じ始めた合図（2026-11-21）。拡大プレビューは別の
  /// オーバーレイなので、閉じる動きの間も残らないよう、すぐ消す。
  final ValueListenable<bool>? dismissing;

  /// モバイル（レールが下）かどうか。横スワイプでタブを移動出来る。
  bool get _swipeTabs => railAxis == Axis.horizontal;
  final void Function(Sticker sticker) onStickerSelected;

  /// 指定時は「全て」タブではなく、このぺったんに絞り込んだ状態で開く
  /// （他人が送信済みのぺったんをタップして開く導線用、2026-08-14追加）。
  final String? initialPackId;

  @override
  ConsumerState<StickerPickerContent> createState() =>
      _StickerPickerContentState();
}

class _StickerPickerContentState extends ConsumerState<StickerPickerContent> {
  String _query = '';
  final _searchController = TextEditingController();
  final _emojiController = EmojiPaneController();
  // trueなら、ぺったんではなく、この広場の絵文字を一覧する（2026-12-01）。
  // 利用者が切り替えるまでは、前回開いていた側（全語らい共通の記憶）。記憶の読み込みは
  // 非同期の為、都度読む。
  bool _emojiModeChosen = false;
  bool _emojiModeValue = false;
  bool get _emojiMode =>
      widget.onEmojiSelected != null &&
      (widget.emojiOnly ||
          (_emojiModeChosen
              ? _emojiModeValue
              : ref.read(stickerPickerEmojiModeProvider)));
  // nullは「全て」タブを表す。[_kRecentTab]は「最近使った」タブ。
  String? _chosenPackId;
  // 利用者がタブを選んだか。選ぶまでは[_selectedPackId]が既定（指定ぺったん、
  // 無ければ最近があれば「最近」、無ければ「全て」）を返す。最近の読み込みは
  // 非同期の為、初期化時ではなく都度判定する（2026-10-29）。
  bool _tabChosen = false;

  // 所持ぺったんのid（取得出来た後）。記憶したぺったんが今も有効かの判定に使う。
  Set<String>? _ownedPackIds;

  /// 開いた時の最初のタブ: 指定ぺったん → この語らいで直前に開いたタブ（ぺったんは
  /// 今も所持している時だけ）→ 最近があれば最近 → 全て。
  String? get _selectedPackId {
    if (_tabChosen) return _chosenPackId;
    if (widget.initialPackId != null) return widget.initialPackId;
    final key = widget.conversationKey;
    final remembered = key == null
        ? null
        : ref.read(lastStickerTabProvider)[key];
    if (remembered == kStickerTabAll) return null;
    if (remembered == kStickerTabRecent) return _kRecentTab;
    if (remembered != null && (_ownedPackIds?.contains(remembered) ?? false)) {
      return remembered;
    }
    return ref.read(recentStickersProvider).isNotEmpty ? _kRecentTab : null;
  }

  void _selectTab(String? packId) {
    // 別のぺったん（タブ）を開いたら、拡大表示は閉じる（2026-11-21）。
    _removePreview();
    setState(() {
      _tabChosen = true;
      _chosenPackId = packId;
    });
    // 利用者が選んだタブだけを、この語らいの「直前に開いたタブ」として記憶する。
    final key = widget.conversationKey;
    if (key != null) {
      ref
          .read(lastStickerTabProvider.notifier)
          .remember(key, packId ?? kStickerTabAll);
    }
  }

  // 横スワイプでタブを移動する（モバイル）ためのページ制御。コントローラーは
  // 初期ページが決まってから作る（所持ぺったんの取得後）。
  PageController? _pageController;
  final _railController = ScrollController();
  bool _pageAnimating = false;
  // 拡大中の下引きで縮小する判定用（[_withPullDown]参照）。
  Offset? _pullStart;
  Offset? _pullLast;
  VelocityTracker? _pullVelocity;
  bool _pulling = false;
  bool _gridAtTop = true;

  /// 一覧の縦スクロールの物理。半分の間と、下引きでドックを縮めている間は、一覧を動かさない。
  ScrollPhysics? get _gridPhysics => widget.onGridVerticalDragUpdate == null
      ? null
      : (widget.scrollLocked || _pulling)
      ? const NeverScrollableScrollPhysics()
      : const ClampingScrollPhysics();

  /// タブの並び（レールと同じ: 最近、全て(null)、所持ぺったん）。
  List<String?> _tabIds(List<StickerPack> packs) => [
    _kRecentTab,
    null,
    for (final pack in packs)
      if (pack.stickers.isNotEmpty) pack.packId,
  ];

  int _tabIndex(List<String?> tabs) {
    final i = tabs.indexOf(_selectedPackId);
    return i < 0 ? 1 : i;
  }

  /// 選択中のタブが横レールの見える範囲に入るようスクロールする。
  void _scrollRailTo(int index) {
    if (!_railController.hasClients) return;
    final position = _railController.position;
    final target = (index * 48.0 + 8 + 24 - position.viewportDimension / 2)
        .clamp(0.0, position.maxScrollExtent);
    _railController.animateTo(
      target,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  Future<void> _goToTab(List<String?> tabs, int index) async {
    _selectTab(tabs[index]);
    _scrollRailTo(index);
    final controller = _pageController;
    if (controller == null || !controller.hasClients) return;
    _pageAnimating = true;
    await controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
    _pageAnimating = false;
  }

  void _onPageChanged(List<String?> tabs, int index) {
    if (_pageAnimating || index >= tabs.length) return;
    if (tabs[index] == _selectedPackId) return;
    _selectTab(tabs[index]);
    _scrollRailTo(index);
  }

  // LINE型送信方式の拡大プレビュー用（2026-08-13追加）。
  Sticker? _pendingPreviewSticker;
  Offset? _pendingTapGlobalPos;
  Offset? _lastTapDownGlobalPos;
  TransitionedOverlayHandle? _previewEntry;

  // 拡大プレビューの中で、スクロール（ホイール・横スワイプ）で隣のぺったんへ切り替える
  // ための、プレビュー元の一覧（表示順、2026-11-21）。切り替えの動きは提案パネルの拡大と
  // 同じ[StickerCarousel]で行う。
  List<Sticker> _previewSource = const [];

  /// 直近の押下が、一覧のぺったん自体の上だったか。ポップアップの他の場所を押した時に
  /// 拡大表示を閉じる為の判定（2026-11-21）。
  bool _pointerOnSticker = false;

  void _onDismissing() {
    if (widget.dismissing?.value ?? false) _removePreview();
  }

  @override
  void initState() {
    super.initState();
    widget.dismissing?.addListener(_onDismissing);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _emojiController.dispose();
    widget.dismissing?.removeListener(_onDismissing);
    // ピッカー自体が閉じられた（ボトムシートのスワイプ・ポップアップ外
    // タップ等）際に、挿入済みのOverlayEntryがルートOverlayに残り続ける
    // リークを防ぐ。残ると、拡大表示だけが残る上、閉じた後の`State`の`context`を
    // 触ってエラーになる。
    _previewEntry?.removeNow();
    _previewEntry = null;
    _pageController?.dispose();
    _railController.dispose();
    super.dispose();
  }

  void _handleStickerTap(
    Sticker sticker,
    StickerSendMode mode, [
    List<Sticker>? source,
  ]) {
    if (mode == StickerSendMode.discord) {
      widget.onStickerSelected(sticker);
      return;
    }
    // LINE型: 直前にプレビュー中だったのと同じぺったんの2回目タップなら送信。
    if (_pendingPreviewSticker?.stickerId == sticker.stickerId) {
      _removePreview();
      widget.onStickerSelected(sticker);
      return;
    }
    // 1回目のタップ、又は別のぺったんへの差し替え。
    if (source != null) _previewSource = source;
    _pendingPreviewSticker = sticker;
    _pendingTapGlobalPos = _lastTapDownGlobalPos;
    if (_previewEntry == null) {
      // 拡大表示も、アプリの画面遷移の設定に従って出し入れする（2026-11-21）。
      late final TransitionedOverlayHandle handle;
      Widget? last;
      handle = showTransitionedOverlayHandle(
        Overlay.of(context),
        builder: (_, _) {
          // 閉じる動きの間は、直前の見た目を保つ（状態は既に片付いている）。閉じ始めた後の
          // 再描画では、閉じた後の`State`を触らない。
          if (identical(_previewEntry, handle) &&
              _pendingPreviewSticker != null) {
            last = Stack(children: [_buildPreviewOverlay()]);
          }
          return last ?? const SizedBox.shrink();
        },
      );
      _previewEntry = handle;
    } else {
      _previewEntry!.markNeedsBuild();
    }
  }

  void _removePreview() {
    // 閉じる動きを再生してから取り除く。
    _previewEntry?.close();
    _previewEntry = null;
    _pendingPreviewSticker = null;
    _pendingTapGlobalPos = null;
  }

  Widget _buildPreviewOverlay() {
    final sticker = _pendingPreviewSticker;
    final anchor = _pendingTapGlobalPos;
    if (sticker == null || anchor == null) return const SizedBox.shrink();

    final overlayBox =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final screenSize = overlayBox.size;
    const screenPad = 8.0;
    // ピッカー本体（ポップアップ・ボトムシート）の矩形。プレビューはこの真上に
    // 出し、選んでいるぺったん一覧を隠さない（2026-10-29）。上に十分な余白が
    // 無い時だけ、従来どおりタップ位置の近くに重ねる。
    final pickerBox = context.findRenderObject() as RenderBox?;
    final pickerRect = (pickerBox != null && pickerBox.hasSize)
        ? pickerBox.localToGlobal(Offset.zero) & pickerBox.size
        : null;
    final roomAbove = pickerRect == null
        ? 0.0
        : pickerRect.top - screenPad * 2 - 8;
    final above = roomAbove >= 160;
    final previewSize = above ? math.min(320.0, roomAbove) : 240.0;
    // 左右に隣のぺったんが覗くよう、プレビューは横に広いカードにする。
    final cardWidth = math.min(
      previewSize * 1.9,
      screenSize.width - screenPad * 2,
    );
    final maxLeft = math.max(
      screenPad,
      screenSize.width - cardWidth - screenPad,
    );
    final maxTop = math.max(
      screenPad,
      screenSize.height - previewSize - screenPad,
    );
    final left = ((above ? pickerRect!.center.dx : anchor.dx) - cardWidth / 2)
        .clamp(screenPad, maxLeft);
    final top =
        (above
                ? pickerRect!.top - previewSize - 8
                : anchor.dy - previewSize - 24)
            .clamp(screenPad, maxTop);

    final source = _previewSource.isEmpty ? [sticker] : _previewSource;
    final currentIndex = source
        .indexWhere((s) => s.stickerId == sticker.stickerId)
        .clamp(0, source.length - 1);
    return Positioned(
      left: left,
      top: top,
      width: cardWidth,
      height: previewSize,
      child: StickerPanelSurface(
        expand: true,
        borderRadius: BorderRadius.circular(16),
        // 提案パネルの拡大と同じカルーセル（2026-11-21）。中央が大きく、左右に隣が覗き、
        // 横スワイプ・ホイールで切り替わる。中央のタップ＝「同じぺったんをもう一度タップ」
        // と同義で送信する。
        child: StickerCarousel(
          stickers: source,
          index: currentIndex,
          onIndexChanged: (i) {
            _pendingPreviewSticker = source[i];
            _previewEntry?.markNeedsBuild();
          },
          onSend: (sticker) {
            _removePreview();
            widget.onStickerSelected(sticker);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final currentUserId = ref.watch(authStateProvider).value?.uid;
    final sendMode = ref.watch(stickerSendModeProvider);
    // 最近の読み込み完了で、既定のタブを見直すため購読する。
    ref.watch(recentStickersProvider);
    ref.watch(lastStickerTabProvider);
    // 記憶の読み込み完了で、開く側を見直すため購読する。
    ref.watch(stickerPickerEmojiModeProvider);

    return Listener(
      // ポップアップのぺったん以外（検索欄・レール・余白）を押したら、拡大表示を閉じる。
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        if (!_pointerOnSticker) _removePreview();
        _pointerOnSticker = false;
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _withDockDragAlways(
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: ClearableTextField(
                controller: _searchController,
                decoration: InputDecoration(
                  isDense: true,
                  prefixIcon: const Icon(Icons.search, size: 20),
                  hintText: _emojiMode && widget.onEmojiSelected != null
                      ? strings.emojiSearchHint
                      : strings.stickerSearchHint,
                  border: ref.watch(appUiStyleProvider) == AppUiStyle.chalk
                      ? ChalkInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          color: Theme.of(context).colorScheme.onSurface,
                        )
                      : appOutlineInputBorder(
                          context,
                          borderRadius: BorderRadius.circular(20),
                        ),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
          ),
          Expanded(
            child: currentUserId == null
                ? const SizedBox.shrink()
                : Builder(
                    builder: (context) {
                      // 所持ぺったんは共有の1本の購読から読む（再ビルドで取り直さない）。
                      final packs =
                          ref
                              .watch(ownedStickerPacksProvider(currentUserId))
                              .value ??
                          const <StickerPack>[];
                      _ownedPackIds = {for (final pack in packs) pack.packId};
                      final hasToggle = widget.onEmojiSelected != null;
                      if (_emojiMode && hasToggle) {
                        return _wrapRail(
                          _buildEmojiGrid(strings),
                          _buildRail(packs),
                        );
                      }
                      if (packs.isEmpty) {
                        final grid = _buildGrid(strings, packs, sendMode, null);
                        return hasToggle
                            ? _wrapRail(grid, _buildRail(packs))
                            : grid;
                      }
                      final Widget content;
                      if (widget._swipeTabs) {
                        content = _buildPager(strings, packs, sendMode);
                      } else {
                        content = _buildGrid(
                          strings,
                          packs,
                          sendMode,
                          _selectedPackId,
                        );
                      }
                      return _wrapRail(content, _buildRail(packs));
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _wrapRail(Widget content, Widget rail) {
    return widget.railAxis == Axis.vertical
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              rail,
              const VerticalDivider(width: 1),
              Expanded(child: content),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: content),
              const Divider(height: 1),
              rail,
            ],
          );
  }

  void _setEmojiMode(bool value) {
    if (_emojiMode == value) return;
    _removePreview();
    // 検索語は、ぺったんと絵文字で別物なので、切り替えで空に戻す。
    _searchController.clear();
    ref.read(stickerPickerEmojiModeProvider.notifier).set(value);
    setState(() {
      _emojiModeChosen = true;
      _emojiModeValue = value;
      _query = '';
    });
  }

  /// 最近使ったタブの手前に置く、ぺったん／絵文字の切り替え（[_ModeToggle]）。
  Widget _buildModeToggle() => _ModeToggle(
    emojiMode: _emojiMode,
    onTap: () => _setEmojiMode(!_emojiMode),
  );

  Widget _buildEmojiGrid(Strings strings) {
    return _withPullDown(
      EmojiPickerPane(
        customEmojis: widget.customEmojis,
        recentNames: ref.watch(recentEmojisProvider),
        query: _query,
        strings: strings,
        controller: _emojiController,
        physics: _gridPhysics,
        wrap: _withDockDrag,
        onSelected: (name) {
          ref.read(recentEmojisProvider.notifier).record(name);
          widget.onEmojiSelected?.call(name);
        },
      ),
    );
  }

  /// 絵文字モードのレール: 最近使った・この広場・Unicodeの9グループ。押すと、その見出しへ動く。
  List<Widget> _emojiRailIcons() {
    final hasRecent = ref.read(recentEmojisProvider).isNotEmpty;
    final hasOwn = EmojiPickerPane.ownOf(widget.customEmojis).isNotEmpty;
    const groupIcons = <EmojiGroup, IconData>{
      EmojiGroup.smileys: Icons.sentiment_satisfied_alt_outlined,
      EmojiGroup.people: Icons.emoji_people_outlined,
      EmojiGroup.animals: Icons.pets_outlined,
      EmojiGroup.food: Icons.ramen_dining_outlined,
      EmojiGroup.travel: Icons.directions_car_outlined,
      EmojiGroup.activities: Icons.sports_esports_outlined,
      EmojiGroup.objects: Icons.lightbulb_outline,
      EmojiGroup.symbols: Icons.favorite_border,
      EmojiGroup.flags: Icons.flag_outlined,
    };
    final entries = <(String, IconData)>[
      if (hasRecent) (EmojiSectionIds.recent, Icons.history),
      if (hasOwn) (EmojiSectionIds.own, Icons.groups_outlined),
      for (final g in EmojiGroup.values)
        (EmojiSectionIds.group(g), groupIcons[g]!),
    ];
    // 検索中は、グループへ動けない（結果の一覧だけが出る）。
    final searching = _query.trim().isNotEmpty;
    return [
      for (final (id, icon) in entries)
        ListenableBuilder(
          listenable: _emojiController,
          builder: (context, _) => _RailIcon(
            imageUrl: '',
            icon: icon,
            isAllTab: false,
            selected: !searching && _emojiController.active == id,
            onTap: () {
              if (searching) {
                _searchController.clear();
                setState(() => _query = '');
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _emojiController.jumpTo(id),
                );
              } else {
                _emojiController.jumpTo(id);
              }
            },
          ),
        ),
    ];
  }

  Widget _buildRail(List<StickerPack> packs) {
    final items = <({String? packId, String imageUrl})>[
      if (packs.isNotEmpty)
        (packId: null, imageUrl: packs.first.stickers.first.imageUrl),
      for (final pack in packs)
        if (pack.stickers.isNotEmpty)
          (packId: pack.packId, imageUrl: pack.stickers.first.imageUrl),
    ];
    final tabs = _tabIds(packs);
    final toggle = widget.onEmojiSelected != null && !widget.emojiOnly
        ? _buildModeToggle()
        : null;
    final railChildren = [
      ?toggle,
      if (_emojiMode)
        ..._emojiRailIcons()
      else
        ..._packRailIcons(packs, tabs, items),
    ];
    return _railScroll(railChildren);
  }

  List<Widget> _packRailIcons(
    List<StickerPack> packs,
    List<String?> tabs,
    List<({String? packId, String imageUrl})> items,
  ) {
    if (packs.isEmpty) return const [];
    return [
      _RailIcon(
        imageUrl: '',
        selected: _selectedPackId == _kRecentTab,
        isAllTab: false,
        icon: Icons.history,
        tooltip: ref.read(appStringsProvider).stickerRecentTab,
        onTap: () => _goToTab(tabs, 0),
      ),
      for (final item in items)
        _RailIcon(
          imageUrl: item.imageUrl,
          selected: _selectedPackId == item.packId,
          isAllTab: item.packId == null,
          onTap: () => widget._swipeTabs
              ? _goToTab(tabs, tabs.indexOf(item.packId))
              : _selectTab(item.packId),
        ),
    ];
  }

  Widget _railScroll(List<Widget> railChildren) {
    if (widget.railAxis == Axis.vertical) {
      return SizedBox(
        width: 56,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: railChildren,
        ),
      );
    }
    return _withDockDragAlways(
      SizedBox(
        height: 56,
        child: ListView(
          controller: _railController,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          children: railChildren,
        ),
      ),
    );
  }

  /// 横スワイプでタブを移動するグリッド群（モバイル）。
  Widget _buildPager(
    Strings strings,
    List<StickerPack> packs,
    StickerSendMode mode,
  ) {
    final tabs = _tabIds(packs);
    final index = _tabIndex(tabs);
    final controller = _pageController ??= PageController(initialPage: index);
    // 利用者がまだ選んでいない間に既定のタブが変わった（最近の読み込み完了等）
    // 場合だけ、ページを合わせる。選んだ後は、スワイプ・レールで常に一致している。
    if (!_tabChosen && controller.hasClients) {
      final page = controller.page?.round();
      if (page != null && page != index) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && controller.hasClients) controller.jumpToPage(index);
        });
      }
    }
    return _withPullDown(
      PageView.builder(
        controller: controller,
        itemCount: tabs.length,
        onPageChanged: (i) => _onPageChanged(tabs, i),
        itemBuilder: (context, i) => _buildGrid(strings, packs, mode, tabs[i]),
      ),
    );
  }

  /// 拡大中、一覧が先頭にある時に下へ引くと、ドックの高さが指に追従して縮む（つまみを引いた時と
  /// 同じ。離すと、親の`snap`が、半分・閉じるの最寄りへ収める、2026-12-06）。ジェスチャーの競り合い
  /// （横のPageView／縦のGridView）やオーバースクロール通知に頼らず、ポインターの動きを直接見る
  /// （実機でオーバースクロールが発火しなかった為）。縮めている間は、一覧のスクロールを止める。
  /// ぺったんの一覧と絵文字の一覧の、両方を包む。ドックから処理を渡されない時（PCのポップアップ）と、
  /// 半分の間（一覧自体が[_withDockDrag]で引ける）は、何もしない。
  Widget _withPullDown(Widget child) {
    if (widget.onGridVerticalDragUpdate == null) return child;
    void reset() {
      _pullStart = null;
      _pullLast = null;
      _pullVelocity = null;
      if (_pulling && mounted) setState(() => _pulling = false);
    }

    return Listener(
      onPointerDown: (event) {
        _pullStart = _gridAtTop && !widget.scrollLocked ? event.position : null;
        _pullLast = event.position;
        _pullVelocity = VelocityTracker.withKind(event.kind)
          ..addPosition(event.timeStamp, event.position);
      },
      onPointerMove: (event) {
        final start = _pullStart;
        if (start == null || widget.scrollLocked) return;
        _pullVelocity?.addPosition(event.timeStamp, event.position);
        if (!_pulling) {
          final delta = event.position - start;
          // 縦優先（斜めでも）で下へ約12px動いたら、縮める操作とみなす。
          if (delta.dy > 12 && delta.dy > delta.dx.abs() * 1.5) {
            setState(() => _pulling = true);
            // 始めの12pxも含めて、指に追従させる。
            _pullLast = start;
          } else {
            return;
          }
        }
        final last = _pullLast ?? event.position;
        widget.onGridVerticalDragUpdate?.call(event.position.dy - last.dy);
        _pullLast = event.position;
      },
      onPointerUp: (event) {
        if (_pulling) {
          final v = _pullVelocity?.getVelocity().pixelsPerSecond.dy ?? 0;
          widget.onGridVerticalDragEnd?.call(v);
        }
        reset();
      },
      onPointerCancel: (_) {
        if (_pulling) widget.onGridVerticalDragEnd?.call(0);
        reset();
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.axis == Axis.vertical) {
            _gridAtTop =
                notification.metrics.pixels <=
                notification.metrics.minScrollExtent + 0.5;
          }
          return false;
        },
        child: child,
      ),
    );
  }

  /// 検索欄・下のレールの領域でも、縦ドラッグをドックの高さの変更（展開・縮小・
  /// 閉じる）として受ける。バーと同じ操作の判定範囲を広げる為で、一覧と違い
  /// 段に関わらず常に有効（拡大中も、ここを下に引けば半分・閉じるへ進める）。
  /// 横の動き（レールのスクロール・検索欄の文字選択）はそのまま。ドックから
  /// 渡されない（PCポップアップ）時は何もしない。
  Widget _withDockDragAlways(Widget child) {
    if (widget.onGridVerticalDragUpdate == null) return child;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragUpdate: (details) =>
          widget.onGridVerticalDragUpdate?.call(details.delta.dy),
      onVerticalDragEnd: (details) =>
          widget.onGridVerticalDragEnd?.call(details.primaryVelocity ?? 0),
      child: child,
    );
  }

  /// スクロールを止めている間（ドックが半分）、縦ドラッグをドックの高さの変更へ
  /// 回すためにグリッド領域を包む。そうでなければそのまま返す。
  Widget _withDockDrag(Widget child) {
    if (!widget.scrollLocked || widget.onGridVerticalDragUpdate == null) {
      return child;
    }
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragUpdate: (details) =>
          widget.onGridVerticalDragUpdate?.call(details.delta.dy),
      onVerticalDragEnd: (details) =>
          widget.onGridVerticalDragEnd?.call(details.primaryVelocity ?? 0),
      child: child,
    );
  }

  Widget _buildGrid(
    Strings strings,
    List<StickerPack> packs,
    StickerSendMode mode,
    String? selectedPackId,
  ) {
    final query = _query.trim().toLowerCase();
    final List<Sticker> source;
    if (selectedPackId == _kRecentTab) {
      // 所持ぺったん内のぺったんを、最近使った順に並べる（所持していない・削除
      // 済みのものは出さない）。
      final byId = {
        for (final pack in packs)
          for (final sticker in pack.stickers) sticker.stickerId: sticker,
      };
      source = [
        for (final id in ref.watch(recentStickersProvider))
          if (byId[id] != null) byId[id]!,
      ];
    } else {
      source = packs
          .where(
            (pack) => selectedPackId == null || pack.packId == selectedPackId,
          )
          .expand((pack) => pack.stickers)
          .toList();
    }
    final stickers = source
        .where(
          (sticker) =>
              query.isEmpty || sticker.name.toLowerCase().contains(query),
        )
        .toList();
    if (stickers.isEmpty) {
      return _withDockDrag(
        Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              strings.chatNoStickersMessage,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    final grid = GridView.builder(
      // ドックから縦ドラッグの処理を渡された時（モバイル）だけ、半分の間は
      // スクロールを止め、端でのクランプにそろえる。
      physics: _gridPhysics,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: stickers.length,
      itemBuilder: (context, index) {
        final sticker = stickers[index];
        return Listener(
          // ぺったん自体の操作は、拡大表示の切り替え・送信に使うので、ポップアップをクリック
          // した時に拡大表示を閉じる処理の対象外にする（印を付ける。深い方が先に呼ばれる）。
          onPointerDown: (_) => _pointerOnSticker = true,
          child: InkWell(
            onTapDown: (details) =>
                _lastTapDownGlobalPos = details.globalPosition,
            onTap: () => _handleStickerTap(sticker, mode, stickers),
            child: StickerImage(
              sticker.imageUrl,
              // 原寸のままデコードすると、多数並ぶ一覧で重いため縮小して読む。
              cacheWidth: 256,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.broken_image_outlined),
            ),
          ),
        );
      },
    );
    return _withDockDrag(grid);
  }
}

class _RailIcon extends StatelessWidget {
  const _RailIcon({
    required this.imageUrl,
    required this.selected,
    required this.isAllTab,
    required this.onTap,
    this.icon,
    this.tooltip,
  });

  /// 指定時は画像の代わりにこのアイコンを出す（「最近使った」タブ）。
  final IconData? icon;
  final String? tooltip;

  final String imageUrl;
  final bool selected;
  final bool isAllTab;
  final void Function() onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final item = Padding(
      padding: const EdgeInsets.all(4),
      child: InkWell(
        customBorder: appInkShape(context, BorderRadius.circular(10)),
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 40,
          height: 40,
          decoration: appBoxDecoration(
            context,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? colorScheme.primary : Colors.transparent,
              width: 2,
            ),
          ),
          padding: const EdgeInsets.all(3),
          child: (isAllTab || icon != null)
              ? Icon(
                  icon ?? Icons.apps,
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                )
              : StickerImage(
                  imageUrl,
                  cacheWidth: 96,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.broken_image_outlined, size: 20),
                ),
        ),
      ),
    );
    return tooltip == null ? item : Tooltip(message: tooltip!, child: item);
  }
}

/// ぺったん／絵文字の切り替え。1つのボタンで、どこを押してももう一方へ切り替わる。
/// 1枚の紙を裏返すように、縦の軸で立体的に半回転し、表がぺったん、裏が絵文字になる。
/// 見えるのは常に選択中の側だけ（色は他のレールのアイコンと同じ中立色）。大きさと位置は、他のレールの
/// アイコン（40の箱）と揃える。
class _ModeToggle extends StatefulWidget {
  const _ModeToggle({required this.emojiMode, required this.onTap});

  final bool emojiMode;
  final VoidCallback onTap;

  @override
  State<_ModeToggle> createState() => _ModeToggleState();
}

class _ModeToggleState extends State<_ModeToggle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
    value: widget.emojiMode ? 1 : 0,
  );

  @override
  void didUpdateWidget(_ModeToggle old) {
    super.didUpdateWidget(old);
    if (old.emojiMode != widget.emojiMode) {
      _controller.animateTo(
        widget.emojiMode ? 1 : 0,
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: InkWell(
        customBorder: appInkShape(context, BorderRadius.circular(10)),
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 40,
          height: 40,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final angle = math.pi * _controller.value;
              final showEmoji = angle > math.pi / 2;
              // 裏側は、鏡文字にならないよう、さらに半回転して描く。
              final turn = showEmoji ? angle - math.pi : angle;
              return Center(
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.01)
                    ..rotateY(turn),
                  child: Icon(
                    showEmoji
                        ? Icons.emoji_emotions_outlined
                        : Icons.sticky_note_2_outlined,
                    size: 28,
                    color: color,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
