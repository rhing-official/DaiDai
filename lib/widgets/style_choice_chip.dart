import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_ui_style.dart';
import '../providers/app_ui_style_provider.dart';
import '../theme/block/block_theme.dart';
import '../theme/gekiga/gekiga_colors.dart';
import 'gekiga/gekiga_panel_box.dart';
import 'glass/glass_surface.dart';
import 'kinari_surface.dart';
import '../theme/slant/slant_theme.dart';
import '../theme/gekiga/gekiga_theme.dart';

/// 選択式のチップ（権限管理のロール選択、管理画面の状態絞り込み等で共通）。
/// 素の`ChoiceChip`はM3既定の青緑系の選択色が出てしまうため、UIスタイル毎に既存の選択表現へ揃える
/// （フラット=アクセントカラー塗り、ガラス=`NavChip`と同じ半透明の塗り、
/// 劇画=選択は白地黒字・未選択は黒地白字。いずれもチェックマークは出さない）。
class StyleChoiceChip extends StatelessWidget {
  const StyleChoiceChip({
    super.key,
    required this.uiStyle,
    required this.selected,
    required this.onTap,
    required this.labelBuilder,
    this.expand = false,
  });

  final AppUiStyle uiStyle;
  final bool selected;

  /// nullなら押せない（表示だけのピル）。
  final VoidCallback? onTap;

  /// 文字色（選択状態・スタイルに応じた固定のコントラスト色）を受け取って中身を作る。
  final Widget Function(Color foreground) labelBuilder;

  /// 縦に並べる一覧用に、親の横幅いっぱいに広げて中身を左寄せにする。
  final bool expand;

  static const _padding = EdgeInsets.symmetric(horizontal: 14, vertical: 8);

  Widget _content(Color fg) {
    final label = labelBuilder(fg);
    return Padding(
      padding: _padding,
      child: expand
          ? SizedBox(
              width: double.infinity,
              child: Align(alignment: Alignment.centerLeft, child: label),
            )
          : label,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    switch (uiStyle) {
      case AppUiStyle.gekiga:
        // 他の画面の劇画のチップ（[GekigaChoiceChipRow]）と同じ、手描き風のモノクロボックス。
        final fg = selected ? GekigaColors.panel : gekigaTextColor(context);
        return GekigaJointedTileList(
          axis: Axis.horizontal,
          seeds: [selected.hashCode, uiStyle.hashCode],
          selectedFlags: [selected],
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(onTap: onTap, child: _content(fg)),
            ),
          ],
        );
      case AppUiStyle.glass:
        const radius = BorderRadius.all(Radius.circular(20));
        return GlassSurface(
          borderRadius: radius,
          child: Material(
            color: selected
                ? colorScheme.primary.withValues(alpha: 0.45)
                : Colors.transparent,
            shape: appRoundShape(context, radius),
            child: InkWell(
              customBorder: appInkShape(context, radius),
              onTap: onTap,
              borderRadius: radius,
              child: _content(
                selected ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        );
      case AppUiStyle.block:
        final line = BlockTheme.lineColor(Theme.of(context).brightness);
        final shape = appShape(
          context,
          BlockTheme.radius,
          side: BorderSide(color: line, width: BlockTheme.borderWidth),
        );
        return DecoratedBox(
          decoration: appBoxDecoration(
            context,
            borderRadius: BorderRadius.circular(BlockTheme.radius),
            boxShadow: [
              BoxShadow(color: line, offset: const Offset(3, 3), blurRadius: 0),
            ],
          ),
          child: Material(
            color: selected
                ? colorScheme.primary
                : (Theme.of(context).brightness == Brightness.light
                      ? Colors.white
                      : colorScheme.surfaceContainerHighest),
            surfaceTintColor: Colors.transparent,
            shape: shape,
            child: InkWell(
              onTap: onTap,
              customBorder: shape,
              child: _content(
                selected ? colorScheme.onPrimary : colorScheme.onSurface,
              ),
            ),
          ),
        );
      case AppUiStyle.chalk:
        // 版画の箱の共通部品が、チョークでは手描きの線と、塗りの質感にする。
        return blockMaterialBox(
          context,
          radius: 20,
          color: selected ? colorScheme.primary : null,
          child: InkWell(
            onTap: onTap,
            child: _content(
              selected ? colorScheme.onPrimary : colorScheme.onSurface,
            ),
          ),
        );
      case AppUiStyle.kinari:
        return KinariInset(
          color: colorScheme.surface,
          well: selected ? colorScheme.primary : null,
          radius: 20,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              customBorder: appStadium(context),
              child: _content(
                selected ? colorScheme.onPrimary : colorScheme.onSurface,
              ),
            ),
          ),
        );
      case AppUiStyle.flat:
      case AppUiStyle.slant:
        // 検索欄と同じ、背景の色の面とアクセントカラーの線（2026-12-07）。
        // 斜陽は、線を指定せず、全ての箱と同じ白い縁（1.5px）にする（2026-12-12）。
        final fg = selected
            ? colorScheme.onPrimary
            : colorScheme.onSurfaceVariant;
        return Material(
          color: selected ? colorScheme.primary : colorScheme.surface,
          shape: appStadium(
            context,
            side: isSlantTheme(context)
                ? BorderSide.none
                : BorderSide(color: colorScheme.primary),
          ),
          child: InkWell(
            onTap: onTap,
            customBorder: appStadium(context),
            child: _content(fg),
          ),
        );
    }
  }
}

