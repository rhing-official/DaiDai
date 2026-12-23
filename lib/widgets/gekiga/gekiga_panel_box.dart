import '../impact_motion.dart' show ImpactReportScope, TileImpactState;
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../models/nav_chip_layout.dart';
import '../../theme/gekiga/gekiga_colors.dart';
import '../liquid_sim.dart';
import '../liquid_tile_group.dart';
import '../ring_list_scope.dart' show FaceHidden;
import 'monochrome_box.dart';
import '../../theme/gekiga/gekiga_theme.dart';

/// [GekigaTileContent]で使う「アイコン＋タイトル／サブタイトル＋末尾
/// ウィジェット」のタップ可能なRow。外枠（手描き風ジグザグ矩形）は
/// [GekigaJointedTileList]・[GekigaJointedPair]のように、複数の箱を
/// まとめて描く側が別途描く（2026-08-04、単体で外枠を持つ`GekigaPanelBox`/
/// `GekigaMenuTile`は、隣接ブロックの接合デザイン導入に伴い全ての
/// 呼び出し元を`GekigaJointedTileList`等へ置き換えたため削除した）。
class GekigaTileContent extends StatelessWidget {
  const GekigaTileContent({
    required this.title,
    this.leading,
    this.subtitle,
    this.trailing,
    this.selected = false,
    this.onTap,
    this.contentPadding,
    this.titleFontSize,
    super.key,
  });

  final Widget? leading;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;

  /// 既定（横12・縦16、`ListTile`の実効値に揃えたサイズ）より行を大きく
  /// したい呼び出し元向けのオプトイン上書き（2026-08-27追加、設定・
  /// 身だしなみのモバイル版カテゴリ一覧向け）。省略時は他の全ての呼び出し
  /// 元と同じ既定値のまま変わらない。
  final EdgeInsetsGeometry? contentPadding;

  /// [contentPadding]と同じ理由でのオプトイン上書き。省略時は
  /// `textTheme.titleMedium`の既定サイズのまま。
  final double? titleFontSize;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? GekigaColors.panel : gekigaTextColor(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: _gekigaTileContent(
          context: context,
          fg: fg,
          leading: leading,
          title: title,
          subtitle: subtitle,
          trailing: trailing,
          contentPadding: contentPadding,
          titleFontSize: titleFontSize,
        ),
      ),
    );
  }
}

/// [GekigaTileContent]で使う「アイコン＋タイトル／サブタイトル＋末尾
/// ウィジェット」のレイアウト。
///
/// パディング・フォントサイズは、フラットスタイルの`ListTile`が実際に
/// 使う値に揃えている（2026-08-04変更。以前はvertical:24等、独自の
/// 大きめの値を試行錯誤していたが、フラット/劇画スタイルの切り替えで
/// ブロックの縦幅・座標・フォントサイズが変わってしまうとの指摘を受けた）。
/// `ListTile`は`contentPadding`をそのまま高さに反映するのではなく、
/// 1行なら56dp・2行なら72dpという最小高さを内部で強制するため
/// （`contentPadding: horizontal:16, vertical:8`が既定でも実際の見た目は
/// この最小高さぶん中央寄せされる）、ここではその強制後の実効値
/// （縦: 概ね(56-24)/2=16、横: 16）を直接使う。フォントサイズも
/// `ListTile.title`/`ListTile.subtitle`の既定と同じ`titleMedium`/
/// `bodyMedium`にする（`AppTheme`/`GekigaTheme`とも既定のMaterial
/// テキストテーマをそのまま使っている為、両スタイルで同じサイズになる）。
Widget _gekigaTileContent({
  required BuildContext context,
  required Color fg,
  required Widget? leading,
  required Widget title,
  required Widget? subtitle,
  required Widget? trailing,
  EdgeInsetsGeometry? contentPadding,
  double? titleFontSize,
}) {
  final textTheme = Theme.of(context).textTheme;
  return Padding(
    // 横方向は12（2026-08-05変更、以前は20→16の順で拡げていたが、名前を
    // 一定文字数で切るようにしたことでテキストが十分短くなり、逆に余白が
    // 文字に対して広すぎるとの指摘を受けたため詰めた）。縦方向は
    // 上記の`ListTile`高さ整合のため16のまま変更しない。
    // （[contentPadding]が指定されていれば上書きする。2026-08-27追加）
    padding:
        contentPadding ??
        const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leading != null) ...[
          IconTheme.merge(
            data: IconThemeData(color: fg),
            child: leading,
          ),
          const SizedBox(width: 10),
        ],
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DefaultTextStyle.merge(
                style: textTheme.titleMedium?.copyWith(
                  color: fg,
                  fontSize: titleFontSize,
                ),
                child: title,
              ),
              if (subtitle != null)
                DefaultTextStyle.merge(
                  style: textTheme.bodyMedium?.copyWith(
                    color: fg.withValues(alpha: 0.75),
                  ),
                  child: subtitle,
                ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          IconTheme.merge(
            data: IconThemeData(color: fg),
            child: trailing,
          ),
        ],
      ],
    ),
  );
}

