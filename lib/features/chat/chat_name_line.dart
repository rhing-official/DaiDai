import '../../theme/slant/slant_theme.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter/semantics.dart';
import '../../providers/group_providers.dart';
import '../../providers/repository_providers.dart';
import '../../widgets/pane_visibility.dart';
import '../../providers/user_providers.dart';
import '../../utils/member_sort.dart';
import '../../widgets/app_dialog.dart';
import '../../models/app_ui_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../theme/block/block_theme.dart';
import '../../widgets/gekiga/gekiga_rect_box.dart';
import '../../widgets/gekiga/gekiga_icon_badge.dart';
import '../../widgets/glass/glass_surface.dart';
import '../../widgets/kinari_surface.dart';
import '../call/call_avatar.dart';
import 'chat_screen.dart' show MemberAvatar;
import 'user_profile_card_dialog.dart';
import '../../theme/gekiga/gekiga_theme.dart';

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
    final countPrefix = showName ? '$title (' : '(';
    final label = showCount
        ? '$countPrefix${members.length})'
        : (showName ? title : '');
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
                        child: showCount
                            ? _RollingCount(
                                carry: _countCarry,
                                conversationId: data.conversationId,
                                prefix: countPrefix,
                                value: members.length,
                                suffix: ')',
                                style: style.copyWith(color: textColor),
                              )
                            : Text(
                                label,
                                maxLines: 1,
                                softWrap: false,
                                style: style.copyWith(color: textColor),
                              ),
                      ),
                    ),
                  ),
                // 読み込み中は、直前の並びを保つ為に残す。メンバーのいない行も残し、直前の
                // アイコンを転がして消す。
                if (shown > 0 || data.pending || data.memberIds.isEmpty) ...[
                  if (label.isNotEmpty && shown > 0) const SizedBox(width: 8),
                  // 切り替えの動きの途中は、前の寄合の列の幅が残るので、行の残りで止める。
                  Flexible(
                    child: _AvatarStrip(
                      items: [
                        for (var i = 0; i < shown; i++)
                          (
                            userId: members[i].userId,
                            seed: members[i].seed,
                            conversationId: data.conversationId,
                          ),
                      ],
                      conversationId: data.conversationId,
                      pending: data.pending,
                      cell: cell,
                      size: _radius * 2,
                    ),
                  ),
                ],
                if (extra > 0 && !data.pending)
                  _RollingCount(
                    carry: _extraCarry,
                    conversationId: data.conversationId,
                    prefix: '+',
                    value: extra,
                    style: plusStyle,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 札の左右の余白。劇画は、枠が太いので、文字に重ならないよう広く取る。枠をアイコンと同じ太さにした為、22から16へ縮めた。
  static double _padX(AppUiStyle style) => style == AppUiStyle.gekiga ? 16 : 12;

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
          // 隣のアイコン（GekigaIconBadge size 32）と枠の太さを揃える。基準が48のままだと太い。
          thicknessBase: 32,
          child: SizedBox(
            height: plateHeight,
            child: Center(
              widthFactor: 1,
              child: Padding(
                padding: pad,
                child: text(gekigaTextColor(context)),
              ),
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
      case AppUiStyle.slant:
        return Container(
          height: plateHeight,
          decoration: slantDecoration(color: scheme.surface),
          child: sized(text(scheme.onSurface)),
        );
      case AppUiStyle.flat:
        return Container(
          height: plateHeight,
          decoration: appBoxDecoration(
            context,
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
          child: Consumer(
            builder: (context, ref, _) {
              // 押した時に自分のidが分かるよう、開いている間は購読する。
              ref.watch(authStateProvider);
              return ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  for (final m in members)
                    ListTile(
                      minTileHeight: 60,
                      leading: MemberAvatar(
                        userId: m.userId,
                        rhingSeed: m.seed,
                        conversationId: data.conversationId,
                        size: 44,
                      ),
                      title: Text(
                        m.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 18),
                      ),
                      // 一覧は残し、上にプロフィールカードを重ねる。
                      onTap: () => _openProfileCard(context, ref, m.userId),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// 送信者のアイコンを押した時と同じプロフィールカードを開く（2026-12-08）。
  Future<void> _openProfileCard(
    BuildContext context,
    WidgetRef ref,
    String userId,
  ) async {
    final myId = ref.read(authStateProvider).value?.uid;
    if (myId == null) return;
    final repository = ref.read(userRepositoryProvider);
    final me = await repository.getUser(myId);
    final user = await repository.getUser(userId);
    if (me == null || user == null || !context.mounted) return;
    await UserProfileCardDialog.show(
      context,
      currentUser: me,
      user: user,
      conversationId: data.conversationId,
    );
  }
}

/// 直前に画面に見えていた値の引き継ぎ（2026-12-08）。寄合を切り替えるとメッセージ画面ごと
/// 作り直され、広い画面の語らいの切り替えでは、残してある画面を見せ直す。どちらでも、直前に
/// 見えていた値から動き始められるようにする。
class _Carry<T> {
  Object? _owner;
  late String _ownerConversationId;
  late T Function() _read;
  ({String conversationId, T value})? _last;
  DateTime? _at;

  /// 今見えている値。無ければ、2秒以内に隠れた・閉じた値。
  ({String conversationId, T value})? get previous {
    if (_owner != null) {
      return (conversationId: _ownerConversationId, value: _read());
    }
    if (_at != null &&
        DateTime.now().difference(_at!) < const Duration(seconds: 2)) {
      return _last;
    }
    return null;
  }

  void show(Object owner, String conversationId, T Function() read) {
    _owner = owner;
    _ownerConversationId = conversationId;
    _read = read;
  }

  /// 隠れる処理と、次の画面が現れる処理の順は決まっていないので、先に隠れた時も値を覚える。
  void hide(Object owner) {
    if (_owner != owner) return;
    _last = (conversationId: _ownerConversationId, value: _read());
    _at = DateTime.now();
    _owner = null;
  }

  void reset() {
    _owner = null;
    _last = null;
    _at = null;
  }
}

/// 引き継ぐ値は、行き先だけでなく、始点と進み具合も持つ。動きの途中で画面が切り替わっても、
/// 続きから動かす為（看板の収納の途中の切り替え、2026-12-08）。[progress]は、止まっていれば1。
typedef _StripState = ({
  List<_AvItem> from,
  List<_AvItem> to,
  bool rollIn,
  double progress,
});
typedef _CountState = ({int? from, int to, double progress});

final _iconCarry = _Carry<_StripState>();
final _countCarry = _Carry<_CountState>();
final _extraCarry = _Carry<_CountState>();

/// テストの間で、引き継ぎの値を持ち越さない。
@visibleForTesting
void resetNameLineCarry() {
  _iconCarry.reset();
  _countCarry.reset();
  _extraCarry.reset();
}

const _moveDuration = Duration(milliseconds: 450);

bool get _reduceMotion => SemanticsBinding.instance.disableAnimations;

/// 縦画面は、語らい一覧・寄合一覧とメッセージ画面を同時に表示できないので、メッセージ画面を
/// 表示する度に、前の値から変化させず、毎回現れる動きにする（2026-12-08、ユーザー指示。
/// 2026-12-12、同じ語らいへの入り直しや寄合タブの切り替えでも再生するよう、別の語らいから来た時
/// だけという条件を外した）。
bool _appears(BuildContext context) =>
    MediaQuery.orientationOf(context) == Orientation.portrait;

/// [prefix]と[suffix]に挟んだ数。値が変わると、途中の数を順に送りながら変わる。増える時は
/// 下から上へ、減る時は逆（2026-12-08）。現れる時は、数字が下から入る。
class _RollingCount extends StatefulWidget {
  const _RollingCount({
    required this.carry,
    required this.conversationId,
    required this.prefix,
    required this.value,
    required this.style,
    this.suffix = '',
  });

  final _Carry<_CountState> carry;
  final String conversationId;
  final String prefix;
  final int value;
  final String suffix;
  final TextStyle style;

  @override
  State<_RollingCount> createState() => _RollingCountState();
}

class _RollingCountState extends State<_RollingCount>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _moveDuration,
  );
  bool? _wasVisible;

  /// 数え始めの値。nullは、現れる動き。
  int? _from;
  late int _to;

  double get _t => Curves.easeInOutCubic.transform(_controller.value);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = PaneVisibility.of(context);
    // 向きの変化でも呼ばれるので、動かすのは、作った時と、見えるようになった時だけ。
    MediaQuery.orientationOf(context);
    if (_wasVisible == null || (visible && !_wasVisible!)) _start();
    _wasVisible = visible;
    if (visible) {
      widget.carry.show(
        this,
        widget.conversationId,
        () => (
          from: _from,
          to: _to,
          progress: _controller.isAnimating ? _controller.value : 1.0,
        ),
      );
    } else {
      widget.carry.hide(this);
    }
  }

  void _start() {
    final previous = widget.carry.previous;
    final last = previous?.value;
    if (last != null &&
        !_appears(context) &&
        last.progress < 1 &&
        previous!.conversationId == widget.conversationId &&
        last.to == widget.value &&
        !_reduceMotion) {
      _from = last.from;
      _to = last.to;
      _controller.forward(from: last.progress);
      return;
    }
    _to = widget.value;
    final appear = _appears(context);
    // 直前が、アイコンの無い行（人数を出さない語らい）なら、数も現れる動きにする。
    final fromNothing = _iconCarry.previous?.value.to.isEmpty ?? false;
    _from = appear || fromNothing ? null : last?.to ?? _to;
    if (!_reduceMotion && _from != _to) {
      _controller.forward(from: 0);
    } else {
      _from = _to;
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant _RollingCount old) {
    super.didUpdateWidget(old);
    if (widget.value == _to) return;
    if (_reduceMotion) {
      _from = _to = widget.value;
      return;
    }
    // 現れる途中で数が分かり直した時は、現れる動きのまま、行き先だけを替える。
    if (_from == null && _controller.isAnimating) {
      _to = widget.value;
      return;
    }
    final from = _from;
    _from = from == null ? _to : (from + (_to - from) * _t).round();
    _to = widget.value;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    widget.carry.hide(this);
    _controller.dispose();
    super.dispose();
  }

  Widget _text(String text) =>
      Text(text, maxLines: 1, softWrap: false, style: widget.style);

  Widget _shifted(String text, double dy) =>
      FractionalTranslation(translation: Offset(0, dy), child: _text(text));

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        // 動いていない間は、1つの文字にする。
        if (!_controller.isAnimating && _controller.value == 1) {
          return _text('${widget.prefix}$_to${widget.suffix}');
        }
        final from = _from;
        final List<Widget> digits;
        if (from == null) {
          digits = [_shifted('$_to', 1 - _t)];
        } else {
          final v = from + (_to - from) * _t;
          final low = v.floor();
          final part = v - low;
          digits = [
            _shifted('$low', -part),
            if (part > 0) _shifted('${low + 1}', 1 - part),
          ];
        }
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _text(widget.prefix),
            ClipRect(child: Stack(children: digits)),
            if (widget.suffix.isNotEmpty) _text(widget.suffix),
          ],
        );
      },
    );
  }
}

