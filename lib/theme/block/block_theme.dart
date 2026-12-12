import '../slant/slant_surface.dart' show appKinariInset;
import '../appearance_roles.dart';
import '../../widgets/kinari_surface.dart';
import '../slant/slant_theme.dart';
import '../kinari/kinari_theme.dart';
import 'package:flutter/rendering.dart';
import '../../widgets/ring_list_scope.dart';
import '../../widgets/uniform_block_column.dart';
import 'package:flutter/material.dart';

import '../chalk/chalk_paint.dart';
import '../chalk/chalk_theme.dart';
import '../../models/dark_variant.dart';
import '../../models/nav_chip_layout.dart';
import '../app_theme.dart';
import '../app_theme_extras.dart';
import 'block_tokens.dart';

/// 「ブロック」UI用のThemeDataを組み立てる（2026-11-06追加）。太い黒枠・ぼかしの無い
/// ずらした硬い影・アクセントの淡い面と濃いボタン（ネオブルータリズム風）。
/// フラットのテーマ（[AppTheme]）をベースに、色と形だけを上書きする。
///
/// - 色はアクセントカラーから導く。面は淡い色、ボタンはアクセントそのもの。文字は
///   黒（ダークは白）で、アクセントカラーにはしない。
/// - Materialの影（`elevation`）は使わず、硬い影は[BlockTheme.shadow]を`BoxShadow`で描く
///   （このスタイルだけの例外、CLAUDE.mdの「影を使わない」方針の例外）。
/// 「今のテーマがブロックか」を見分ける為の目印（[BlockTheme]だけが持つ）。
@immutable
class BlockThemeMarker extends ThemeExtension<BlockThemeMarker> {
  const BlockThemeMarker();

  @override
  BlockThemeMarker copyWith() => this;

  @override
  BlockThemeMarker lerp(ThemeExtension<BlockThemeMarker>? other, double t) =>
      this;
}

/// 現在のテーマがブロックか。
/// チョークも、版画と同じ「枠付きの箱」の部品で描く（枠はチョークの線、影は無し）ので、真を返す。
bool isBlockTheme(BuildContext context) =>
    Theme.of(context).extension<BlockThemeMarker>() != null ||
    isChalkTheme(context);

/// 枠付きのカード（画像・動画・PDF・URL・予定・投票・ノートの通知など）の装飾。
/// フラット/ガラスは今まで通りアクセント色の細い枠。ブロックは黒の太枠と硬い影
/// （このスタイルだけの例外、影の置き場所の分だけ右・下へはみ出す）。
Decoration framedCardDecoration(
  BuildContext context, {
  required BorderRadius borderRadius,
  Color? color,
}) {
  final theme = Theme.of(context);
  if (isKinariTheme(context)) {
    // 形の範囲の中では、角を落とした多角形のへこみ（2026-12-12）。
    return appKinariInset(
      context,
      color: color,
      border: Border.all(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.25),
      ),
      borderRadius: borderRadius,
    );
  }
  if (isChalkTheme(context)) {
    return ChalkBoxDecoration(
      color: color,
      borderRadius: borderRadius,
      lineColor: theme.colorScheme.onSurface,
    );
  }
  // 斜陽: 辺が斜めの平行四辺形。`Container`が、この形で子を切り抜く。
  if (isSlantTheme(context)) {
    return ShapeDecoration(color: color, shape: const SlantBorder());
  }
  if (isBlockTheme(context)) {
    return BoxDecoration(
      color: color,
      border: Border.all(
        color: BlockTheme.lineColor(theme.brightness),
        width: BlockTheme.borderWidth,
      ),
      borderRadius: borderRadius,
      boxShadow: BlockTheme.shadow(theme.colorScheme.primary, theme.brightness),
    );
  }
  return BoxDecoration(
    color: color,
    border: Border.all(color: theme.colorScheme.primary),
    borderRadius: borderRadius,
  );
}

