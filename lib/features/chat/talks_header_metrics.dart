import '../../widgets/skeleton_shape.dart';
import '../../theme/slant/slant_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_ui_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../theme/block/block_theme.dart';
import '../../theme/kinari/kinari_theme.dart';
import '../../widgets/kinari_surface.dart';
import '../../widgets/gekiga/gekiga_icon_badge.dart';
import '../../widgets/gekiga/gekiga_panel_box.dart';
import '../../widgets/glass/glass_icon_badge.dart';
import '../../widgets/glass/glass_surface.dart';
import '../../theme/gekiga/gekiga_theme.dart';

/// 語らい一覧・寄合一覧の見出し（トグル・ボタン・会話名の箱）の高さの基準
/// （2026-11-09）。「一対／広場」トグル（`CategoryTab`）の高さ＝上下の余白6＋6
/// と、1行ぶんの文字の高さ（劇画は16、他は13）に等しい。見出しの全部品はこの
/// 高さに揃える。文字の高さは実際のフォント・文字サイズから測る。
double talksControlHeight(BuildContext context, AppUiStyle style) {
  final base = Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
  final painter = TextPainter(
    text: TextSpan(
      // 日本語の文字の高さで測る（画面の文言ではない為、文字コードで書く）。
      text: String.fromCharCode(0x4E00),
      style: base.copyWith(fontSize: style == AppUiStyle.gekiga ? 16 : 13),
    ),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  return painter.height + 12;
}

/// 横画面の語らい一覧のヘッダー行（一対/広場のタブ・並べ替え・探す・＋）が収まる最小の幅
/// （2026-12-04）。一対・広場の**両方**のラベルと件数で測るので、どちらのタブを見ていても同じ値に
/// なる。劇画・フラットなど、デザインごとの
/// 文字の大きさと余白で測り、日本語・英語・フランス語の長さの違いにも追従する。
double talksListMinWidth(
  BuildContext context,
  AppUiStyle style, {
  required String dmLabel,
  required int dmCount,
  required String groupLabel,
  required int groupCount,
  int dmUnread = 0,
  int groupUnread = 0,
}) {
  final gekiga = style == AppUiStyle.gekiga;
  final base = Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
  double textWidth(String text) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: base.copyWith(fontSize: gekiga ? 16 : 13),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    return painter.width;
  }

  // 未読バッジの幅（2026-12-06）。文字の右に、余白4・バッジの横余白5ずつ・件数の文字
  // （10pxの太字、99件を超えたら「99+」）が付く。
  final badgeStyle = base.copyWith(
    fontSize: 10,
    fontWeight: FontWeight.bold,
    height: 1.2,
  );
  double badgeWidth(int unread) {
    if (unread <= 0) return 0;
    final painter = TextPainter(
      text: TextSpan(text: unread > 99 ? '99+' : '$unread', style: badgeStyle),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    return 4 + 10 + painter.width;
  }

  final pad = gekiga ? 14.0 : 8.0;
  final tabs =
      textWidth('$dmLabel $dmCount') +
      badgeWidth(dmUnread) +
      textWidth('$groupLabel $groupCount') +
      badgeWidth(groupUnread) +
      pad * 4 +
      // 2つのタブの間（劇画は枠の分、他は6）。
      (gekiga ? 8.0 : 6.0);
  final size = talksControlHeight(context, style);
  // 左右の余白16ずつ、並べ替え・（探す）・＋と、それぞれの前の余白8、枠・影の分の余裕
  // （劇画のジグザグ枠は大きく取る）。
  return 32 + tabs + (8 + size) + (8 + size) + (gekiga ? 16 : 4);
}

/// 丸いアイコンボタン（フラット）。アイコンレール・見出しの＋などで使う。
Widget flatCircleIconButton(
  BuildContext context, {
  required IconData icon,
  required double size,
  required VoidCallback onPressed,
}) {
  final scheme = Theme.of(context).colorScheme;
  // 紙肌: 浮いた丸（明かり、細い線）。
  if (isKinariTheme(context)) {
    return KinariInsetCircle(
      color: scheme.surface,
      lineColor: scheme.onSurface,
      size: size,
      onTap: onPressed,
      child: Icon(icon, size: size * 0.5, color: scheme.onSurface),
    );
  }
  return SizedBox(
    width: size,
    height: size,
    child: Material(
      // 背景と同じ色で、アクセントカラーの線で囲む（2026-11-27）。
      color: scheme.surface,
      shape: appCircle(context, side: BorderSide(color: scheme.primary)),
      clipBehavior: Clip.antiAlias,
      child: InkResponse(
        onTap: onPressed,
        child: Center(
          child: Icon(icon, size: size * 0.6, color: scheme.onSurface),
        ),
      ),
    ),
  );
}

/// 版画の見出しのアイコンボタン。`blockIconButton`は影の分の余白（右・下3）を
/// 配置に含めるが、トグル（`CategoryTab`）は含めない為、ここでは含めず、トグルと
/// 同じ高さ・位置になるようにする（影は枠の外へ描かれる）。
Widget blockHeaderButton(
  BuildContext context, {
  required IconData icon,
  required double size,
  VoidCallback? onPressed,
}) {
  final scheme = Theme.of(context).colorScheme;
  final light = Theme.of(context).brightness == Brightness.light;
  return blockMaterialBox(
    context,
    color: light ? Colors.white : scheme.surface,
    child: InkWell(
      onTap: onPressed,
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(icon, size: size * 0.55, color: scheme.onSurface),
      ),
    ),
  );
}