/// [conversationId]は、そのアイコンを出していた語らい。消えていくアイコンは、前の語らいの
/// カードで描く。
typedef _AvItem = ({String userId, String seed, String conversationId});

bool _sameIds(List<_AvItem> a, List<_AvItem> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i].userId != b[i].userId ||
        a[i].conversationId != b[i].conversationId) {
      return false;
    }
  }
  return true;
}

/// メンバーのアイコンの列。並びが変わると、残る人は新しい位置へスライドし、新しく出る人は
/// 左からスライドして現れ、消える人は右へ転がって消える（2026-12-07）。
/// 直前に見えていた列を[_Carry]で引き継ぎ、そこから動き始める。縦画面で別の語らいから来た時は、
/// 全員が左から転がって現れる（2026-12-08）。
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
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _moveDuration,
  );
  bool? _wasVisible;
  late List<_AvItem> _from;
  late List<_AvItem> _to;

  /// 左から転がって現れる動きか。
  bool _rollIn = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = PaneVisibility.of(context);
    MediaQuery.orientationOf(context);
    if (_wasVisible == null || (visible && !_wasVisible!)) _start();
    _wasVisible = visible;
    if (visible) {
      _iconCarry.show(
        this,
        widget.conversationId,
        () => (
          from: _from,
          to: _to,
          rollIn: _rollIn,
          progress: _controller.isAnimating ? _controller.value : 1.0,
        ),
      );
    } else {
      _iconCarry.hide(this);
    }
  }

  void _start() {
    final previous = _iconCarry.previous;
    final last = previous?.value;
    if (last != null &&
        !_appears(context) &&
        last.progress < 1 &&
        previous!.conversationId == widget.conversationId &&
        (widget.pending || _sameIds(widget.items, last.to)) &&
        !_reduceMotion) {
      _from = last.from;
      _to = last.to;
      _rollIn = last.rollIn;
      _controller.forward(from: last.progress);
      return;
    }
    _rollIn = _appears(context);
    if (_rollIn) {
      // メンバーの読み込み中は、何も出さずに待つ。
      _from = const [];
      _to = widget.pending ? const [] : widget.items;
    } else {
      _to = widget.pending && last != null ? last.to : widget.items;
      _from = last?.to ?? _to;
    }
    if (!_sameIds(_from, _to) && !_reduceMotion) {
      _controller.forward(from: 0);
    } else {
      _from = _to;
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
    // 現れる途中で並びが分かり直した時は、現れる動きのまま、行き先だけを替える。
    if (_rollIn && _from.isEmpty && _controller.isAnimating) {
      _to = widget.items;
      return;
    }
    _from = _to;
    _to = widget.items;
    if (_from.isNotEmpty) _rollIn = false;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _iconCarry.hide(this);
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
          var angle = 0.0;
          if (_rollIn && _from.isEmpty) {
            // 左から転がって現れる。退場の動きを、左右反対にしたもの。
            final distance = cell * 2.2 * (1 - t);
            x = i * cell - distance;
            opacity = t;
            angle = -distance / (math.pi * widget.size) * 2 * math.pi;
          } else if (fromI != null) {
            x = (fromI + (i - fromI) * t) * cell;
            opacity = 1;
          } else {
            // 新しく出る人は、左から滑り込む。
            x = (i - 1 + t) * cell;
            opacity = t;
          }
          children.add(_slot(item, x, opacity, angle));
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
        // 現れる時は、最初から行き先の幅を取り、「+n」を動かさない。
        final count = _rollIn && _from.isEmpty
            ? _to.length.toDouble()
            : _from.length + (_to.length - _from.length) * t;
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
            conversationId: item.conversationId,
            size: widget.size,
          ),
        ),
      ),
    );
  }
}
