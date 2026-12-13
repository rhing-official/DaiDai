import 'package:flutter/material.dart';

import '../theme/kinari/kinari_theme.dart';
import 'kinari_surface.dart';
import 'ring_list_scope.dart' show FaceHidden;
import '../theme/slant/slant_theme.dart';

/// 未読件数バッジ。CLAUDE.mdの配色規約（薄い背景色に白文字禁止）に従い、
/// 濃色のアクセントカラーを背景に使う（2026-09-02追加、2026-10-04に
/// `talks_tab.dart`のprivateクラスから寄合一覧でも使えるよう切り出し）。
class UnreadBadge extends StatelessWidget {
  const UnreadBadge({required this.count, this.onAccent = false, super.key})
    : attention = false;

  /// 件数の代わりに「!」を出す（承認待ちの友達申請など、操作や確認が要る印、2026-11-17）。
  const UnreadBadge.attention({this.onAccent = false, super.key})
    : count = 0,
      attention = true;

  final int count;
  final bool attention;

  /// 載っている行が、アクセントカラーで塗られているか（2026-12-08）。真の時は、塗りと文字の色を
  /// 入れ替える。語らいの一対・広場のタブの件数と同じ配色。
  final bool onAccent;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final fill = onAccent ? colorScheme.onPrimary : colorScheme.primary;
    final label = Text(
      attention ? '!' : (count > 99 ? '99+' : '$count'),
      style: TextStyle(
        color: onAccent ? colorScheme.primary : colorScheme.onPrimary,
        fontSize: 11,
        fontWeight: FontWeight.bold,
      ),
    );
    // 紙肌: アクセントの札も、へこませる。
    if (isKinariTheme(context)) {
      // 行の面が消えている間（揺らぎ）も、札は残す。札は内容の飾りで、消すと、数字が背景に溶ける
      // （2026-12-13、ユーザー決定「行の中の小さな箱は消さない」）。
      return FaceHidden(
        hidden: false,
        child: KinariInset(
          color: fill,
          radius: 10,
          depth: 2.2,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: label,
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: appBoxDecoration(
        context,
        color: fill,
        borderRadius: BorderRadius.circular(10),
      ),
      child: label,
    );
  }
}
