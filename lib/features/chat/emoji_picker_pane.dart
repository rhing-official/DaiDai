import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:collection/collection.dart';

import '../../l10n/strings.dart';
import '../../models/emoji_catalog.dart';
import '../../models/standard_emoji.dart';
import '../../widgets/custom_emoji_image.dart';
import '../../theme/slant/slant_theme.dart';

/// 絵文字ピッカーの、左のレールと本体をつなぐ制御（2026-12-02）。本体が今どのセクションに
/// 居るか（[active]）をレールへ知らせ、レールで選ばれたセクションへ本体を動かす（[jumpTo]）。
class EmojiPaneController extends ChangeNotifier {
  /// 今見えているセクションのid（[EmojiSectionIds]）。
  String active = EmojiSectionIds.recent;

  void Function(String id)? _jump;

  void jumpTo(String id) {
    active = id;
    notifyListeners();
    _jump?.call(id);
  }

  void _setActive(String id) {
    if (active == id) return;
    active = id;
    notifyListeners();
  }
}

/// セクションのid。
abstract final class EmojiSectionIds {
  static const recent = 'recent';
  static const own = 'own';
  static String group(EmojiGroup g) => 'g${g.index}';
}

class _Section {
  const _Section(this.id, this.title, this.items);
  final String id;
  final String title;
  final List<_Item> items;
}

/// 1つの絵文字。[name]は選んだ時に本文へ入れる`:名前:`、[path]は画像、[emoji]は肌色の元。
class _Item {
  const _Item(this.name, this.path, [this.emoji]);
  final String name;
  final String path;
  final CatalogEmoji? emoji;
}

/// 絵文字の一覧（セクション付きの1本のグリッド）。Discordと同じく、レールのグループ名へ
/// 移動でき、肌色を持つ絵文字は長押し（PCは右クリック）で肌色を選べる。
class EmojiPickerPane extends StatefulWidget {
  const EmojiPickerPane({
    required this.customEmojis,
    required this.recentNames,
    required this.query,
    required this.strings,
    required this.controller,
    required this.onSelected,
    required this.physics,
    required this.wrap,
    super.key,
  });

  /// 名前→パス（標準・全絵文字のコードと、この広場の絵文字）。
  final Map<String, String> customEmojis;
  final List<String> recentNames;
  final String query;
  final Strings strings;
  final EmojiPaneController controller;
  final void Function(String name) onSelected;
  final ScrollPhysics? physics;

  /// ドックの縦ドラッグの包み。
  final Widget Function(Widget child) wrap;

  /// この広場の絵文字（同梱でないもの）の名前→パス。
  static Map<String, String> ownOf(Map<String, String> all) => {
    for (final e in all.entries)
      if (!isBuiltinEmojiPath(e.value)) e.key: e.value,
  };

  @override
  State<EmojiPickerPane> createState() => _EmojiPickerPaneState();
}

class _EmojiPickerPaneState extends State<EmojiPickerPane> {
  final _scroll = ScrollController();

  // 直近の配置（スクロール位置の計算に使う）。
  List<double> _offsets = const [];
  List<_Section> _sections = const [];

  static const _headerHeight = 32.0;
  static const _hPad = 12.0;
  static const _gap = 8.0;

  @override
  void initState() {
    super.initState();
    widget.controller._jump = _jump;
    widget.controller.addListener(_onController);
    _lastActive = widget.controller.active;
    _scroll.addListener(_onScroll);
  }

  String _lastActive = '';