/// 既に塗りと角丸のクリップを持つウィジェット（URLプレビューカード等）に、ブロックの
/// 黒の太枠（前面）と硬い影（背面）を後付けする。ブロック以外では[child]をそのまま返す。
Widget blockCardWrap(
  BuildContext context, {
  required BorderRadius borderRadius,
  required Widget child,
}) {
  if (isKinariTheme(context)) {
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: KinariInsetBoxDecoration(borderRadius: borderRadius),
      child: child,
    );
  }
  // 斜陽: 子を平行四辺形で切り抜き、白い縁を前面に重ねる。
  if (isSlantTheme(context)) {
    const shape = SlantBorder();
    return ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: const ShapeDecoration(shape: shape),
        child: child,
      ),
    );
  }
  if (!isBlockTheme(context)) return child;
  if (isChalkTheme(context)) {
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: ChalkBoxDecoration(
        borderRadius: borderRadius,
        lineColor: Theme.of(context).colorScheme.onSurface,
      ),
      child: child,
    );
  }
  final theme = Theme.of(context);
  return DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: borderRadius,
      boxShadow: BlockTheme.shadow(theme.colorScheme.primary, theme.brightness),
    ),
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        border: Border.all(
          color: BlockTheme.lineColor(theme.brightness),
          width: BlockTheme.borderWidth,
        ),
      ),
      child: child,
    ),
  );
}

/// 角丸の矩形に、黒の太枠と、ぼかしの無いずらした硬い影を描く形（ダイアログ・メニュー用、
/// `Material`の`shape`に渡す）。影は形の外側だけに描く（塗りの上には重ねない）。
/// ブロック以外のスタイルでは使わない（このスタイルだけの例外）。
class BlockShapeBorder extends OutlinedBorder {
  BlockShapeBorder({
    required this.borderRadius,
    required this.lineColor,
    required this.shadowColor,
    Offset? shadowOffset,
    super.side = BorderSide.none,
  }) : shadowOffset = shadowOffset ?? BlockTheme.shadowOffset;

  final BorderRadius borderRadius;
  final Color lineColor;
  final Color shadowColor;
  final Offset shadowOffset;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(BlockTheme.borderWidth);

  @override
  OutlinedBorder copyWith({BorderSide? side}) => BlockShapeBorder(
    borderRadius: borderRadius,
    lineColor: lineColor,
    shadowColor: shadowColor,
    shadowOffset: shadowOffset,
    side: side ?? this.side,
  );

  @override
  ShapeBorder scale(double t) => this;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()
        ..addRRect(borderRadius.toRRect(rect).deflate(BlockTheme.borderWidth));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(borderRadius.toRRect(rect));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final rrect = borderRadius.toRRect(rect);
    canvas.save();
    canvas.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        // 影が収まる分だけの大きさにする。巨大な矩形（20万px四方）は、描画の精度の都合で、
        // 文字の下側が薄れるなどの乱れが時々出る疑いが有った（2026-11-26、再現性が無い）。
        ..addRect(rect.expandToInclude(rect.shift(shadowOffset)).inflate(2))
        ..addRRect(rrect),
    );
    canvas.drawRRect(rrect.shift(shadowOffset), Paint()..color = shadowColor);
    canvas.restore();
    canvas.drawRRect(
      rrect.deflate(BlockTheme.borderWidth / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = BlockTheme.borderWidth
        ..color = lineColor,
    );
  }
}

class BlockTheme {
  BlockTheme._();

  /// 枠線の太さ。意匠を適用中は、意匠の値（[BlockTokens.current]）。
  static double get borderWidth => BlockTokens.current.borderWidth;

  /// 角丸。
  static double get radius => BlockTokens.current.radius;

  /// 硬い影のずらし量。
  static Offset get shadowOffset => BlockTokens.current.shadowOffset;

  /// ライトの枠・影の色（既定は黒）／ダークの枠・影の色（既定は明るい線）。
  static Color get lightLine => BlockTokens.current.lightLine;
  static Color get darkLine => BlockTokens.current.darkLine;

