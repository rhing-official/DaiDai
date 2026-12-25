import 'package:flutter/foundation.dart';
import 'skeleton_shape.dart';
import 'package:flutter/material.dart';

import '../theme/style_shapes.dart';

import 'pressable_scale.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_ui_style.dart';
import '../providers/app_ui_style_provider.dart';
import '../theme/block/block_theme.dart';
import '../theme/gekiga/gekiga_colors.dart';
import '../theme/slant/slant_theme.dart';
import 'gekiga/gekiga_badge.dart';
import 'glass/glass_surface.dart';
import '../providers/selection_motion_provider.dart';
import '../providers/theme_pack_provider.dart';
import '../theme/chalk/chalk_paint.dart';
import 'chalk_nav_bar.dart';
import 'kinari_nav_bar.dart';
import 'flicker_motion.dart';
import 'impact_motion.dart';
import 'liquid_chip_highlight.dart';
import 'screen_edge_inset.dart';
import '../theme/gekiga/gekiga_theme.dart';

/// ナビチップの直径と、チップ同士・画面端との間隔（ホーム画面
/// `lib/features/home/home_screen.dart`と管理画面で共通）。
const kNavChipSize = 56.0;
const kNavChipGap = 16.0;
const kNavChipMargin = 16.0;

/// 広い画面で、縦のチップ列の幅（左の余白・チップ・内容との間の余白）。画面の左端からの距離で、
/// アプリ共通の外周の余白（[kScreenEdgeInset]）は、この左の余白に統合する（2026-12-13、
/// ユーザー指示）。チップ列は、外周の余白の外へ出し、画面の左端から[kNavChipMargin]に置く。
const kNavChipRailInset = kNavChipSize + kNavChipMargin * 2;

/// サイドバー（縦並び）と下部（横並び）を切り替える画面幅のしきい値。
/// Material Design 3のmedium windowサイズクラス（600dp）を採用する。
const kNavChipWideBreakpoint = 600.0;

/// 「丸で囲む」時の、囲みの丸の位置（チップの並びの中の小数の番号。滑っている途中は小数）。帯が、
/// チップを包んで流す。チップは、これと自分の番号から、丸がどれだけ重なっているかを知り、アイコンの
/// 色を、塗りの反対色へ少しずつ変える（2026-11-27。選択が変わった瞬間に切り替えると、塗りがまだ
/// 着いていない間、白いアイコンが背景に溶けて、一瞬消えて見えた）。
class RingBarPosition extends InheritedWidget {
  const RingBarPosition({
    required this.position,
    required super.child,
    super.key,
  });

  final double position;

  static RingBarPosition? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RingBarPosition>();

  /// 番号[index]のチップに、丸が重なっている割合（0〜1）。
  double coverageOf(int index) =>
      (1 - (position - index).abs()).clamp(0.0, 1.0);

  @override
  bool updateShouldNotify(RingBarPosition old) => old.position != position;
}

/// メニューバーを使わず、タブ切り替えを1つずつ独立した丸いチップで表す。
/// 選択中はアクセントカラーで塗り、常に浮いて見えるよう影を付ける。
/// 劇画スタイル時は丸いチップの代わりにジグザグのバッジ意匠を使う
/// （2026-07-30、appUiStyleProviderを見るためConsumerWidget化）。
/// ホーム画面の`_NavChip`を、管理画面でも同じ見た目にするため公開した
/// （2026-10-10、見た目・挙動は変えていない）。
class NavChip extends ConsumerWidget {
  const NavChip({
    required this.icon,
    required this.iconSize,
    required this.label,
    required this.selected,
    required this.popped,
    this.slideActive = false,
    required this.vertical,
    required this.onTap,
    this.liquid = false,
    this.ringIndex,
    this.impactLayer = false,
    super.key,
  });

  /// 衝撃の層の中の、1枚の描き（2026-12-12）。衝撃では、チップを、選ばれていない見た目と選ばれた
  /// 見た目の2枚で描き、選ばれた方を縁が走って満ちる範囲だけに重ねる（ブロックの[ImpactTile]と同じ）。
  /// この印が付いた描きは、層を重ねて包まず、そのまま描く。
  final bool impactLayer;

  /// 並びの中の番号。囲みの時に、囲みの丸が重なる割合から、アイコンの色を決める。
  final int? ringIndex;

