import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter/scheduler.dart';
import '../../providers/group_providers.dart';
import '../../widgets/pane_visibility.dart';
import '../../providers/user_providers.dart';
import '../../utils/member_sort.dart';
import '../../widgets/app_dialog.dart';
import '../../models/app_ui_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../theme/block/block_theme.dart';
import '../../theme/gekiga/gekiga_colors.dart';
import '../../widgets/gekiga/gekiga_rect_box.dart';
import '../../widgets/gekiga/gekiga_icon_badge.dart';
import '../../widgets/glass/glass_surface.dart';
import '../../widgets/kinari_surface.dart';
import '../call/call_avatar.dart';
import 'chat_screen.dart' show MemberAvatar;

/// 縦画面のメッセージ画面の上に出す、名前の行の中身（2026-12-07）。
/// 名前（人数）と、メンバーのアイコン。メンバーは、呼び名の並び（[compareMemberName]）。
class ChatNameLineData {
  const ChatNameLineData({
    this.name,
    this.nameOfUserId,
    required this.memberIds,
    required this.conversationId,
    this.showCount = true,
    this.ownerFirst = true,
    this.pending = false,
  });

  /// メンバーがまだ分からない間（寄合の読み込み中）は真。人数・「+n」・一覧は出さない。
  /// アイコンの並びは、直前の並びのまま保ち、分かった時に、差分だけを動かす。
  final bool pending;

  /// 広場の長（管理者）を、並びの先頭に置くか。一対の会話では偽にする。
  final bool ownerFirst;

  /// 出す名前。nullなら、[nameOfUserId]の呼び名（一対の相手）。
  final String? name;
  final String? nameOfUserId;

  /// 人数・アイコンの対象。
  final List<String> memberIds;

  /// 呼び名・アイコンの解決に使う、一対のdmId、又は広場のgroupId。
  final String conversationId;

  /// 名前の右隣に、括弧で人数を出すか。一対は出さない。
  final bool showCount;
}

/// 名前の札の右に残った幅[room]に出す、アイコンの数と「+n」のn（2026-12-07、ユーザー指示）。
/// 名前と人数が最優先で、アイコンは余った幅にだけ出す。全員が入れば全員。入らなければ、
/// アイコン1つ以上と「+n」が入る時だけ出し、それも無理ならどちらも出さない。
/// [cell]はアイコン1つ分の幅、[plusWidth]は「+n」の文字の幅。
({int shown, int extra}) nameLineAvatarFit({
  required double room,
  required int members,
  required double cell,
  required double Function(int extra) plusWidth,
}) {
  if (members * cell <= room) return (shown: members, extra: 0);
  for (var shown = math.min(members - 1, room ~/ cell); shown > 0; shown--) {
    final extra = members - shown;
    if (shown * cell + plusWidth(extra) <= room) {
      return (shown: shown, extra: extra);
    }
  }
  return (shown: 0, extra: 0);
}

class ChatNameLine extends ConsumerWidget {
  const ChatNameLine({
    required this.data,
    required this.color,
    this.showName = true,
    super.key,
  });

  /// 偽なら、名前を出さず、人数とアイコンだけ（広い画面、2026-12-07）。
  final bool showName;

  final ChatNameLineData data;
  final Color color;

  static const _radius = 12.0; // アイコンの半径。直径24。
  static const plateHeight = 28.0;
  static const _gap = 4.0;