/// [GekigaTileContent]のボタン版。アイコン付き横並びの内容ではなく、
/// ボタンらしいテキスト（＋任意のアイコン）を返す。単体で使う場合は
/// `GekigaJointedTileList(seeds: [seed], selectedFlags: [selected], children: [GekigaButton(...)])`
/// のように要素数1のリストとして渡し、[_GekigaJointedList]のモノクロ
/// ボックス描画をそのまま「単体の枠付きボタン」として再利用する
/// （2026-08-04新規、身だしなみの保存/削除/追加ボタン向け）。[selected]は
/// 選択状態ではなく、他の劇画UI要素と同じ「選択中=白地黒文字／未選択=黒地
/// 白文字」のルールをボタンの強弱表現に転用したもの（true＝主要操作、
/// false＝副次的操作）。
class GekigaButton extends StatelessWidget {
  const GekigaButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.selected = true,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    // 押せない間（[onPressed]がnull）は、文字を薄くしてグレーアウトに見せる（2026-11-08）。
    final base = selected ? GekigaColors.panel : gekigaTextColor(context);
    final fg = onPressed == null ? base.withValues(alpha: 0.4) : base;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: fg, size: 18),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: TextStyle(color: fg, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [GekigaJointedTileList]・[GekigaJointedPair]で使う、複数の箱を並べる
/// 実装本体（2026-08-04追加、2026-08-05に「隙間なく接する」設計から
/// 「各箱を独立させ、間に[_gap]を空ける」設計へ変更。可変幅の箱同士を
/// 無理に接合させるとサイズ調整や見た目の破綻が起きやすく、素直に間隔を
/// 空けたほうが単純で確実という判断）。
///
/// 各箱は直角の矩形で、`MonochromeBoxPainter`（ホーム画面ナビチップ等の
/// 「メニューチップ」と同じ黒外枠→白内枠→塗り色の3層）で描く
/// （2026-08-05、独自の塗り1色＋線1色描画から変更。以前は黒枠が殆ど
/// 見えなかった不具合の原因）。角の形は変えず、代わりに箱毎の`seed`で
/// 枠の太さを僅かに変化させることで些細な手作り感を出す
/// （[MonochromeBoxPainter]参照）。
class _GekigaJointedList extends MultiChildRenderObjectWidget {
  const _GekigaJointedList({
    required this.axis,
    required this.seeds,
    required this.selectedFlags,
    required this.horizontal,
    required this.water,
    required this.reveal,
    required this.uniform,
    required this.faceless,
    required super.children,
  });

  /// 選択中の箱は、面（外枠・内枠・塗り）を描かない（揺らぎ、2026-12-12）。
  final bool faceless;

  /// 縦積みの時、全ての箱を、一番大きい箱の幅と高さに揃えるか（[GekigaJointedTileList.uniform]）。
  final bool uniform;

  /// 選択色を水で移す時の、水の計算（無ければ、従来どおり即時に切り替える）。
  final LiquidSim? water;

  /// 選択色を、滑り・描きで移す時の窓口（水が無い時に使う。無ければ、即時に切り替える）。
  final TileReveal? reveal;
  final Axis axis;
  final NavChipAlignment horizontal;
  final List<int> seeds;
  final List<bool> selectedFlags;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderGekigaJointedList(
      axis: axis,
      seeds: seeds,
      selectedFlags: selectedFlags,
      horizontal: horizontal,
      water: water,
      reveal: reveal,
      uniform: uniform,
      faceless: faceless,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderGekigaJointedList renderObject,
  ) {
    renderObject
      ..axis = axis
      ..seeds = seeds
      ..selectedFlags = selectedFlags
      ..horizontal = horizontal
      ..water = water
      ..reveal = reveal
      ..uniform = uniform
      ..faceless = faceless;
  }
}

/// 語らい一覧・寄合一覧・プルダウン（設定/身だしなみのドリルダウン）で
/// 使う、縦積みの接合リスト。[GekigaMenuTile]の内容（アイコン＋テキスト
/// のRow）をそのまま[children]に渡す（タップ処理は各子に持たせる）。
class GekigaJointedTileList extends StatelessWidget {
  const GekigaJointedTileList({
    required this.seeds,
    required this.selectedFlags,
    required this.children,
    this.axis = Axis.vertical,
    this.horizontal = NavChipAlignment.start,
    this.uniform = false,
    super.key,
  });

  /// 縦積みの時、全ての箱を、一番大きい箱の幅と高さに揃える（2026-12-10、設定・身だしなみの
  /// 項目一覧用）。揃えた後の全体の幅は、一番大きい箱の幅になる。
  final bool uniform;

  /// 縦積みの時、各箱を一覧の左端・中央・右端のどこへ揃えるか（2026-11-02、
  /// 項目一覧の右揃え用に追加、2026-11-23に中央揃えへ対応）。`start`以外を
  /// 指定すると、一覧は利用可能な幅いっぱいに広がる。
  final NavChipAlignment horizontal;

  final List<int> seeds;
  final List<bool> selectedFlags;
  final List<Widget> children;

  /// 並べる向き（既定は縦積み）。横並び・可変個数の一覧（`RoomTabBar`の
  /// 寄合タブ等）にも使えるよう2026-08-06追加。`GekigaJointedPair`
  /// （横並び2個専用）とは別に、任意個数を横に並べたい場合はこちらに
  /// `Axis.horizontal`を渡す。
  final Axis axis;

  /// 箱同士の間隔（`_RenderGekigaJointedList._gap`と同じ値）。呼び出し元
  /// （`RoomTabBar._chunkIntoRows`）が折り返し判定の幅見積りにこの値を
  /// そのまま使えるよう、2026-09-08に公開定数として切り出した（間隔の
  /// 出どころを1箇所に保つため、`_RenderGekigaJointedList`側もこの値を
  /// 参照する）。
  static const double gap = 8;

  @override
  Widget build(BuildContext context) {
    // 揺らぎの間、揺らぎの行（[FlickerRowOverlay]の[FaceBlock]）と、選択の動きの一覧（[LiquidTileGroup]）の
    // 中の箱は、面を持たない。2枚のラベルの重なりに、背景が見える（2026-12-12）。ラジオなど、選択の動きの
    // 対象でない箱は、揺らぎの行の外に在るので、選択中でも面を残す（2026-12-13、ユーザー報告）。
    return _JointedRevealHost(
      axis: axis,
      seeds: seeds,
      selectedFlags: selectedFlags,
      horizontal: horizontal,
      uniform: uniform,
      faceless: FaceHidden.of(context),
      children: children,
    );
  }
}

/// 接合リストを描く。選択色を、水・滑り・描きに合わせて描く窓口を用意する（2026-11-27）。
/// 並びが水・滑り・描きの項目グループ（`LiquidTileGroup`）の中なら、その動きを使う。
/// グループの外でも、各箱を[DrawIndexScope]で包み、描きの項目が進み具合を知らせられるようにする
/// （箱の塗りと、項目の文字が、同じ進み具合で現れる）。
class _JointedRevealHost extends StatefulWidget {
  const _JointedRevealHost({
    required this.axis,
    required this.seeds,
    required this.selectedFlags,
    required this.horizontal,
    required this.children,
    this.uniform = false,
    this.faceless = false,
  });

  final bool faceless;
  final bool uniform;
  final Axis axis;
  final List<int> seeds;
  final List<bool> selectedFlags;
  final NavChipAlignment horizontal;
  final List<Widget> children;

  @override
  State<_JointedRevealHost> createState() => _JointedRevealHostState();
}

class _JointedRevealHostState extends State<_JointedRevealHost> {
  final TileDrawProgress _progress = TileDrawProgress();
  // 衝撃の項目が、蹴りの位置と満ちる進み具合を知らせる先（箱自体も、文字と同じに動かす為、2026-12-13）。
  final TileImpactState _impact = TileImpactState();
  late final TileReveal _ownReveal = ImpactReveal(
    _impact,
    DrawReveal(_progress),
  );

  @override
  void dispose() {
    _impact.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groupReveal = LiquidTileGroup.revealOf(context);
    return _GekigaJointedList(
      axis: widget.axis,
      seeds: widget.seeds,
      selectedFlags: widget.selectedFlags,
      horizontal: widget.horizontal,
      water: LiquidTileGroup.simOf(context),
      reveal: groupReveal ?? _ownReveal,
      uniform: widget.uniform,
      faceless: widget.faceless,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          DrawIndexScope(
            // 子のキーを引き継ぐ（並べ替えで、子の状態が位置に引きずられない為）。
            // GlobalKeyは引き継がない。子が同じ鍵を持つので、親子で同じ鍵が重なり、
            // 「Multiple widgets used the same GlobalKey」で落ちる。子の鍵だけで状態は保てる。
            key: widget.children[i].key is GlobalKey
                ? null
                : widget.children[i].key,
            progress: _progress,
            index: i,
            child: ImpactReportScope(
              state: _impact,
              index: i,
              child: widget.children[i],
            ),
          ),
      ],
    );
  }
}

