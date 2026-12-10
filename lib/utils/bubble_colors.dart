import 'dart:math' as math;
import 'dart:ui';

import '../theme/text_prominence_colors.dart';

/// メッセージの吹き出しの塗り色（2026-11-27）。
///
/// 背景（[background]）から、はっきり離れた色にする。ライトの背景なら濃く、ダークの背景なら
/// 明るくする。固定の灰色にしていた時は、背景とほとんど同じ色になる組み合わせが有り、
/// 吹き出しが見えにくかった。
/// 自分の吹き出し（[isMe]）は、アクセントカラー（[accent]）そのままで塗る（2026-12-10、
/// ユーザー決定。以前は相手の色へ25%だけ混ぜていた）。半透明のアクセントは、相手の色の
/// 上に重ねた不透明な色にする。文字色は、呼び出し側が、塗りの明るさから黒か白を選ぶ。
///
/// [strength]は、背景からの離し具合の倍率。へこんだ面で描く紙肌は、小さくする。
Color chatBubbleFill({
  required Color background,
  required Color accent,
  required bool isMe,
  double strength = 1.0,
}) {
  final dark = background.computeLuminance() < 0.5;
  // ダークは、明るい側へ離す方が見えやすい。真っ黒の背景でも、塗りが沈まない大きさにする。
  final step = (dark ? 0.16 : 0.12) * strength;
  final other = Color.lerp(
    background,
    dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
    step,
  )!;
  if (!isMe) return other;
  // 半透明のアクセントカラーは、相手の色の上に重ねた見た目にする。
  return Color.alphaBlend(accent, other);
}

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance() + 0.05;
  final lb = b.computeLuminance() + 0.05;
  return math.max(la, lb) / math.min(la, lb);
}

/// [background]の上に載せる文字色（2026-12-10）。半透明なら[surfaceBase]へ合成してから、
/// 濃い文字と明るい文字のうち、背景との対比が大きい方を選ぶ。以前は
/// `estimateBrightnessForColor`の明暗の二択で、橙のような中間の明るさで、対比の小さい
/// 白を選んでいた。アクセントそのままの塗りでも読めるように、対比で決める。
Color readableTextColorOn(Color background, Color surfaceBase) {
  final composited = Color.alphaBlend(background, surfaceBase);
  final dark = TextProminence.lightPrimary;
  final light = TextProminence.darkPrimary;
  return _contrastRatio(composited, dark) >= _contrastRatio(composited, light)
      ? dark
      : light;
}
