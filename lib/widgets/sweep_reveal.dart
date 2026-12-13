import 'dart:math' as math;

import 'package:flutter/material.dart' show Theme;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../models/slide_transition_style.dart';
import '../theme/backdrop_base.dart' show OpaqueScaffoldColor;
import 'scribble_paint.dart';

/// 画面遷移「掃き」（`SlideTransitionStyle.sweep`、2026-12-12追加）。参考動画4本目の、画面の切り替えを、
/// 4千コマ近くの差分で測った値から作った。
///
/// - 全画面の切り替えは、約0.5秒。画面は、フェードではなく、斜めの縁を持つ面に、押し流される。
/// - 縁は、全て、画面の対角に近い、同じ傾き。縁に沿って、黒の太い帯と、赤の細い帯が走る。
/// - 新しい画面は、縁の後ろから、左から右へ現れる。
///
/// 理想と違う点（2026-12-12、ユーザーの承認を得て実装、`文書/日記.md`にも記載）:
/// ①動画の、人物の影絵は、面の中に入れない。著作物の意匠を写さない、というユーザーの了承による。
/// ②動画の、前の画面を押し流す側（退く画面を縁が掃く）は、作らない。アプリの画面遷移は、新しい画面だけが
/// 重なる作りで、前の画面を別に描き直す層が無い。新しい画面が縁の後ろから現れる側だけで表した。

/// 画面遷移「掃き」の長さ。動画では、全画面の切り替えが約15コマ、0.5秒。
const Duration sweepSlideDuration = kSlideBaseDuration;
const Curve sweepSlideCurve = Curves.easeInOutCubic;

/// 縁の傾き。縁は、高さ[h]の間に、横へ[h]×この値だけずれる。
const double kSweepSkew = 0.62;

/// 縁の後ろに走る帯の幅（画面の幅に対する割合）。黒の太い帯と、その外の赤の細い帯。
const double kSweepBlackBand = 0.07;
const double kSweepRedBand = 0.022;

/// 帯の太さの下限（論理ピクセル）。箱だけに掃きを掛ける時、小さな箱で帯が細くなり過ぎないように。
const double kSweepBlackBandMin = 10;
const double kSweepRedBandMin = 4;

/// 太い帯の既定の色（背景が不明な時）。
const Color kSweepBlack = Color(0xFF000000);

/// 太い帯の色。背景の反対の色（背景が明るければ黒、暗ければ白）にする（2026-12-13、ユーザー指示
/// 「走りの色は黒だが、背景の反対色になるように可変にして」）。暗い背景で、黒の帯が背景に沈んで
/// 見えなくなるのを防ぐ。黒と白のうち、背景との対比が高いほうを選ぶ。
Color sweepBandColor(Color background) => background.computeLuminance() > 0.179
    ? const Color(0xFF000000)
    : const Color(0xFFFFFFFF);

/// 種類[style]に応じた、現れる動き。「描き」はペンの往復、「掃き」は斜めの縁が走る。
/// それ以外は、進み具合1の描き（何も切り取らない）を挟み、木の形を種類によらず同じにする。
Widget buildLayerReveal({
  required SlideTransitionStyle style,
  required double progress,
  required Widget child,
  bool fitContent = false,
}) {
  if (style.usesSweep) {
    return SweepLayerReveal(
      progress: progress,
      fitContent: fitContent,
      child: child,
    );
  }
  return ScribbleLayerReveal(
    progress: style.usesDraw ? progress : 1.0,
    fitContent: fitContent,
    child: child,
  );
}

/// 進み具合[progress]（0〜1）の分だけ、斜めの縁が左から右へ走り、縁の後ろの子だけを見せる。
/// 縁の上に、黒の帯と、アクセントカラーの帯を重ねる。アクセントカラーは、[Theme]の`colorScheme.primary`。
class SweepLayerReveal extends SingleChildRenderObjectWidget {
  const SweepLayerReveal({
    required this.progress,
    required super.child,
    this.fitContent = false,
    super.key,
  });

  final double progress;

  /// 真の時は、画面全体ではなく、中の見える箱の範囲だけに、縁と帯を走らせる（2026-12-12）。
  /// 小さなポップアップで、画面全体に縁が走ると、目の負担が大きい為。
  final bool fitContent;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderSweepLayerReveal(
        progress,
        Theme.of(context).colorScheme.primary,
        fitContent,
        sweepBandColor(Theme.of(context).opaqueScaffoldBackground),
      );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderSweepLayerReveal renderObject,
  ) {
    renderObject
      ..progress = progress
      ..fitContent = fitContent
      ..accent = Theme.of(context).colorScheme.primary
      ..bandColor = sweepBandColor(Theme.of(context).opaqueScaffoldBackground);
  }
}