/// 一対/広場の切り替えタブ（[_CategoryTab]）用の、横並び2個専用の接合ペア。
class GekigaJointedPair extends StatelessWidget {
  const GekigaJointedPair({
    required this.leftSeed,
    required this.leftSelected,
    required this.left,
    required this.rightSeed,
    required this.rightSelected,
    required this.right,
    super.key,
  });

  final int leftSeed;
  final bool leftSelected;
  final Widget left;
  final int rightSeed;
  final bool rightSelected;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return _JointedRevealHost(
      axis: Axis.horizontal,
      seeds: [leftSeed, rightSeed],
      selectedFlags: [leftSelected, rightSelected],
      horizontal: NavChipAlignment.start,
      // 揺らぎの間は、箱の面を描かない（[GekigaJointedTileList]と同じ、2026-12-13）。
      faceless: FaceHidden.of(context),
      children: [left, right],
    );
  }
}

/// 箱の枠の太さの基準（一覧・トグルの箱と同じ固定値）。ボタンなど別の部品でも
/// 枠の太さを揃えたい場面で渡す（2026-11-09）。
const double kGekigaBoxThicknessBase = 48;

class _JointedParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderGekigaJointedList extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _JointedParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _JointedParentData> {
  _RenderGekigaJointedList({
    required Axis axis,
    required List<int> seeds,
    required List<bool> selectedFlags,
    required NavChipAlignment horizontal,
    LiquidSim? water,
    TileReveal? reveal,
    bool uniform = false,
    bool faceless = false,
  }) : _uniform = uniform,
       _faceless = faceless,
       _water = water,
       _reveal = reveal,
       _axis = axis,
       _seeds = seeds,
       _selectedFlags = selectedFlags,
       _horizontal = horizontal;