  /// [accent]の色相を保ち、明度だけを[lightness]にした色（面の淡い色用）。
  static Color tint(
    Color accent,
    double lightness, {
    double maxSaturation = 1,
  }) {
    final hsl = HSLColor.fromColor(accent);
    return hsl
        .withLightness(lightness)
        .withSaturation(hsl.saturation.clamp(0.0, maxSaturation))
        .toColor();
  }

  /// 枠・影の色。
  static Color lineColor(Brightness brightness) =>
      brightness == Brightness.dark ? darkLine : lightLine;

  /// ぼかしの無い硬い影（ライトは黒、ダークはアクセント）。
  static List<BoxShadow> shadow(Color accent, Brightness brightness) => [
    BoxShadow(
      color: brightness == Brightness.dark ? accent : lightLine,
      offset: shadowOffset,
      blurRadius: 0,
    ),
  ];

  static ThemeData light(
    Color accentColor, {
    Color? textColor,
    Color? onAccentColor,
    String? fontFamily,
    AppearancePalette? palette,
  }) => _build(
    AppTheme.light(
      accentColor,
      textColor: textColor,
      onAccentColor: onAccentColor,
      fontFamily: fontFamily,
      palette: palette,
    ),
    accentColor,
    Brightness.light,
    DarkVariant.standard,
    palette: palette,
  );

  static ThemeData dark(
    Color accentColor, {
    Color? textColor,
    Color? onAccentColor,
    String? fontFamily,
    DarkVariant variant = DarkVariant.standard,
    AppearancePalette? palette,
  }) => _build(
    AppTheme.dark(
      accentColor,
      textColor: textColor,
      onAccentColor: onAccentColor,
      fontFamily: fontFamily,
      variant: variant,
      palette: palette,
    ),
    accentColor,
    Brightness.dark,
    variant,
    palette: palette,
  );