  /// 種別を切り替えたら、先頭へ戻して、その種別だけを出す（2026-12-07、ユーザー指示。
  /// スクロールで種別を跨げないようにした）。
  void _onController() {
    if (!mounted) return;
    final active = widget.controller.active;
    if (active == _lastActive) return;
    _lastActive = active;
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {});
  }

  @override
  void didUpdateWidget(EmojiPickerPane old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller._jump = null;
      old.controller.removeListener(_onController);
      widget.controller._jump = _jump;
      widget.controller.addListener(_onController);
    }
  }

  @override
  void dispose() {
    if (widget.controller._jump == _jump) widget.controller._jump = null;
    widget.controller.removeListener(_onController);
    _scroll.dispose();
    super.dispose();
  }

  /// レールで種別が選ばれた時。種別の切り替えは[_onController]が、表示の差し替えと先頭への
  /// 移動を行うので、ここでは何もしない（検索中だけ、結果の並びの中の位置へ動かす）。
  void _jump(String id) {
    final i = _sections.indexWhere((s) => s.id == id);
    if (i < 0 || i >= _offsets.length || !_scroll.hasClients) return;
    if (_sections.length < 2) return;
    final target = math.min(_offsets[i], _scroll.position.maxScrollExtent);
    final token = ++_jumpToken;
    _jumping = true;
    _scroll
        .animateTo(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() {
          if (token != _jumpToken) return;
          _jumping = false;
          if (mounted) _onScroll();
        });
  }

  bool _jumping = false;
  int _jumpToken = 0;

  void _onScroll() {
    if (_jumping) return;
    if (_sections.isEmpty || _offsets.isEmpty || !_scroll.hasClients) return;
    final pos = _scroll.position;
    var index = 0;
    for (var i = 0; i < _offsets.length; i++) {
      if (_offsets[i] <= pos.pixels + 1) index = i;
    }
    // 一番下まで来たら、最後のセクションを選ぶ（短くて先頭に届かない時の為）。
    if (pos.pixels >= pos.maxScrollExtent - 1) index = _sections.length - 1;
    widget.controller._setActive(_sections[index].id);
  }

  List<_Section> _buildSections() {
    final strings = widget.strings;
    final all = widget.customEmojis;
    final query = widget.query.trim();
    final own = EmojiPickerPane.ownOf(all);
    if (query.isNotEmpty) {
      final lower = query.toLowerCase();
      final ownHits = [
        for (final e in own.entries)
          if (e.key.toLowerCase().contains(lower)) _Item(e.key, e.value),
      ];
      final hits = [
        for (final e in searchEmojiCatalog(query)) _Item(e.code, e.path, e),
      ];
      return [
        if (ownHits.isNotEmpty)
          _Section('search-own', strings.emojiSectionGroup, ownHits),
        if (hits.isNotEmpty)
          _Section('search', strings.emojiSectionStandard, hits),
      ];
    }
    return [
      if (widget.recentNames.isNotEmpty)
        _Section(EmojiSectionIds.recent, strings.emojiSectionRecent, [
          for (final n in widget.recentNames)
            if (all[n] != null) _Item(n, all[n]!, kEmojiByPath[all[n]!]),
        ]),
      if (own.isNotEmpty)
        _Section(EmojiSectionIds.own, strings.emojiSectionGroup, [
          for (final e in own.entries) _Item(e.key, e.value),
        ]),
      for (final g in EmojiGroup.values)
        _Section(EmojiSectionIds.group(g), strings.emojiGroupNames[g.index], [
          for (final e in kEmojiByGroup[g]!) _Item(e.code, e.path, e),
        ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final allSections = _buildSections()
        .where((s) => s.items.isNotEmpty)
        .toList();
    // 検索中でなければ、選んでいる種別の1つだけを出す。スクロールで他の種別へは移れない。
    var sections = allSections;
    if (widget.query.trim().isEmpty && allSections.isNotEmpty) {
      final chosen =
          allSections.firstWhereOrNull(
            (s) => s.id == widget.controller.active,
          ) ??
          allSections.first;
      sections = [chosen];
      if (chosen.id != widget.controller.active) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.controller._setActive(chosen.id);
        });
      }
    }
    _sections = sections;
    if (sections.isEmpty) {
      return widget.wrap(
        Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              widget.strings.emojiPickerEmpty,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    final headerStyle = TextStyle(
      fontSize: 12,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cross = math.max(5, ((width - _hPad * 2 + _gap) / 48).floor());
        final cell = (width - _hPad * 2 - (cross - 1) * _gap) / cross;
        // セクションの先頭の位置（見出し＋上下の余白＋行）。
        final offsets = <double>[];
        var y = 0.0;
        for (final s in sections) {
          offsets.add(y);
          final rows = (s.items.length / cross).ceil();
          y += _headerHeight + 16 + rows * cell + (rows - 1) * _gap;
        }
        _offsets = offsets;
        return widget.wrap(
          CustomScrollView(
            controller: _scroll,
            physics: widget.physics,
            slivers: [
              for (final s in sections) ...[
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: _headerHeight,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Text(
                        s.title,
                        style: headerStyle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: _hPad,
                    vertical: 8,
                  ),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cross,
                      mainAxisSpacing: _gap,
                      crossAxisSpacing: _gap,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _Cell(
                        item: s.items[index],
                        onSelected: widget.onSelected,
                      ),
                      childCount: s.items.length,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.item, required this.onSelected});

  final _Item item;
  final void Function(String name) onSelected;

  void _showTones(BuildContext context, Offset globalPosition) {
    final emoji = item.emoji;
    if (emoji == null || !emoji.hasTones) return;
    showEmojiTonePopup(
      context: context,
      anchor: globalPosition,
      emoji: emoji,
      onSelected: onSelected,
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasTones = item.emoji?.hasTones ?? false;
    Offset? lastTap;
    return InkWell(
      customBorder: appInkShape(context, BorderRadius.circular(8)),
      borderRadius: BorderRadius.circular(8),
      onTap: () => onSelected(item.name),
      onTapDown: (d) => lastTap = d.globalPosition,
      onLongPress: hasTones
          ? () {
              final box = context.findRenderObject() as RenderBox?;
              final at =
                  lastTap ??
                  (box == null
                      ? Offset.zero
                      : box.localToGlobal(box.size.center(Offset.zero)));
              _showTones(context, at);
            }
          : null,
      onSecondaryTapDown: hasTones
          ? (d) => _showTones(context, d.globalPosition)
          : null,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: LayoutBuilder(
          builder: (context, c) =>
              CustomEmojiImage(path: item.path, size: c.maxWidth),
        ),
      ),
    );
  }
}

/// 肌色を選ぶ小さなパネル（基底＋肌色1〜5）。外側を押すと閉じる。
void showEmojiTonePopup({
  required BuildContext context,
  required Offset anchor,
  required CatalogEmoji emoji,
  required void Function(String name) onSelected,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late OverlayEntry entry;
  void close() => entry.remove();
  final colorScheme = Theme.of(context).colorScheme;
  const size = 36.0;
  const pad = 6.0;
  final choices = <(String, String)>[
    (emoji.code, emoji.path),
    for (var i = 0; i < 5; i++) (emoji.toneCode(i + 1), emoji.tonePaths[i]),
  ];
  final panelWidth = choices.length * size + pad * 2;
  const panelHeight = size + pad * 2;
  final screen = MediaQuery.sizeOf(context);
  final left = (anchor.dx - panelWidth / 2)
      .clamp(8.0, math.max(8.0, screen.width - panelWidth - 8))
      .toDouble();
  // 指の上に出す（上に収まらなければ下）。
  final top = anchor.dy - panelHeight - 24 >= 8
      ? anchor.dy - panelHeight - 24
      : anchor.dy + 24;
  entry = OverlayEntry(
    builder: (context) => Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: close,
            onSecondaryTap: close,
          ),
        ),
        Positioned(
          left: left,
          top: top,
          child: Material(
            color: colorScheme.surfaceContainerHighest,
            shape: appShape(
              context,
              12,
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(pad),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final c in choices)
                    InkWell(
                      customBorder: appInkShape(
                        context,
                        BorderRadius.circular(8),
                      ),
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        close();
                        onSelected(c.$1);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: CustomEmojiImage(path: c.$2, size: size - 4),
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
  overlay.insert(entry);
}