/// 縁の頂点。進み具合[p]で、上端の縁の位置（x）と、下端の縁の位置（x）を返す。
/// 上端は右へ、下端は[skew]の分だけ左にずれる。進み具合0で、縁は完全に画面の外の左、1で右。
///
/// [extra]は、縁の後ろに付く帯の幅の合計（2026-12-13）。縁だけが右端に着く距離だと、進み具合1の時に、
/// 縁の後ろの帯がまだ画面の中に残り、端で止まって突然消えた（ユーザー報告）。その分だけ余計に走り、
/// 進み具合1で、縁も帯も画面の右外へ抜ける。進み具合0は、縁も帯も画面の左外で、外から入ってくる。
@visibleForTesting
({double top, double bottom}) sweepEdge(
  double p,
  Size size, {
  double extra = 0,
}) {
  final skew = size.height * kSweepSkew;
  final top = p * (size.width + skew + extra);
  return (top: top, bottom: top - skew);
}

/// 縁の後ろに走る、赤い帯と黒い帯の幅（論理ピクセル）。[width]は、掃きを掛ける範囲の幅。
({double red, double black}) _bandWidths(double width) => (
  red: math.max(width * kSweepRedBand, kSweepRedBandMin),
  black: math.max(width * kSweepBlackBand, kSweepBlackBandMin),
);

class RenderSweepLayerReveal extends RenderProxyBox {
  RenderSweepLayerReveal(
    this._progress,
    this._accent,
    this._fitContent, [
    this._bandColor = kSweepBlack,
  ]);

  Color _bandColor;
  set bandColor(Color value) {
    if (value == _bandColor) return;
    _bandColor = value;
    markNeedsPaint();
  }

  bool _fitContent;
  set fitContent(bool value) {
    if (value == _fitContent) return;
    _fitContent = value;
    markNeedsPaint();
  }

  double _progress;
  Color _accent;
  set accent(Color value) {
    if (value == _accent) return;
    _accent = value;
    markNeedsPaint();
  }

  set progress(double value) {
    if (value == _progress) return;
    _progress = value;
    markNeedsPaint();
  }

  final LayerHandle<ClipPathLayer> _clipLayer = LayerHandle<ClipPathLayer>();

  @override
  void dispose() {
    _clipLayer.layer = null;
    super.dispose();
  }

  Path _revealPath(Size size, Offset origin) {
    final b = _bandWidths(size.width);
    final e = sweepEdge(_progress, size, extra: b.red + b.black);
    return (Path()
          ..moveTo(0, 0)
          ..lineTo(e.top, 0)
          ..lineTo(e.bottom, size.height)
          ..lineTo(0, size.height)
          ..close())
        .shift(origin);
  }

  /// 縁に沿った、幅[w]の帯。縁より後ろ（左）に、[offset]だけ離して置く。
  Path _band(Size size, double offset, double w) {
    final b = _bandWidths(size.width);
    final e = sweepEdge(_progress, size, extra: b.red + b.black);
    return Path()
      ..moveTo(e.top - offset - w, 0)
      ..lineTo(e.top - offset, 0)
      ..lineTo(e.bottom - offset, size.height)
      ..lineTo(e.bottom - offset - w, size.height)
      ..close();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    if (_progress >= 1) {
      _clipLayer.layer = null;
      context.paintChild(child, offset);
      return;
    }
    if (_progress <= 0) {
      _clipLayer.layer = null;
      return;
    }
    final box = _fitContent ? visibleContentRect(this) : Offset.zero & size;
    final area = box.shift(offset);
    _clipLayer.layer = context.pushClipPath(
      needsCompositing,
      offset,
      Offset.zero & size,
      _revealPath(box.size, box.topLeft),
      (context, offset) => context.paintChild(child, offset),
      clipBehavior: Clip.antiAlias,
      oldLayer: _clipLayer.layer,
    );
    // 縁の後ろの、黒い太い帯と、その外側の赤い細い帯。子の上に重ねる。
    final canvas = context.canvas;
    canvas.save();
    canvas.clipRect(area);
    canvas.translate(area.left, area.top);
    final bandSize = box.size;
    final (:red, :black) = _bandWidths(bandSize.width);
    canvas.drawPath(_band(bandSize, 0, red), Paint()..color = _accent);
    canvas.drawPath(_band(bandSize, red, black), Paint()..color = _bandColor);
    canvas.restore();
  }
}
