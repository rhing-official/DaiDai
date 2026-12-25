import '../utils/media_cache.dart';
import 'package:flutter/material.dart';

import '../models/profile_card.dart';
import '../theme/block/block_theme.dart';
import '../theme/chalk/chalk_theme.dart';
import '../theme/gekiga/gekiga_colors.dart';
import '../theme/kinari/kinari_theme.dart';
import '../theme/style_shapes.dart';
import '../utils/avatar_backdrop.dart';
import 'focal_image.dart';
import 'kinari_surface.dart';
import '../theme/slant/slant_theme.dart';
import '../theme/gekiga/gekiga_theme.dart';

/// 一覧・メッセージ画面等の円形アイコン（`CircleAvatar`相当）。工房で編集した
/// アイコンの表示領域（[focal]）を反映する（2026-10-11追加）。焦点が未設定・
/// 既定（中央・等倍）の場合は従来の`appCircleAvatar(context, backgroundImage:)`と同じ
/// 見た目。画像が無い場合は[fallback]を表示する。
class FocalCircleAvatar extends StatelessWidget {
  const FocalCircleAvatar({
    required this.url,
    required this.fallback,
    required this.foregroundColor,
    this.focal,
    this.radius = 20,
    this.blockFrame = false,
    this.gekigaFrameColor,
    this.gekigaInverted = false,
    super.key,
  });

  final String? url;
  final ImageFocal? focal;
  final Widget fallback;
  final Color foregroundColor;
  final double radius;

  /// trueで、版画のテーマの時だけ丸ではなく角丸の四角に黒の太枠と硬い影で描く
  /// （語らい一覧など、呼び出し側が版画に揃えたい所だけ指定する）。
  final bool blockFrame;

  /// 非nullなら、劇画の時の枠の色。版画と同じ太さの四角の枠で描く。違いは、角を尖らせる事、枠の色を
  /// この色にする事と、硬い影を付けない事（影は版画だけの例外）。下地は劇画の黒（呼び出し側は、
  /// 劇画の時だけ渡す）。
  final Color? gekigaFrameColor;