  // 上記コンストラクタは`this._axis`等の初期化フォームに出来ない
  // （引数名`axis`とpublicなsetter`axis`が衝突する為）。lintの
  // `prefer_initializing_formals`は意図的に無視する。

  /// 箱同士の間隔（2026-08-05追加。接合を廃止した代わりに、隙間で
  /// それぞれの箱を独立して見せる）。値自体は[GekigaJointedTileList.gap]
  /// を参照する（2026-09-08、`RoomTabBar`の折り返し判定と値をずれさせない
  /// ため公開定数に統一）。
  static const double _gap = GekigaJointedTileList.gap;

  /// 枠の太さの基準値（2026-08-05追加）。`MonochromeBoxPainter`の
  /// `thicknessBase`に箱自身のサイズ（`box.size.shortestSide`）を渡すと、
  /// 長い名前で箱が大きくなるほど枠まで太くなってしまい、一覧内で箱毎に
  /// 枠の太さがバラつく不具合になっていた。箱のサイズに関わらず常にこの
  /// 固定値を使うことで、枠の太さを揃える。
  static const double _fixedThicknessBase = kGekigaBoxThicknessBase;

  Axis _axis;
  set axis(Axis value) {
    if (_axis == value) return;
    _axis = value;
    markNeedsLayout();
  }