/// 今のUIスタイルのピル。アイコン・文字・消すボタンを並べる。押せる候補、入力中の札、
/// 名前の札など、画面のピル全般で使う（2026-12-07）。
class StylePill extends ConsumerWidget {
  const StylePill({
    super.key,
    required this.label,
    this.leading,
    this.onTap,
    this.selected = false,
    this.onDeleted,
  });

  final String label;

  /// 左端の絵。文字色を受け取って作る。
  final Widget Function(Color foreground)? leading;
  final VoidCallback? onTap;
  final bool selected;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return StyleChoiceChip(
      uiStyle: ref.watch(appUiStyleProvider),
      selected: selected,
      onTap: onTap,
      labelBuilder: (fg) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!(fg), const SizedBox(width: 6)],
          // 劇画の箱は中身の幅を制限しないので、長い文字はここで切る。
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.5,
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg),
            ),
          ),
          if (onDeleted != null) ...[
            const SizedBox(width: 6),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onDeleted,
              child: Icon(Icons.close, size: 18, color: fg),
            ),
          ],
        ],
      ),
    );
  }
}

/// 劇画の絞り込みチップの並び。語らいの「一対/広場」タブ（`CategoryTab`）と同じく、
/// 箱同士を接合した横並びのモノクロボックスで描く（選択=白地黒字・未選択=黒地白字）。
/// 他のスタイルは[StyleChoiceChip]を使う。
class GekigaChoiceChipRow extends StatelessWidget {
  const GekigaChoiceChipRow({
    super.key,
    required this.labels,
    required this.selected,
    required this.onTap,
  });

  final List<String> labels;
  final List<bool> selected;

  /// 押されたチップの番号。
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    // 幅に収まらなければ折り返す（他のスタイルの`Wrap`と同じ）。箱は1つずつ独立させ、
    // 間隔は接合リストと同じ[GekigaJointedTileList.gap]。
    return Wrap(
      spacing: GekigaJointedTileList.gap,
      runSpacing: GekigaJointedTileList.gap,
      children: [
        for (var i = 0; i < labels.length; i++)
          GekigaJointedTileList(
            axis: Axis.horizontal,
            seeds: [labels[i].hashCode],
            selectedFlags: [selected[i]],
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        color: selected[i]
                            ? GekigaColors.panel
                            : gekigaTextColor(context),
                        fontSize: 16,
                        fontWeight: selected[i]
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
