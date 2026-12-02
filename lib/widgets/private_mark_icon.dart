import 'package:flutter/material.dart';

/// 寄合・談論の種類のアイコンに、内寄合・内談論の印を付ける（2026-12-02）。
/// 右上の角を丸く切り欠き、そこに、目に斜線の入った小さな印をはめ込む（Discordの
/// 非公開チャンネルの表示と同じ作り方。丸を塗って重ねるより、すっきり見える）。
/// 印は「限られた人にしか見えない」の意味で、文字を使わない為、漢字が読めなくても、
/// 言語が違っても伝わる。印の絵は鍵ではなく目にして、Discordの表示とは別にしている。
/// 切り欠きの中に印を置くので、アイコンの横に何も並べず、占有する幅は増えない。
class PrivateMarkIcon extends StatelessWidget {
  const PrivateMarkIcon({
    required this.icon,
    required this.size,
    required this.color,
    required this.isPrivate,
    super.key,
  });

  final IconData icon;
  final double size;
  final Color color;
  final bool isPrivate;

  @override
  Widget build(BuildContext context) {
    final base = Icon(icon, size: size, color: color);
    if (!isPrivate) return base;
    final glyph = size * 0.6;
    // 切り欠きの中心は、アイコンの右上の角の少し内側。印は切り欠きの中心に置く。
    final center = Offset(size * 0.84, size * 0.16);
    final holeRadius = glyph * 0.5 + size * 0.1;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipPath(
          clipper: _NotchClipper(center: center, radius: holeRadius),
          child: base,
        ),
        Positioned(
          left: center.dx - glyph / 2,
          top: center.dy - glyph / 2,
          child: Icon(Icons.visibility_off_rounded, size: glyph, color: color),
        ),
      ],
    );
  }
}

/// アイコンの外枠から、円を1つ切り抜いた形にする。
class _NotchClipper extends CustomClipper<Path> {
  const _NotchClipper({required this.center, required this.radius});

  final Offset center;
  final double radius;

  @override
  Path getClip(Size size) {
    return Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldReclip(_NotchClipper old) =>
      old.center != center || old.radius != radius;
}