  List<({String userId, String name, String seed})> _sorted(WidgetRef ref) {
    // 広場の寄合・お触れ・談論は、今も広場に居る住人だけを数える（2026-12-07）。抜けた住人の
    // idが寄合に残っていても、人数とアイコンに出さない。
    final group = data.ownerFirst
        ? ref.watch(watchedGroupProvider(data.conversationId)).value
        : null;
    final entries = [
      for (final id in data.memberIds.toSet())
        if (group == null || group.memberIds.contains(id))
          (
            userId: id,
            seed: ref.watch(watchedUserProvider(id)).value?.rhingSeed ?? '',
          ),
    ];
    final named = [
      for (final e in entries)
        (
          userId: e.userId,
          seed: e.seed,
          name: callParticipantDisplayName(
            ref,
            userId: e.userId,
            rhingSeed: e.seed,
            conversationId: data.conversationId,
          ),
        ),
    ];
    final ownerId = group?.ownerId;
    named.sort((a, b) {
      if (ownerId != null) {
        if (a.userId == ownerId) return b.userId == ownerId ? 0 : -1;
        if (b.userId == ownerId) return 1;
      }
      return compareMemberName(a.name, b.name);
    });
    return named;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = _sorted(ref);
    final title =
        data.name ??
        (data.nameOfUserId == null
            ? ''
            : callParticipantDisplayName(
                ref,
                userId: data.nameOfUserId!,
                rhingSeed:
                    ref
                        .watch(watchedUserProvider(data.nameOfUserId!))
                        .value
                        ?.rhingSeed ??
                    '',
                conversationId: data.conversationId,
              ));
    // 分からない間に数えると、広場の全員の数が出て、アイコンと食い違う（2026-12-07）。
    final showCount = data.showCount && !data.pending;
    final label = !showName
        ? (showCount ? '(${members.length})' : '')
        : (showCount ? '$title (${members.length})' : title);
    // 幅を測る時も描く時も、画面のフォントを重ねた同じスタイルを使う。
    final style = DefaultTextStyle.of(context).style.merge(
      TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color),
    );
    final plusStyle = DefaultTextStyle.of(
      context,
    ).style.merge(TextStyle(color: color, fontSize: 12));
    final scaler = MediaQuery.textScalerOf(context);
    double textWidth(String text, TextStyle textStyle) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: textStyle),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // 名前の札は、文字と左右の余白の分を全部取る。行より長い時だけ、中で縮める。
        final padX = _padX(ref.read(appUiStyleProvider));
        final nameWidth = label.isEmpty
            ? 0.0
            : math.min(
                textWidth(label, style).ceilToDouble() + padX * 2 + 4,
                width,
              );
        final room = width - nameWidth - (label.isEmpty ? 0 : 8);
        const cell = _radius * 2 + _gap;
        final (:shown, :extra) = nameLineAvatarFit(
          room: room,
          members: members.length,
          cell: cell,
          plusWidth: (n) => textWidth('+$n', plusStyle).ceilToDouble(),
        );
        // 名前・人数・アイコンのどこを押しても、メンバーの一覧を出す（2026-12-07）。
        return Align(
          alignment: Alignment.centerLeft,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: members.isEmpty || data.pending
                ? null
                : () => _showAll(context, members),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (label.isNotEmpty)
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: nameWidth),
                    child: _plate(
                      context,
                      ref.watch(appUiStyleProvider),
                      // 省略しない。収まらない時は、文字を縮める。
                      (textColor) => FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          softWrap: false,
                          style: style.copyWith(color: textColor),
                        ),
                      ),
                    ),
                  ),
                // 読み込み中は、直前の並びを保つ為に残す。
                if (shown > 0 || data.pending) ...[
                  if (label.isNotEmpty && shown > 0) const SizedBox(width: 8),
                  // 切り替えの動きの途中は、前の寄合の列の幅が残るので、行の残りで止める。
                  Flexible(
                    child: _AvatarStrip(
                      items: [
                        for (var i = 0; i < shown; i++)
                          (userId: members[i].userId, seed: members[i].seed),
                      ],
                      conversationId: data.conversationId,
                      pending: data.pending,
                      cell: cell,
                      size: _radius * 2,
                    ),
                  ),
                ],
                if (extra > 0 && !data.pending)
                  Text('+$extra', maxLines: 1, style: plusStyle),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 札の左右の余白。劇画は、枠が太いので、文字に重ならないよう広く取る。
  static double _padX(AppUiStyle style) => style == AppUiStyle.gekiga ? 22 : 12;

  /// 名前の札。上部の機能ボタン（丸い札）と同じく、デザインごとの作りにする。
  Widget _plate(
    BuildContext context,
    AppUiStyle uiStyle,
    Widget Function(Color textColor) text,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final pad = EdgeInsets.symmetric(horizontal: _padX(uiStyle));
    Widget sized(Widget child) => SizedBox(
      height: plateHeight,
      child: Center(
        widthFactor: 1,
        child: Padding(padding: pad, child: child),
      ),
    );
    switch (uiStyle) {
      case AppUiStyle.gekiga:
        // 文字の長さに合わせた、長方形の黒い箱。
        return GekigaRectBox(
          seed: gekigaToolbarIconSeed,
          child: SizedBox(
            height: plateHeight,
            child: Center(
              widthFactor: 1,
              child: Padding(padding: pad, child: text(GekigaColors.onPanel)),
            ),
          ),
        );
      case AppUiStyle.glass:
        return SizedBox(
          height: plateHeight,
          child: GlassSurface(
            variant: GlassVariant.card,
            borderRadius: BorderRadius.circular(plateHeight / 2),
            opaque: true,
            child: sized(text(scheme.onSurface)),
          ),
        );
      case AppUiStyle.block:
      case AppUiStyle.chalk:
        return blockMaterialBox(
          context,
          color: Theme.of(context).brightness == Brightness.light
              ? Colors.white
              : scheme.surface,
          shadowOffset: const Offset(2, 2),
          radius: plateHeight / 2,
          child: sized(text(scheme.onSurface)),
        );
      case AppUiStyle.kinari:
        return KinariInset(
          color: scheme.surface,
          radius: plateHeight / 2,
          child: sized(text(scheme.onSurface)),
        );
      case AppUiStyle.flat:
        return Container(
          height: plateHeight,
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(plateHeight / 2),
            border: Border.all(color: scheme.primary),
          ),
          child: sized(text(scheme.onSurface)),
        );
    }
  }

  void _showAll(
    BuildContext context,
    List<({String userId, String name, String seed})> members,
  ) {
    showAppDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360, maxHeight: 480),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: 12),
            children: [
              for (final m in members)
                ListTile(
                  dense: true,
                  leading: MemberAvatar(
                    userId: m.userId,
                    rhingSeed: m.seed,
                    conversationId: data.conversationId,
                    size: 28,
                  ),
                  title: Text(
                    m.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

typedef _AvItem = ({String userId, String seed});

bool _sameIds(List<_AvItem> a, List<_AvItem> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i].userId != b[i].userId) return false;
  }
  return true;
}