  final IconData icon;
  final double iconSize;
  final String label;
  final bool selected;

  /// なぞっている間、選択中のこのチップを帯からはみ出させて強調するか。
  final bool popped;

  /// 帯を押したまま滑らせている間はtrue（2026-12-03）。縮むエフェクトを、押したチップではなく、
  /// 指が乗っているチップ（[popped]）へ移す。
  final bool slideActive;

  /// チップが縦並び（広い画面のサイドバー）か。飛び出す方向の判定に使う
  /// （横並びなら上、縦並びなら右に飛び出す）。
  final bool vertical;

  final VoidCallback onTap;

  /// 選択色を、このチップでは塗らない（2026-11-26）。帯の上に重ねた`LiquidChipHighlight`が、
  /// 水が流れ込むように、選択中のチップへ塗りを移す。
  final bool liquid;

  // メニューチップは、スタイルごとに形を変えない（2026-12-12、ユーザー指示）。劇画・版画・
  // チョーク・紙肌の多角形の範囲を、ここで止める。斜陽の形は、斜陽自身の判定で描く。
  @override
  Widget build(BuildContext context, WidgetRef ref) => StyleShapeScope(
    kind: null,
    child: Builder(builder: (context) => _buildInner(context, ref)),
  );

  Widget _buildInner(BuildContext context, WidgetRef ref) {
    // 衝撃: チップ全体（塗り・枠・記号）を、ブロックと同じ減衰する往復で揺らし、選択色を、縁が
    // 走って満ちる形で出す（2026-12-12、ユーザー指示。記号だけを揺らすのではない）。
    if (!impactLayer && ref.watch(selectionImpactMotionProvider)) {
      // チップが箱の中に有っても（設定の実演）、外側の箱は揺らさず、塗らない（2026-12-25）。
      return ImpactReportScope.none(
        child: ImpactTile(
          index: 0,
          selected: selected,
          kickScale: kChipImpactKickScale,
          restShift: 0,
          builder: (context, sel) => NavChip(
            icon: icon,
            iconSize: iconSize,
            label: label,
            selected: sel,
            popped: popped,
            slideActive: slideActive,
            vertical: vertical,
            onTap: onTap,
            liquid: liquid,
            ringIndex: ringIndex,
            impactLayer: true,
          ),
        ),
      );
    }
    // 塗りを層に任せる時（`liquid`）は、選択の見た目（色・文字色）をここでは出さない。
    // 揺らぎ: 選択中は、塗りも枠も持たない選択前の見た目で描き、後ろに敷く2色のラベルの重なりを、
    // 面の代わりにする（2026-12-12、ユーザー指示）。
    // 選択中でないチップも、面（塗り・枠）を持たない。ラベルが、隣のチップの面の背面に隠れる為
    // （2026-12-13、ユーザー指示）。劇画も同じ（同日、ユーザー指示「他のスタイルと同様に部品を削除して」。
    // 以前は、劇画だけ、選択中でないチップの黒い面を残していた）。
    final uiStyle = ref.watch(appUiStyleProvider);
    final flickerOn = ref.watch(selectionFlickerProvider);
    final sel =
        selected &&
        !flickerOn &&
        !(liquid && ref.watch(navFillOverlayProvider));
    final colorScheme = Theme.of(context).colorScheme;
    final isGekiga = uiStyle == AppUiStyle.gekiga;
    final isGlass = uiStyle == AppUiStyle.glass;
    final isBlock = uiStyle == AppUiStyle.block;
    // チョーク・紙肌: チップ自体は塗らない。印・枠は、帯（[ChalkNavBar]・[KinariNavBar]）が描く。
    final isChalk = uiStyle == AppUiStyle.chalk;
    final isKinari = uiStyle == AppUiStyle.kinari;
    // 「丸で囲む」の時は、帯が1本になり、チップは塗らない（印・輪は帯が描く）。
    final merged = ref.watch(navBandMergedProvider);
    // 意匠のメニューチップ画像。版画の時だけ、丸い面の下に敷く（2026-11-27）。
    final chipImage = isBlock ? ref.watch(menuChipImageProvider) : null;
    final chipFace = chipImage == null
        ? null
        : Positioned.fill(
            child: IgnorePointer(
              child: appClipOval(
                context,
                child: Image(
                  image: chipImage,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          );
    final brightness = Theme.of(context).brightness;
    final glassWater = liquid && isGlass && ref.watch(navWaterMotionProvider)
        ? LiquidChipScope.of(context, key)
        : null;
    // ガラスの選択色は、背景にアクセント色を45%で重ねた、不透明な色にする。半透明のままだと、
    // 下のぼかしや重ね方で色が変わり、水で塗った時と「なし」の時で、色が違って見えた。
    final glassSelectedFill = glassSelectedChipFill(context);
    final background = sel ? colorScheme.primary : colorScheme.surface;
    // 塗りを層に任せる時（`liquid`）、アイコンの選ばれた色（`onPrimary`）は、層が塗りの範囲だけに
    // 描く。ここで選んだ瞬間に変えると、塗りが届く前に、背景の上へ白などが出る（2026-11-27）。
    final foreground = sel
        ? colorScheme.onPrimary
        : colorScheme.onSurfaceVariant;
    // チョークは、塗りがチップの下の層にあり、アイコンはチップ自身が描く。塗りの範囲だけを
    // 選ばれた色にする（設定の項目と同じ、2つの色の重ね）。
    final chalkReveal = isChalk && liquid && ref.watch(navFillOverlayProvider)
        ? LiquidChipScope.revealOf(context, ref.watch(selectionMotionProvider))
        : null;
    final chalkIndex = LiquidChipScope.of(context, key)?.$2;

    // popped中は帯から浮き出させ、指を離す（popped=falseに戻る）と
    // AnimatedSlideが規定位置までスライドして戻す。
    // 選択の動きが「無し」の時は、飛び出させない（2026-12-05、ユーザー指示）。
    // 衝撃・揺らぎも浮かせない（2026-12-12、ユーザー報告。この2つだけ、どの条件にも当たらず
    // 浮いていた。衝撃は選んだ瞬間の揺れ、揺らぎは縁の明滅だけで見せる）。
    final motion = ref.watch(selectionMotionProvider);
    final noMotion =
        motion == SelectionMotion.none ||
        motion == SelectionMotion.impact ||
        motion == SelectionMotion.flicker;
    final offset = merged || noMotion
        ? Offset.zero
        : popped && !(liquid && ref.watch(navFillOverlayProvider))
        ? (vertical ? const Offset(0.35, 0) : const Offset(0, -0.35))
        : Offset.zero;

    // 劇画スタイルは他のメニューチップ（GekigaMenuTile/GekigaPanelBox）と
    // 同じ「選択中=白地黒字、非選択中=黒地白字」の規則に統一する
    // （2026-08-04変更。以前は選択中のみアクセントカラー塗りのバッジだったが、
    // アクセントカラーは劇画UI選択中は変更不可にした為、この画面だけ
    // 固定色になったアクセントカラーが残るのは一貫しない）。
    // 丸で囲む時の丸は、アクセントカラーの線で囲み、同じ色で塗り潰す（2026-11-27）。塗りの上の
    // 選択中のアイコンは、塗りの反対色にする（劇画は白い塗りに黒、ガラスは選択色の上の中立色）。
    // 色は、囲みの丸が重なる割合で、少しずつ変える（丸が滑る間、丸の無いチップの白いアイコンが
    // 背景に溶けないように）。割合が分からない時（番号・帯が無い時）は、選択中かどうかで決める。
    final ringPosition = RingBarPosition.maybeOf(context);
    final index = ringIndex;
    final coverage = ringPosition != null && index != null
        ? ringPosition.coverageOf(index)
        : (selected ? 1.0 : 0.0);
    final (Color plainIconColor, Color coveredIconColor) = switch (uiStyle) {
      AppUiStyle.flat => (colorScheme.onSurfaceVariant, colorScheme.onPrimary),
      AppUiStyle.glass => (colorScheme.onSurfaceVariant, colorScheme.onPrimary),
      AppUiStyle.block => (colorScheme.onSurfaceVariant, colorScheme.onPrimary),
      AppUiStyle.gekiga => (gekigaTextColor(context), GekigaColors.panel),
      AppUiStyle.chalk => (colorScheme.onSurface, colorScheme.onPrimary),
      AppUiStyle.kinari => (colorScheme.onSurface, colorScheme.onPrimary),
      AppUiStyle.slant => (colorScheme.onSurfaceVariant, colorScheme.onPrimary),
    };
    final mergedIconColor = Color.lerp(
      plainIconColor,
      coveredIconColor,
      coverage,
    )!;
    // 囲み（merged）の時のチップの形。斜陽は平行四辺形、他は丸。
    final ShapeBorder mergedShape = uiStyle == AppUiStyle.slant
        ? const SlantBorder(side: BorderSide.none)
        : appCircle(context);
    final chip = flickerOn
        ? Material(
            // 縁は描かない（斜陽の`appCircle`は、`Material`が描くと白い縁になる）。波紋の形だけに使う。
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              customBorder: appCircle(context),
              // 揺らぎのチップは面を持たず、ラベルは平行四辺形に近い欠片。丸い波紋・ホバー・
              // フォーカスの薄い色は、面の無い所に半透明の丸として残り、ラベルと合わない
              // （2026-12-14、ユーザー報告）。全て出さない。
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
              splashFactory: NoSplash.splashFactory,
              child: SizedBox(
                width: kNavChipSize,
                height: kNavChipSize,
                child: Icon(icon, size: iconSize, color: foreground),
              ),
            ),
          )
        : merged
        ? Material(
            color: Colors.transparent,
            shape: mergedShape,
            child: Stack(
              children: [
                // ガラスは、水を、チップの中で描く。
                if (glassWater != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: LiquidGlassFillPainter(
                          glassWater.$1,
                          glassWater.$2,
                          glassSelectedFill,
                        ),
                      ),
                    ),
                  ),
                ?chipFace,
                InkWell(
                  onTap: onTap,
                  customBorder: mergedShape,
                  child: SizedBox(
                    width: kNavChipSize,
                    height: kNavChipSize,
                    child: Icon(icon, size: iconSize, color: mergedIconColor),
                  ),
                ),
              ],
            ),
          )
        : isChalk
        // チョーク（分ける時）: チョークで引いた丸の縁。選択中の塗りはアクセントカラー。
        ? CustomPaint(
            // 選択中（なし）の塗りは、チョークで塗った質感にする。
            painter: sel ? _ChalkFillPainter(colorScheme.primary) : null,
            child: Material(
              color: Colors.transparent,
              shape: ChalkShapeBorder(
                borderRadius: BorderRadius.circular(kNavChipSize / 2),
                color: colorScheme.onSurface,
                width: 2,
              ),
              child: InkWell(
                onTap: onTap,
                customBorder: appCircle(context),
                child: SizedBox(
                  width: kNavChipSize,
                  height: kNavChipSize,
                  child: chalkReveal != null && chalkIndex != null
                      ? ChipIconReveal(
                          icon: icon,
                          size: iconSize,
                          plain: colorScheme.onSurface,
                          revealed: colorScheme.onPrimary,
                          index: chalkIndex,
                          reveal: chalkReveal,
                          selected: selected,
                        )
                      : Icon(
                          icon,
                          size: iconSize,
                          color: sel
                              ? colorScheme.onPrimary
                              : colorScheme.onSurface,
                        ),
                ),
              ),
            ),
          )
        : isKinari
        // 紙肌（分ける時）: へこんだ丸。選択中（なし）は、アクセントの印を重ねる。
        ? CustomPaint(
            painter: KinariInsetChipPainter(
              base: colorScheme.surface,
              fill: sel ? colorScheme.primary : null,
            ),
            child: Material(
              color: Colors.transparent,
              shape: appCircle(context),
              child: InkWell(
                onTap: onTap,
                customBorder: appCircle(context),
                child: SizedBox(
                  width: kNavChipSize,
                  height: kNavChipSize,
                  child: Icon(
                    icon,
                    size: iconSize,
                    color: sel ? colorScheme.onPrimary : colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          )
        : isGekiga
        ? Material(
            color: Colors.transparent,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
            ),
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                width: kNavChipSize,
                height: kNavChipSize,
                child: GekigaBadgeShape(
                  color: sel ? GekigaColors.onPanel : GekigaColors.panel,
                  seed: icon.hashCode,
                  invert: sel,
                  child: Icon(
                    icon,
                    size: iconSize,
                    color: sel ? GekigaColors.panel : gekigaTextColor(context),
                  ),
                ),
              ),
            ),
          )
        : isGlass
        ? GlassSurface(
            // 選択中は、ぼかさない面にする。ぼかすと、隣の選択色の項目の色が回り込み、塗りの
            // 色が場所で変わって、一覧の選択色と違って見える（2026-11-26）。
            variant: selected ? GlassVariant.card : GlassVariant.chrome,
            borderRadius: BorderRadius.circular(kNavChipSize / 2),
            child: Material(
              color: sel ? glassSelectedFill : Colors.transparent,
              shape: appCircle(context),
              child: Stack(
                children: [
                  // 水で移す時は、塗りをここで描く（選択色の塗りと同じ重ね方になる）。
                  if (glassWater != null)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: LiquidGlassFillPainter(
                            glassWater.$1,
                            glassWater.$2,
                            glassSelectedFill,
                          ),
                        ),
                      ),
                    ),
                  InkWell(
                    onTap: onTap,
                    customBorder: appCircle(context),
                    child: SizedBox(
                      width: kNavChipSize,
                      height: kNavChipSize,
                      // 選択中は、「アクセント上の文字色」（`onPrimary`）にする
                      // （2026-12-12、ユーザー指示）。水で塗る時は`sel`が偽になるので、
                      // `selected`で決める。
                      child: Icon(
                        icon,
                        size: iconSize,
                        color: selected
                            ? colorScheme.onPrimary
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        : uiStyle == AppUiStyle.slant
        // 斜陽: 辺が斜めの平行四辺形。選択中はアクセントで塗り、白い縁で囲む。
        ? Material(
            color: sel ? colorScheme.primary : colorScheme.surface,
            elevation: 0,
            shape: const SlantBorder(),
            child: InkWell(
              onTap: onTap,
              customBorder: const SlantBorder(),
              child: SizedBox(
                width: kNavChipSize,
                height: kNavChipSize,
                child: Icon(icon, size: iconSize, color: foreground),
              ),
            ),
          )
        : isBlock
        // ブロック: 太い枠線とぼかしの無い硬い影（このスタイルだけの例外）。
        ? DecoratedBox(
            decoration: appBoxDecoration(
              context,
              shape: BoxShape.circle,
              boxShadow: BlockTheme.shadow(colorScheme.primary, brightness),
            ),
            child: Material(
              // ライトは灰色を重ねず、選択中=アクセント・非選択=白にする。
              color: sel
                  ? colorScheme.primary
                  : (brightness == Brightness.light
                        ? Colors.white
                        : colorScheme.surface),
              surfaceTintColor: Colors.transparent,
              shape: appCircle(
                context,
                side: BorderSide(
                  color: BlockTheme.lineColor(brightness),
                  width: BlockTheme.borderWidth,
                ),
              ),
              child: Stack(
                children: [
                  ?chipFace,
                  InkWell(
                    onTap: onTap,
                    customBorder: appCircle(context),
                    child: SizedBox(
                      width: kNavChipSize,
                      height: kNavChipSize,
                      child: Icon(icon, size: iconSize, color: foreground),
                    ),
                  ),
                ],
              ),
            ),
          )
        : Material(
            color: background,
            // フラット: 浮かせず、アクセントカラーの線で囲む。
            shape: appCircle(
              context,
              side: BorderSide(color: colorScheme.primary),
            ),
            elevation: 0,
            child: InkWell(
              onTap: onTap,
              customBorder: appCircle(context),
              child: SizedBox(
                width: kNavChipSize,
                height: kNavChipSize,
                child: Icon(icon, size: iconSize, color: foreground),
              ),
            ),
          );

    // RepaintBoundaryで囲み、なぞっている間の飛び出しアニメーションが
    // 選択中タブの中身（語らい一覧など）まで巻き込んで再描画させないように
    // する（2026-07-29追加。囲む前はチップの帯全体・場合によっては背後の
    // コンテンツまで毎フレーム再描画され、実機でカクついて見えていた）。
    return RepaintBoundary(
      child: AnimatedSlide(
        offset: offset,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        // 押した時に少し沈み、離すと弾んで戻る（2026-11-05）。
        child: PressableScale(
          pressedOverride: slideActive ? popped : null,
          // 揺らぎ: 選択中のチップの後ろに、ピンクと水色のラベルを敷く。
          child: FlickerOverlay(
            selected: selected,
            groupAware: true,
            child: SkeletonShape(child: chip),
          ),
        ),
      ),
    );
  }
}

/// 衝撃で、メニューチップ全体が蹴られる大きさの倍率（[ImpactTile.kickScale]）。ブロックの蹴り
/// （右18px・上5px）のままでは、チップの間隔（16px）を越えて、隣のチップに重なる。
const double kChipImpactKickScale = 0.5;

/// [NavChip]を並べたナビ（広い画面は左端に縦並び、狭い画面は下端に横並び）と
/// 内容領域を重ねる共通シェル。チップの帯の上でのなぞり操作で、指が乗った
/// チップへ連続的にタブを切り替える（ホーム画面と同じ操作感）。
///
/// ホーム画面（`HomeScreen`）は戻る・進む履歴のスコープ同期と密結合のため
/// 独自の実装のまま残しており、この部品は管理画面用（2026-10-10追加）。
class ChipNavShell extends StatefulWidget {
  const ChipNavShell({
    required this.icons,
    required this.iconSizes,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    required this.child,
    this.isSwipeBlocked,
    this.chipWrapper,
    super.key,
  });

  final List<IconData> icons;
  final List<double> iconSizes;
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// 内容領域（`IndexedStack`等）。チップに隠れないよう余白は本部品が付ける。
  final Widget child;

  /// trueを返す間はなぞりによるタブ切り替えを無効にする（ポップアップが
  /// 開いている間に背後でタブが切り替わらないようにする為）。
  final bool Function()? isSwipeBlocked;

  /// 各チップを包む（ガイドの目印を巻く等、2026-10-17追加）。`null`なら包まない。
  final Widget Function(int index, Widget chip)? chipWrapper;

  @override
  State<ChipNavShell> createState() => _ChipNavShellState();
}

class _ChipNavShellState extends State<ChipNavShell> {
  bool _isDragging = false;
  Set<int> _poppedIndexes = {};
  late final List<GlobalKey> _chipKeys = List.generate(
    widget.icons.length,
    (_) => GlobalKey(),
  );

  List<Rect?> _chipGlobalRects() => [
    for (final key in _chipKeys)
      switch (key.currentContext?.findRenderObject()) {
        final RenderBox box => box.localToGlobal(Offset.zero) & box.size,
        _ => null,
      },
  ];

  /// [globalPosition]の下にあるチップ（`hovered`。隙間の上ならnull）と、
  /// 飛び出させるチップのindex集合（チップ真上なら1件、隙間の上なら前後2件）。
  ({int? hovered, Set<int> popped}) _hitTestChips(
    Offset globalPosition,
    bool vertical,
  ) {
    final rects = _chipGlobalRects();
    for (var i = 0; i < rects.length; i++) {
      final rect = rects[i];
      if (rect != null && rect.contains(globalPosition)) {
        return (hovered: i, popped: {i});
      }
    }
    for (var i = 0; i < rects.length - 1; i++) {
      final a = rects[i];
      final b = rects[i + 1];
      if (a == null || b == null) continue;
      final pastA = vertical
          ? globalPosition.dy >= a.bottom
          : globalPosition.dx >= a.right;
      final beforeB = vertical
          ? globalPosition.dy <= b.top
          : globalPosition.dx <= b.left;
      if (pastA && beforeB) {
        return (hovered: null, popped: {i, i + 1});
      }
    }
    return (hovered: null, popped: const {});
  }

  void _handleSwipeUpdate(Offset globalPosition, bool vertical) {
    if (widget.isSwipeBlocked?.call() ?? false) return;
    final hit = _hitTestChips(globalPosition, vertical);
    final selectionChanged =
        hit.hovered != null && hit.hovered != widget.selectedIndex;
    final poppedChanged = !setEquals(hit.popped, _poppedIndexes);
    if (!selectionChanged && !poppedChanged) return;
    setState(() => _poppedIndexes = hit.popped);
    if (selectionChanged) {
      widget.onSelected(hit.hovered!.clamp(0, widget.icons.length - 1));
    }
  }

  void _endDrag() {
    if (_isDragging || _poppedIndexes.isNotEmpty) {
      setState(() {
        _isDragging = false;
        _poppedIndexes = {};
      });
    }
  }

  Widget _wrapWithSwipe(Widget child, {required bool vertical}) {
    void onStart(Offset p) {
      setState(() => _isDragging = true);
      _handleSwipeUpdate(p, vertical);
    }

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: vertical ? null : (d) => onStart(d.globalPosition),
      onHorizontalDragUpdate: vertical
          ? null
          : (d) => _handleSwipeUpdate(d.globalPosition, vertical),
      onHorizontalDragEnd: vertical ? null : (_) => _endDrag(),
      onHorizontalDragCancel: vertical ? null : _endDrag,
      onVerticalDragStart: !vertical ? null : (d) => onStart(d.globalPosition),
      onVerticalDragUpdate: !vertical
          ? null
          : (d) => _handleSwipeUpdate(d.globalPosition, vertical),
      onVerticalDragEnd: !vertical ? null : (_) => _endDrag(),
      onVerticalDragCancel: !vertical ? null : _endDrag,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= kNavChipWideBreakpoint;
    final wrap = widget.chipWrapper;
    final chips = [
      for (var i = 0; i < widget.icons.length; i++)
        () {
          final chip = NavChip(
            key: _chipKeys[i],
            icon: widget.icons[i],
            iconSize: widget.iconSizes[i],
            label: widget.labels[i],
            selected: widget.selectedIndex == i,
            popped: _isDragging && _poppedIndexes.contains(i),
            slideActive: _isDragging,
            vertical: isWide,
            onTap: () => widget.onSelected(i),
            liquid: true,
            ringIndex: i,
          );
          return wrap == null ? chip : wrap(i, chip);
        }(),
    ];
    // 選択色は、水が流れ込むように移す（ホームと同じ、2026-11-26）。
    final liquidEntries = [
      for (var i = 0; i < widget.icons.length; i++)
        LiquidChipEntry(
          chipKey: _chipKeys[i],
          icon: widget.icons[i],
          iconSize: widget.iconSizes[i],
        ),
    ];

    // 外周の余白（[ScreenEdgeInset]）をチップ列に統合する（ホームと同じ、2026-12-13）。
    final content = Padding(
      padding: isWide
          ? const EdgeInsets.only(
              left: kNavChipRailInset,
              right: kScreenEdgeInset,
            )
          : const EdgeInsets.only(
              bottom: kNavChipSize + kNavChipMargin * 2,
              left: kScreenEdgeInset,
              right: kScreenEdgeInset,
            ),
      child: widget.child,
    );

    return EdgeToEdge(
      child: Stack(
        children: [
          content,
          if (isWide)
            Positioned(
              // 外周の余白を左の余白に統合し、画面の左端から[kNavChipMargin]に置く
              // （ホームと同じ、2026-12-13、ユーザー指示）。チップは欠けさせない。
              left: kNavChipMargin,
              top: 0,
              bottom: 0,
              // 当たり判定をチップ自体でなく帯全体に広げる為、
              // GestureDetectorをCenterの外側に置く（ホーム画面と同じ）。
              child: _wrapWithSwipe(
                vertical: true,
                Center(
                  child: NavChipBand(
                    entries: liquidEntries,
                    selectedIndex: widget.selectedIndex,
                    vertical: true,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < chips.length; i++) ...[
                          if (i > 0) const SizedBox(height: kNavChipGap),
                          chips[i],
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            )
          else
            Positioned(
              left: 0,
              right: 0,
              bottom: kNavChipMargin,
              child: _wrapWithSwipe(
                vertical: false,
                Center(
                  child: NavChipBand(
                    entries: liquidEntries,
                    selectedIndex: widget.selectedIndex,
                    vertical: false,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < chips.length; i++) ...[
                          if (i > 0) const SizedBox(width: kNavChipGap),
                          chips[i],
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// チョークの丸いチップの塗り（チョークで塗った質感）。
class _ChalkFillPainter extends CustomPainter {
  _ChalkFillPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    ChalkPaint.fillPath(
      canvas,
      Path()..addOval((Offset.zero & size).deflate(1)),
      color,
    );
  }

  @override
  bool shouldRepaint(covariant _ChalkFillPainter old) => old.color != color;
}