/// 見出しのアイコンボタン。高さはトグルと同じ[talksControlHeight]。劇画は枠の太さも
/// トグルと同じ（[kGekigaBoxThicknessBase]）。
class TalksControlButton extends ConsumerWidget {
  const TalksControlButton({
    super.key,
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = ref.watch(appUiStyleProvider);
    final size = talksControlHeight(context, style);
    final button = switch (style) {
      AppUiStyle.gekiga => GekigaIconButton(
        icon: icon,
        size: size,
        thicknessBase: kGekigaBoxThicknessBase,
        seed: gekigaToolbarIconSeed,
        onPressed: onPressed,
      ),
      AppUiStyle.glass => GlassIconButton(
        icon: icon,
        size: size,
        // アクセントを抜き、縁の光彩を中立色にする。
        accentColorOverride: Theme.of(context).colorScheme.onSurfaceVariant,
        onPressed: onPressed,
      ),
      AppUiStyle.block || AppUiStyle.chalk => blockHeaderButton(
        context,
        icon: icon,
        size: size,
        onPressed: onPressed,
      ),
      AppUiStyle.flat ||
      AppUiStyle.slant ||
      AppUiStyle.kinari => flatCircleIconButton(
        context,
        icon: icon,
        size: size,
        onPressed: onPressed,
      ),
    };
    return SkeletonShape(child: button);
  }
}

/// 寄合一覧の見出しの会話名の箱。トグル（`CategoryTab`）と同じ余白・文字の大きさ・
/// 角の丸み・高さ。トグルの非選択の見た目で、文字だけ太字にする。
class TalksNameChip extends ConsumerWidget {
  const TalksNameChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = ref.watch(appUiStyleProvider);
    final scheme = Theme.of(context).colorScheme;
    Text text(double fontSize, Color? color) => Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: fontSize,
        color: color,
      ),
    );
    const padding = EdgeInsets.symmetric(horizontal: 8, vertical: 6);
    switch (style) {
      case AppUiStyle.gekiga:
        // トグル（`CategoryTab`の劇画）と同じ構成（横14・縦6・文字16）。
        return GekigaJointedTileList(
          seeds: [label.hashCode],
          selectedFlags: const [false],
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: text(16, gekigaTextColor(context)),
            ),
          ],
        );
      case AppUiStyle.chalk:
      case AppUiStyle.block:
        return blockMaterialBox(
          context,
          color: Theme.of(context).brightness == Brightness.light
              ? Colors.white
              : scheme.surface,
          child: Padding(padding: padding, child: text(13, scheme.onSurface)),
        );
      case AppUiStyle.glass:
        return GlassSurface(
          variant: GlassVariant.card,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: padding,
            child: text(13, scheme.onSurfaceVariant),
          ),
        );
      case AppUiStyle.kinari:
        // 紙肌: トグル（`CategoryTab`）の非選択と同じ、紙のへこんだ面（2026-11-27）。
        // 他のデザインは、トグルと同じ箱で描いているが、ここだけ単なる面だった。
        return KinariInset(
          color: scheme.surface,
          radius: 20,
          child: Padding(padding: padding, child: text(13, scheme.onSurface)),
        );
      case AppUiStyle.slant:
        // 斜陽: アクセントカラーで塗った平行四辺形。
        return DecoratedBox(
          decoration: slantDecoration(color: scheme.primary),
          child: Padding(padding: padding, child: text(13, scheme.onPrimary)),
        );
      case AppUiStyle.flat:
        // フラット: アクセントカラーで塗り潰す（2026-11-27、ユーザー指示。影は使わない）。
        // 文字は、塗りの反対色（`onPrimary`、CLAUDE.mdの方針）。
        return Material(
          color: scheme.primary,
          shape: appRoundShape(context, BorderRadius.circular(20)),
          child: Padding(padding: padding, child: text(13, scheme.onPrimary)),
        );
    }
  }
}
