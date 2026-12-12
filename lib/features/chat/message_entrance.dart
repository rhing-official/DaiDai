import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import '../../models/slide_transition_style.dart';
import '../../theme/motion.dart';
import '../../widgets/sweep_reveal.dart';

/// 新着メッセージの検出の結果（[detectNewMessages]）。
typedef NewMessageScan = ({
  Set<String> known,
  DateTime? newest,
  List<String> fresh,
});

/// 一覧に新しく現れたメッセージを見つける（2026-12-01）。
///
/// [known]が`null`（最初の表示）なら、全て既知にして新着は無し。2回目以降は、[known]に無い
/// idで、送信時刻が直前の最新（[newest]）以降のものだけを新着とする。過去ログの読み込みで
/// 増えるのは古い側なので、新着にしない。送信時刻がまだ無い（サーバーの確定前の）ものは最新
/// 扱い。
NewMessageScan detectNewMessages({
  required Set<String>? known,
  required DateTime? newest,
  required List<({String id, DateTime? sentAt})> messages,
}) {
  DateTime? latest = newest;
  for (final m in messages) {
    final t = m.sentAt;
    if (t != null && (latest == null || t.isAfter(latest))) latest = t;
  }
  final all = {for (final m in messages) m.id};
  if (known == null) {
    return (known: all, newest: latest, fresh: const <String>[]);
  }
  final fresh = [
    for (final m in messages)
      if (!known.contains(m.id) &&
          (m.sentAt == null || newest == null || !m.sentAt!.isBefore(newest)))
        m.id,
  ];
  return (known: {...known, ...all}, newest: latest, fresh: fresh);
}

/// 新着の行を、画面遷移の種類（設定>画面遷移）に合わせた動きで現す（2026-12-01）。
///
/// 動くかどうかは、作られた時の[play]だけで決まり、後から変わらない（動く行は動き終わった後も
/// 同じ木のまま、動かない行は包まない。途中で木が変わって、行の状態が作り直されるのを避ける）。
/// 向きは[fromRight]（自分の吹き出しが右寄せの時だけ右から、他は左から）。
class MessageEntrance extends StatefulWidget {
  const MessageEntrance({
    required this.play,
    required this.fromRight,
    required this.child,
    this.onDone,
    super.key,
  });

  final bool play;
  final bool fromRight;
  final Widget child;

  /// 動き終わった時（一覧が、再び作られても、もう動かさないように覚える為）。
  final VoidCallback? onDone;

  @override
  State<MessageEntrance> createState() => _MessageEntranceState();
}

class _MessageEntranceState extends State<MessageEntrance>
    with SingleTickerProviderStateMixin {
  late final SlideTransitionStyle _style = activeSlideTransitionStyle;
  late final bool _playing = widget.play;
  AnimationController? _controller;

  @override
  void initState() {
    super.initState();
    if (!_playing) return;
    final controller = AnimationController(
      vsync: this,
      duration: _style.usesSweep
          ? sweepSlideDuration
          : (_style.usesDraw ? drawSlideDuration : popSlideDuration),
    );
    _controller = controller;
    controller.forward().whenComplete(() {
      if (mounted) widget.onDone?.call();
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (!_playing || controller == null) return widget.child;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: controller,
        child: widget.child,
        builder: (context, child) => entranceFrame(
          style: _style,
          t: controller.value,
          fromRight: widget.fromRight,
          child: child!,
        ),
      ),
    );
  }
}

/// 進行度[t]（0〜1）での、種類[style]の見た目。[t]が1なら、何も変えない（原位置・不透明・等倍）。
/// 動いている間と、動き終わった後で、木の形は同じ。
@visibleForTesting
Widget entranceFrame({
  required SlideTransitionStyle style,
  required double t,
  required bool fromRight,
  required Widget child,
}) {
  final side = fromRight ? Alignment.bottomRight : Alignment.bottomLeft;
  if (style.usesReveal) {
    return buildLayerReveal(
      style: style,
      progress: (style.usesSweep ? sweepSlideCurve : drawSlideCurve).transform(
        t,
      ),
      // 行は全幅。吹き出しの範囲だけに掛ける（2026-12-12、ユーザー報告）。
      fitContent: true,
      child: child,
    );
  }
  final c = popSlideCurve.transform(t);
  if (style == SlideTransitionStyle.pop) {
    final scale = popMinScale + (1 - popMinScale) * popScaleCurve.transform(t);
    return Opacity(
      opacity: c.clamp(0.0, 1.0),
      child: Transform.scale(scale: scale, alignment: side, child: child),
    );
  }
  Widget blurred(Widget w) {
    final sigma = (1 - c).clamp(0.0, 1.0) * slideBlurMaxSigma;
    return ImageFiltered(
      enabled: style.usesBlur && sigma > 0.05,
      imageFilter: ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: TileMode.decal,
      ),
      child: w,
    );
  }

  if (style == SlideTransitionStyle.suck) {
    final scale = suckMinScale + (1 - suckMinScale) * c;
    return Opacity(
      opacity: c.clamp(0.0, 1.0),
      child: Transform.scale(
        scale: scale,
        alignment: side,
        child: blurred(child),
      ),
    );
  }
  // スライド＋滲み／スライド。横へ半分ほど滑り込む（画面全体ではなく、行の幅の半分）。
  final dx = (1 - c) * 0.5 * (fromRight ? 1 : -1);
  final slid = FractionalTranslation(
    translation: Offset(dx, 0),
    child: blurred(child),
  );
  return style == SlideTransitionStyle.slide
      ? Opacity(opacity: 1, child: slid)
      : Opacity(opacity: c.clamp(0.0, 1.0), child: slid);
}