/// メンバーのアイコンの列。並びが変わると、残る人は新しい位置へスライドし、新しく出る人は
/// 左からスライドして現れ、消える人は右へ転がって消える（2026-12-07）。
/// 寄合を切り替えるとメッセージ画面ごと作り直されるので、直前に見えていた列を静的に覚え、
/// 新しい列は、そこから動き始める。
class _AvatarStrip extends StatefulWidget {
  const _AvatarStrip({
    required this.items,
    required this.conversationId,
    required this.pending,
    required this.cell,
    required this.size,
  });

  final List<_AvItem> items;
  final String conversationId;
  final bool pending;
  final double cell;
  final double size;

  @override
  State<_AvatarStrip> createState() => _AvatarStripState();
}

class _AvatarStripState extends State<_AvatarStrip>
    with SingleTickerProviderStateMixin {
  /// 今、見えている列。切り替えの直前の列を引き継ぐ為に覚える。
  static _AvatarStripState? _visible;
  static List<_AvItem>? _lastItems;
  static DateTime? _lastAt;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  late List<_AvItem> _from;
  late List<_AvItem> _to;

  bool get _reduceMotion => SchedulerBinding
      .instance
      .platformDispatcher
      .accessibilityFeatures
      .disableAnimations;

  @override
  void initState() {
    super.initState();
    List<_AvItem>? previous = _visible?._to;
    if (previous == null &&
        _lastAt != null &&
        DateTime.now().difference(_lastAt!) < const Duration(seconds: 2)) {
      previous = _lastItems;
    }
    _to = widget.pending && previous != null ? previous : widget.items;
    _from = previous ?? _to;
    if (!_sameIds(_from, _to) && !_reduceMotion) {
      _controller.forward(from: 0);
    } else {
      _from = _to;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (PaneVisibility.of(context)) {
      _visible = this;
    } else if (_visible == this) {
      // 隠れた時も、直前の列として覚える。広い画面では、切り替えた時に、前の画面が隠れる処理と
      // 新しい画面の作成の順が決まっておらず、先に隠れると、引き継ぐ列が無くなり、動きが
      // 始まらない時があった。
      _visible = null;
      _lastItems = _to;
      _lastAt = DateTime.now();
    }
  }

  @override
  void didUpdateWidget(covariant _AvatarStrip old) {
    super.didUpdateWidget(old);
    if (widget.pending || _sameIds(widget.items, _to)) return;
    if (_reduceMotion) {
      _from = _to = widget.items;
      return;
    }
    _from = _to;
    _to = widget.items;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    if (_visible == this) {
      _visible = null;
      _lastItems = _to;
      _lastAt = DateTime.now();
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cell = widget.cell;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOutCubic.transform(_controller.value);
        final fromIndex = {
          for (var i = 0; i < _from.length; i++) _from[i].userId: i,
        };
        final toIndex = {for (var i = 0; i < _to.length; i++) _to[i].userId: i};
        final children = <Widget>[];
        for (var i = 0; i < _to.length; i++) {
          final item = _to[i];
          final fromI = fromIndex[item.userId];
          final double x;
          final double opacity;
          if (fromI != null) {
            x = (fromI + (i - fromI) * t) * cell;
            opacity = 1;
          } else {
            // 新しく出る人は、左から滑り込む。
            x = (i - 1 + t) * cell;
            opacity = t;
          }
          children.add(_slot(item, x, opacity, 0));
        }
        for (var i = 0; i < _from.length; i++) {
          final item = _from[i];
          if (toIndex.containsKey(item.userId)) continue;
          // 消える人は、右へ転がり（進んだ距離に合わせて回る）、薄くなって消える。
          final distance = cell * 2.2 * t;
          final turns = distance / (math.pi * widget.size);
          children.add(
            _slot(item, i * cell + distance, 1 - t, turns * 2 * math.pi),
          );
        }
        final count = _from.length + (_to.length - _from.length) * t;
        return SizedBox(
          width: count * cell,
          height: widget.size,
          child: Stack(clipBehavior: Clip.none, children: children),
        );
      },
    );
  }

  Widget _slot(_AvItem item, double x, double opacity, double angle) {
    return Positioned(
      key: ValueKey(item.userId),
      left: x,
      top: 0,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: angle,
          child: MemberAvatar(
            userId: item.userId,
            rhingSeed: item.seed,
            conversationId: widget.conversationId,
            size: widget.size,
          ),
        ),
      ),
    );
  }
}