  static ThemeData _build(
    ThemeData base,
    Color accent,
    Brightness brightness,
    DarkVariant variant, {
    AppearancePalette? palette,
  }) {
    final pal = palette ?? variant.palette;
    final isDark = brightness == Brightness.dark;
    // 透明度付きのアクセント（#RRGGBBAA）だと背景が透けて灰色っぽく見える為、
    // このスタイルでは常に不透明にする。
    accent = accent.withAlpha(0xFF);
    // ライト・ダークとも、設定のアクセントカラーをそのままprimary（チップ・ボタン・
    // トグルの塗り）に使う（2026-11-06、ライトだけ色を変えていたのを統一）。
    final line = lineColor(brightness);
    final side = BorderSide(color: line, width: borderWidth);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: side,
    );
    // 背景は淡い色、パネル（カード・ダイアログ・メニュー）はそれより少し濃い色。
    final background = isDark
        ? pal.background
        : (palette?.background ?? tint(accent, 0.975, maxSaturation: 0.8));
    final panel = isDark
        ? pal.surface
        : (palette?.surface ?? tint(accent, 0.945, maxSaturation: 0.8));
    final field = isDark ? pal.surface : tint(accent, 0.985);
    final scheme = base.colorScheme.copyWith(
      primary: accent,
      surface: background,
      surfaceContainerLowest: background,
      surfaceContainerLow: background,
      surfaceContainer: panel,
      surfaceContainerHigh: panel,
      surfaceContainerHighest: panel,
      outline: line,
      outlineVariant: line,
    );
    final onAccent = scheme.onPrimary;
    ButtonStyle filled({Size? minimumSize}) => ButtonStyle(
      backgroundColor: WidgetStatePropertyAll(accent),
      foregroundColor: WidgetStatePropertyAll(onAccent),
      elevation: const WidgetStatePropertyAll(0),
      minimumSize: WidgetStatePropertyAll(minimumSize ?? const Size(0, 48)),
      shape: WidgetStatePropertyAll(shape),
    );
    final extras = base.extension<AppThemeExtras>();
    return base.copyWith(
      scaffoldBackgroundColor: background,
      colorScheme: scheme,
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: background,
        shape: Border(bottom: side),
      ),
      // カード・チップ・スナックバーも、ダイアログと同じ「太枠＋硬い影」の形にする
      // （テーマで一括。形の外側にだけ影を描く、このスタイルだけの例外）。
      cardTheme: CardThemeData(
        color: panel,
        elevation: 0,
        margin: const EdgeInsets.fromLTRB(4, 4, 8, 8),
        shape: BlockShapeBorder(
          borderRadius: BorderRadius.circular(radius),
          lineColor: line,
          shadowColor: isDark ? accent : line,
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: isDark ? pal.surface : Colors.white,
        selectedColor: accent,
        disabledColor: panel,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        pressElevation: 0,
        side: BorderSide.none,
        labelStyle: TextStyle(color: scheme.onSurface),
        checkmarkColor: onAccent,
        shape: BlockShapeBorder(
          borderRadius: BorderRadius.circular(radius),
          lineColor: line,
          shadowColor: isDark ? accent : line,
          shadowOffset: const Offset(3, 3),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: filled(minimumSize: const Size.fromHeight(52)),
      ),
      filledButtonTheme: FilledButtonThemeData(style: filled()),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          side: side,
          shape: shape,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: onAccent,
        elevation: 0,
        highlightElevation: 0,
        shape: shape,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: panel,
        elevation: 0,
        constraints: const BoxConstraints(maxWidth: 400),
        // 太枠＋硬い影（ブロックだけの例外）。形の外側にだけ影を描く。
        shape: BlockShapeBorder(
          borderRadius: BorderRadius.circular(12),
          lineColor: line,
          shadowColor: isDark ? accent : line,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: panel,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          side: side,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: panel,
        elevation: 0,
        shape: BlockShapeBorder(
          borderRadius: BorderRadius.circular(radius),
          lineColor: line,
          shadowColor: isDark ? accent : line,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: field,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: side,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: side,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: side.copyWith(width: borderWidth + 1),
        ),
      ),
      extensions: [
        // 土台のテーマの色の役割を引き継ぐ。
        ?base.extension<AppearanceRoles>(),
        const BlockThemeMarker(),
        AppThemeExtras(
          floatingShadow: shadow(accent, brightness),
          textTertiary: extras?.textTertiary ?? scheme.onSurfaceVariant,
        ),
      ],
    );
  }
}

/// 版画の「枠付きの面」（チップ・ピル・ボタン状の箱）。黒の太枠と硬い影（影は右・下へ
/// [shadowOffset]だけはみ出す）。中身のタップは`InkWell`でそのまま使える（面が`Material`）。
/// 版画以外では使わない（呼び出し側で[isBlockTheme]等を見て分岐する）。
Widget blockMaterialBox(
  BuildContext context, {
  required Widget child,
  Color? color,
  double? radius,
  Offset shadowOffset = const Offset(3, 3),
}) {
  radius ??= BlockTheme.radius;
  // 揺らぎの選択中の行は、面を描かない（2026-12-12）。大きさは変えず、タップの受け皿だけ残す。
  if (FaceHidden.of(context)) {
    return Material(type: MaterialType.transparency, child: child);
  }
  final theme = Theme.of(context);
  if (isChalkTheme(context)) {
    // チョーク: 影は無く、縁をチョークの線で描く。
    final fill = color ?? theme.colorScheme.surface;
    // アクセントカラーの塗り（選択中の項目）は、チョークで塗った質感にする。
    final textured = fill == theme.colorScheme.primary;
    return Material(
      color: textured ? Colors.transparent : fill,
      shape: ChalkShapeBorder(
        borderRadius: BorderRadius.circular(radius),
        width: 1.8,
        color: theme.colorScheme.onSurface,
      ),
      clipBehavior: Clip.antiAlias,
      child: textured
          ? CustomPaint(
              painter: ChalkRRectFillPainter(fill, radius),
              child: child,
            )
          : child,
    );
  }
  final line = BlockTheme.lineColor(theme.brightness);
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radius),
    side: BorderSide(color: line, width: BlockTheme.borderWidth),
  );
  return DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: theme.brightness == Brightness.dark
              ? theme.colorScheme.primary
              : line,
          offset: shadowOffset,
          blurRadius: 0,
        ),
      ],
    ),
    child: Material(
      color: color ?? theme.colorScheme.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: child,
    ),
  );
}