  /// 劇画で、選択中（白地）の時にtrue。画像が未設定のアイコンは、下地と人型の色を反転する
  /// （黒地に白い人型から、白地に黒い人型へ、2026-12-03、ユーザー指示）。画像が有る時は変えない。
  final bool gekigaInverted;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    final focal = this.focal;
    final backdrop = url != null
        ? avatarBackdropColor(context, focal)
        : Colors.transparent;
    final gekigaFrame = gekigaFrameColor;
    if (gekigaFrame != null ||
        (blockFrame && isBlockTheme(context) && !isChalkTheme(context))) {
      final theme = Theme.of(context);
      final size = radius * 2;
      // 劇画は、角を尖らせる（2026-12-03、ユーザー指示）。
      final inner = gekigaFrame != null
          ? BorderRadius.zero
          : BorderRadius.circular(BlockTheme.radius - BlockTheme.borderWidth);
      if (gekigaFrame != null &&
          StyleShapeScope.of(context) == StyleShapeKind.jagged) {
        return _jaggedFrame(context, url, focal, backdrop, gekigaFrame);
      }
      return Container(
        width: size,
        height: size,
        decoration: appBoxDecoration(
          context,
          // 透過部分に影（アクセントカラー）が透けないよう外観の面色を敷く。
          color: gekigaFrame != null
              ? (url == null && gekigaInverted
                    ? GekigaColors.onPanel
                    : GekigaColors.panel)
              : theme.colorScheme.surface,
          borderRadius: gekigaFrame != null
              ? BorderRadius.zero
              : BorderRadius.circular(BlockTheme.radius),
          border: Border.all(
            color: gekigaFrame ?? BlockTheme.lineColor(theme.brightness),
            width: BlockTheme.borderWidth,
          ),
          // 揺らぎは面の塗りが透明になる。影を残すと透けて、黒く塗りつぶされる（2026-12-25）。
          boxShadow: gekigaFrame != null || theme.colorScheme.surface.a == 0
              ? null
              : [
                  BoxShadow(
                    color: theme.brightness == Brightness.dark
                        ? theme.colorScheme.primary
                        : BlockTheme.lightLine,
                    offset: const Offset(2, 2),
                  ),
                ],
        ),
        child: appClipRRect(
          context,
          borderRadius: inner,
          child: ColoredBox(
            color: backdrop,
            child: url != null
                ? (focal != null && !focal.isDefault
                      ? FocalImage(url: url, focal: focal)
                      : Image(
                          image: cachedNetworkImage(url),
                          fit: BoxFit.cover,
                        ))
                : Center(
                    child: IconTheme(
                      data: IconThemeData(
                        color: gekigaFrame == null
                            ? foregroundColor
                            : (gekigaInverted
                                  ? GekigaColors.panel
                                  : gekigaTextColor(context)),
                      ),
                      child: fallback,
                    ),
                  ),
          ),
        ),
      );
    }
    // 紙肌: メッセージの送信者のアイコンと同じく、へこんだ丸の窪みに嵌める（全体の大きさは同じ）。
    if (isKinariTheme(context)) {
      final inset = radius >= 16 ? 3.0 : 2.0;
      return SizedBox.square(
        dimension: radius * 2,
        child: KinariInset(
          color: Theme.of(context).colorScheme.surface,
          radius: radius,
          padding: EdgeInsets.all(inset),
          child: _circle(context, url, focal, backdrop, radius - inset),
        ),
      );
    }
    return _circle(context, url, focal, backdrop, radius);
  }

  /// 劇画のギザギザの枠。ギザギザの形は寸法で決まるので、枠と画像を別々の矩形から作ると、形が
  /// ずれて下地の隙間が出る。枠の線と同じ1つの形で切り抜き、画像は、その形の外接矩形まで
  /// わずかに拡大して敷く（2026-12-25、ユーザー指摘）。
  Widget _jaggedFrame(
    BuildContext context,
    String? url,
    ImageFocal? focal,
    Color backdrop,
    Color frameColor,
  ) {
    final size = radius * 2;
    final frame = PolygonBorder(
      StyleShapeKind.jagged,
      side: BorderSide(color: frameColor, width: BlockTheme.borderWidth),
    );
    // [PolygonBorder.paint]が線を引く形と同じもの。
    final path = frame.getOuterPath(
      (Offset.zero & Size.square(size)).deflate(BlockTheme.borderWidth / 2),
    );
    final bounds = path.getBounds();
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fromRect(
            rect: bounds,
            child: ClipPath(
              clipper: _PathClipper(path.shift(-bounds.topLeft)),
              child: ColoredBox(
                color: url == null && gekigaInverted
                    ? GekigaColors.onPanel
                    : GekigaColors.panel,
                child: ColoredBox(
                  color: backdrop,
                  child: url != null
                      ? (focal != null && !focal.isDefault
                            ? FocalImage(url: url, focal: focal)
                            : Image(
                                image: cachedNetworkImage(url),
                                fit: BoxFit.cover,
                              ))
                      : Center(
                          child: IconTheme(
                            data: IconThemeData(
                              color: gekigaInverted
                                  ? GekigaColors.panel
                                  : gekigaTextColor(context),
                            ),
                            child: fallback,
                          ),
                        ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _FramePainter(frame)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circle(
    BuildContext context,
    String? url,
    ImageFocal? focal,
    Color backdrop,
    double radius,
  ) {
    if (url != null && focal != null && !focal.isDefault) {
      return appCircleAvatar(
        context,
        radius: radius,
        backgroundColor: backdrop,
        child: appClipOval(
          context,
          child: SizedBox(
            width: radius * 2,
            height: radius * 2,
            child: FocalImage(url: url, focal: focal),
          ),
        ),
      );
    }
    return appCircleAvatar(
      context,
      radius: radius,
      backgroundImage: url != null ? cachedNetworkImage(url) : null,
      backgroundColor: backdrop,
      foregroundColor: foregroundColor,
      child: url == null ? fallback : null,
    );
  }
}

class _PathClipper extends CustomClipper<Path> {
  const _PathClipper(this.path);

  final Path path;

  @override
  Path getClip(Size size) => path;

  @override
  bool shouldReclip(_PathClipper oldClipper) => true;
}

class _FramePainter extends CustomPainter {
  const _FramePainter(this.border);

  final PolygonBorder border;

  @override
  void paint(Canvas canvas, Size size) =>
      border.paint(canvas, Offset.zero & size);

  @override
  bool shouldRepaint(_FramePainter oldDelegate) =>
      oldDelegate.border.side != border.side;
}