  bool _uniform;
  set uniform(bool value) {
    if (_uniform == value) return;
    _uniform = value;
    markNeedsLayout();
  }

  NavChipAlignment _horizontal;
  set horizontal(NavChipAlignment value) {
    if (_horizontal == value) return;
    _horizontal = value;
    markNeedsLayout();
  }

  LiquidSim? _water;
  set water(LiquidSim? value) {
    if (identical(_water, value)) return;
    if (attached) _water?.removeListener(markNeedsPaint);
    _water = value;
    if (attached) _water?.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  TileReveal? _reveal;
  set reveal(TileReveal? value) {
    if (identical(_reveal, value)) return;
    if (attached) _reveal?.listenable.removeListener(markNeedsPaint);
    _reveal = value;
    if (attached) _reveal?.listenable.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _water?.addListener(markNeedsPaint);
    _reveal?.listenable.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _water?.removeListener(markNeedsPaint);
    _reveal?.listenable.removeListener(markNeedsPaint);
    super.detach();
  }

  List<int> _seeds;
  set seeds(List<int> value) {
    if (listEquals(_seeds, value)) return;
    _seeds = value;
    markNeedsPaint();
  }

  bool _faceless;
  set faceless(bool value) {
    if (_faceless == value) return;
    _faceless = value;
    markNeedsPaint();
  }

  List<bool> _selectedFlags;
  set selectedFlags(List<bool> value) {
    if (listEquals(_selectedFlags, value)) return;
    _selectedFlags = value;
    markNeedsPaint();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _JointedParentData) {
      child.parentData = _JointedParentData();
    }
  }

  List<RenderBox> _collectChildren() {
    final list = <RenderBox>[];
    var child = firstChild;
    while (child != null) {
      list.add(child);
      child = (child.parentData! as _JointedParentData).nextSibling;
    }
    return list;
  }