/// 版画のアイコンボタン（太枠と硬い影の正方形）。[filled]ならアクセントで塗る。
/// [onPressed]がnullなら見た目だけ（親の`Listener`等がタップを受ける場合）。
Widget blockIconButton(
  BuildContext context, {
  required IconData icon,
  VoidCallback? onPressed,
  double size = 36,
  bool filled = false,
}) {
  final scheme = Theme.of(context).colorScheme;
  final light = Theme.of(context).brightness == Brightness.light;
  return Padding(
    padding: const EdgeInsets.only(right: 3, bottom: 3),
    child: blockMaterialBox(
      context,
      color: filled ? scheme.primary : (light ? Colors.white : scheme.surface),
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            size: size * 0.55,
            color: filled ? scheme.onPrimary : scheme.onSurface,
          ),
        ),
      ),
    ),
  );
}

/// ヘッダーのボタン（`IconButton`の`icon`に入れる）用の、版画のアイコンバッジ。
/// 太枠と硬い影の小さな箱にアイコンを載せる。タップは外側の`IconButton`が受ける。
class BlockIconBadge extends StatelessWidget {
  const BlockIconBadge({required this.icon, this.size = 32, super.key});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return blockMaterialBox(
      context,
      color: Theme.of(context).brightness == Brightness.light
          ? Colors.white
          : scheme.surface,
      shadowOffset: const Offset(2, 2),
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(icon, size: size * 0.6, color: scheme.onSurface),
      ),
    );
  }
}

/// 枠付きの入力欄（版画・チョーク・紙肌）の、枠と文字の間の左右の余白。
const double kBlockFieldInsetX = 14;

/// 入力欄を、版画だけ太枠と硬い影の箱で囲む（他のスタイルでは[child]をそのまま返す）。
/// 中の`TextField`は枠・塗り無し（[isBlockTheme]で`InputBorder.none`等にする）。
///
/// 枠が入力欄の外側にある為、`TextField`の浮くラベル（`labelText`）は枠線に被って
/// しまう。そこで版画では`labelText`を使わず、[label]を箱の上に別の文字として置く。
class BlockFieldFrame extends StatelessWidget {
  const BlockFieldFrame({required this.child, this.label, super.key});

  final Widget child;

  /// 箱の上に出すラベル（版画の時だけ。他のスタイルでは`TextField`側のラベルを使う）。
  final String? label;

  @override
  Widget build(BuildContext context) {
    final kinari = isKinariTheme(context);
    if (!isBlockTheme(context) && !kinari) {
      // 斜陽: 箱は入力欄自身の斜めの白い枠。浮かぶラベルは枠の上辺に食い込むので、版画・紙肌と
      // 同じく、箱の上に離して置く（2026-12-12、ユーザー指示）。
      final label = this.label;
      if (label == null || !isSlantTheme(context)) return child;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [BlockFieldLabel(label), child],
      );
    }
    final theme = Theme.of(context);
    // 紙肌: へこんだ面（影は内側）。ラベルは箱の上。
    final Widget box = kinari
        ? Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: KinariInset(
              color: theme.colorScheme.surface,
              radius: 14,
              // 枠なしの入力欄の文字は、左右の余白を持たず、枠に重なる。フラット・ガラスの入力欄と
              // 同じく、左右に余白を取る（2026-11-27）。
              padding: const EdgeInsets.symmetric(
                horizontal: kBlockFieldInsetX,
              ),
              // 箱が既にへこんでいるので、中の入力欄は枠と塗りを持たない。
              child: Theme(
                data: theme.copyWith(
                  inputDecorationTheme: theme.inputDecorationTheme.copyWith(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
                child: child,
              ),
            ),
          )
        : Padding(
            padding: const EdgeInsets.only(right: 4, bottom: 4),
            child: blockMaterialBox(
              context,
              color: theme.brightness == Brightness.light
                  ? Colors.white
                  : theme.colorScheme.surface,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: kBlockFieldInsetX,
                ),
                child: child,
              ),
            ),
          );
    final label = this.label;
    if (label == null) return box;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [BlockFieldLabel(label), box],
    );
  }
}