  @override
  void performLayout() {
    final vertical = _axis == Axis.vertical;
    final loose = vertical
        ? BoxConstraints(maxWidth: constraints.maxWidth)
        : BoxConstraints(maxHeight: constraints.maxHeight);
    var main = 0.0;
    var cross = 0.0;
    var isFirst = true;
    var child = firstChild;
    while (child != null) {
      child.layout(loose, parentUsesSize: true);
      if (!isFirst) main += _gap;
      isFirst = false;
      final childParentData = child.parentData! as _JointedParentData;
      childParentData.offset = vertical ? Offset(0, main) : Offset(main, 0);
      final childSize = child.size;
      main += vertical ? childSize.height : childSize.width;
      final childCross = vertical ? childSize.width : childSize.height;
      if (childCross > cross) cross = childCross;
      child = childParentData.nextSibling;
    }
    if (_uniform && vertical && firstChild != null) {
      // 全ての箱を、一番大きい箱の幅と高さに揃えて、並べ直す。
      var maxW = 0.0;
      var maxH = 0.0;
      for (final c in _collectChildren()) {
        maxW = math.max(maxW, c.size.width);
        maxH = math.max(maxH, c.size.height);
      }
      var y = 0.0;
      var c = firstChild;
      while (c != null) {
        c.layout(
          BoxConstraints.tightFor(width: maxW, height: maxH),
          parentUsesSize: true,
        );
        final data = c.parentData! as _JointedParentData;
        data.offset = Offset(0, y);
        y += maxH + _gap;
        c = data.nextSibling;
      }
      cross = maxW;
      main = y - _gap;
    }
    final stretch = vertical && _horizontal != NavChipAlignment.start;
    if (stretch && constraints.maxWidth.isFinite) {
      cross = constraints.maxWidth;
    }
    size = constraints.constrain(
      vertical ? Size(cross, main) : Size(main, cross),
    );
    if (stretch) {
      var c = firstChild;
      while (c != null) {
        final data = c.parentData! as _JointedParentData;
        final extra = size.width - c.size.width;
        data.offset = Offset(
          _horizontal == NavChipAlignment.end ? extra : extra / 2,
          data.offset.dy,
        );
        c = data.nextSibling;
      }
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    // 行分割の幅見積りに万一の誤差があり子の合計幅が[size]を超えても、
    // はみ出した内容が隣接ウィジェット（`RoomTabBar`の「＋」ボタン等）の
    // 上に描画されないよう、常に自身の[size]でクリップする
    // （2026-09-08追加の安全策）。
    // 衝撃の蹴りの最中は、蹴りの分だけ範囲を広げる（箱自体が動く為、2026-12-13）。
    final outset = _reveal?.outset ?? EdgeInsets.zero;
    context.pushClipRect(
      needsCompositing,
      offset,
      outset.inflateRect(Offset.zero & size),
      _paintChildren,
    );
  }

  void _paintChildren(PaintingContext context, Offset offset) {
    final boxes = _collectChildren();
    for (var i = 0; i < boxes.length; i++) {
      final box = boxes[i];
      final childParentData = box.parentData! as _JointedParentData;
      final vertices = [
        Offset.zero,
        Offset(box.size.width, 0),
        Offset(box.size.width, box.size.height),
        Offset(0, box.size.height),
      ];
      final selected = _selectedFlags[i];
      // 揺らぎ: 面（外枠・内枠・塗り）を描かない。選択中でない箱も同じ（2026-12-13、ユーザー指示。
      // 他のスタイルと同じく、部品を削除する）。
      if (_faceless) continue;
      final water = _water;
      // 衝撃の蹴りの分、面をずらす（子の中身は、`ImpactTile`の`Transform`が、同じ値で動かす）。
      final kick = _reveal?.offsetOf(i) ?? Offset.zero;
      context.canvas
        ..save()
        ..translate(
          offset.dx + childParentData.offset.dx + kick.dx,
          offset.dy + childParentData.offset.dy + kick.dy,
        );
      final reveal = _reveal;
      if (water == null && reveal != null) {
        // 滑り・描きで移す時: 選ばれていない形を描き、その上に、選ばれた形を、動きが現した
        // 範囲だけ重ねる（水と同じ。以前は、選ばれた瞬間に箱が塗り替わり、項目の文字の色と
        // 食い違っていた、2026-11-27）。動きの情報が無い箱は、選ばれているかどうかで決める。
        MonochromeBoxPainter(
          vertices: vertices,
          thicknessBase: _fixedThicknessBase,
          fillColor: GekigaColors.panel,
          seed: _seeds[i],
        ).paint(context.canvas, box.size);
        final seed = _seeds[i];
        reveal.paintRevealed(
          context.canvas,
          i,
          box.size,
          selected,
          () => MonochromeBoxPainter(
            vertices: vertices,
            thicknessBase: _fixedThicknessBase,
            fillColor: GekigaColors.onPanel,
            seed: seed,
            invert: true,
          ).paint(context.canvas, box.size),
        );
      } else if (water == null) {
        MonochromeBoxPainter(
          vertices: vertices,
          thicknessBase: _fixedThicknessBase,
          fillColor: selected ? GekigaColors.onPanel : GekigaColors.panel,
          seed: _seeds[i],
          invert: selected,
        ).paint(context.canvas, box.size);
      } else {
        // 水で移す時: 選ばれていない形を描き、その上に、選ばれた形（白い外枠・黒い中枠・
        // 白い塗り）を、水の領域だけ現す。水が収まった時は、オフの時と同じ見た目になる。
        MonochromeBoxPainter(
          vertices: vertices,
          thicknessBase: _fixedThicknessBase,
          fillColor: GekigaColors.panel,
          seed: _seeds[i],
        ).paint(context.canvas, box.size);
        final Path? region;
        if (water.tanks[i] == null) {
          // まだ水槽が無い間は、最初から選ばれている箱だけ満水に見せる。
          region = (water.tanks.isEmpty && selected)
              ? (Path()..addRect(Offset.zero & box.size))
              : null;
        } else {
          region = water.waterRegion(i, box.size);
        }
        if (region != null) {
          context.canvas
            ..save()
            ..clipPath(region);
          MonochromeBoxPainter(
            vertices: vertices,
            thicknessBase: _fixedThicknessBase,
            fillColor: GekigaColors.onPanel,
            seed: _seeds[i],
            invert: true,
          ).paint(context.canvas, box.size);
          context.canvas.restore();
        }
      }
      context.canvas.restore();
    }
    for (final box in boxes) {
      final childParentData = box.parentData! as _JointedParentData;
      context.paintChild(box, offset + childParentData.offset);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    return defaultHitTestChildren(result, position: position);
  }

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;

  @override
  double computeMinIntrinsicHeight(double width) => 0;

  @override
  double computeMaxIntrinsicHeight(double width) => 0;
}