/// 入力欄の箱の上に、離して置くラベル（版画・紙肌・斜陽で共通）。
class BlockFieldLabel extends StatelessWidget {
  const BlockFieldLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 2, bottom: 6),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    ),
  );
}

/// 入力欄のラベルを、枠の上に浮かべず、箱の上に離して置くスタイルか。
bool labelAboveBox(BuildContext context) =>
    isBlockTheme(context) || isKinariTheme(context) || isSlantTheme(context);

/// 版画の箱を、中の文字の幅に合わせて左寄せにする（劇画の箱と同じ内容幅）。
/// 親の最大幅が上限で、長い題名はそこで折り返す。[horizontal]で左・中央・
/// 右のどこへ寄せるか指定する（2026-11-23、項目一覧の横の揃えに合わせて
/// 3状態化）。`ListTile`の固有幅は余白（文字とアイコンの間隔）を数えず
/// 短めに出る為、その分の余裕[_fitSlack]を足して、文字が不要に折り返さない
/// ようにする。
Widget blockFitWidth(
  Widget box, {
  NavChipAlignment horizontal = NavChipAlignment.start,
}) {
  return Builder(
    builder: (context) {
      // 囲みの大きなブロックの中では、項目が自前の箱を描かず、選択の枠も項目の幅いっぱいに
      // 描く。文字の幅に縮めると、文字の部分しか押せなくなるので、縮めない（2026-11-26）。
      if (RingListScope.styleOf(context) != null) return box;
      // 全ての項目を同じ大きさに揃える一覧の中でも、縮めず、一覧が決めた幅にする（2026-12-10）。
      if (UniformBlockColumn.isInside(context)) return box;
      return Align(
        alignment: switch (horizontal) {
          NavChipAlignment.start => Alignment.centerLeft,
          NavChipAlignment.center => Alignment.center,
          NavChipAlignment.end => Alignment.centerRight,
        },
        child: _BlockFitWidth(child: box),
      );
    },
  );
}

const double _fitSlack = 32;

/// [root]の下にある、文字の幅に縮めた箱（[blockFitWidth]）の中身を探す。無ければ`null`。
/// 水の動き（`LiquidSim`）が、行の幅ではなく、目に見える箱の位置から水を流す為に使う。
RenderBox? findBlockFitBox(RenderObject root) {
  RenderBox? found;
  void visit(RenderObject node) {
    if (found != null) return;
    if (node is _RenderBlockFitWidth) {
      final c = node.child;
      if (c != null && c.hasSize) found = c;
      return;
    }
    node.visitChildren(visit);
  }

  root.visitChildren(visit);
  return found;
}

class _BlockFitWidth extends SingleChildRenderObjectWidget {
  const _BlockFitWidth({super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBlockFitWidth();
}

class _RenderBlockFitWidth extends RenderShiftedBox {
  _RenderBlockFitWidth() : super(null);

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    final wanted = child.getMaxIntrinsicWidth(double.infinity) + _fitSlack;
    final width = wanted.clamp(constraints.minWidth, constraints.maxWidth);
    child.layout(
      BoxConstraints(
        minWidth: width,
        maxWidth: width,
        maxHeight: constraints.maxHeight,
      ),
      parentUsesSize: true,
    );
    size = constraints.constrain(child.size);
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      (child?.getMaxIntrinsicWidth(height) ?? 0) + _fitSlack;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      (child?.getMaxIntrinsicWidth(height) ?? 0) + _fitSlack;
}
