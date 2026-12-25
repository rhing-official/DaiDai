import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'edge_blur.dart';
import 'keyboard_stable_body.dart';

/// メッセージ一覧の上下を、アルファマスクで透明へ溶かす（2026-11-27）。
///
/// 背景色を重ねる方式は使わない（背景が単色・ガラスのぼかし・画像のどれでも破綻しない為）。
/// 全UIスタイルで同じ見た目になる。
///
/// どこかで消し切ると、そこが境目に見えるので、画面の端まで少しずつ薄くする
/// （2026-12-25、ユーザー指示）。
///
/// - 上端: 画面の上端で完全に透明。上部バーの下端（[topClear]）の[topFade]下で不透明になる。
///   バーの裏にも、メッセージが薄く見える。
/// - 入力欄: 入力欄の上端（下から[boxTopFromBottom]の位置）の[boxFade]上から薄くなり、
///   入力欄の上端で完全に透明になる。そこから下は見せない。
/// - 上下とも、端へ近いほどぼかす。透明にするだけでは、枠線の輪郭がくっきり残る。
/// - 一番古い側まで読み切って止まっている時は、上端のフェード幅を0へ滑らかに減らし、
///   端のメッセージまではっきり見せる（[lastIndex]・[positions]・[topRestInset]）。
class ChatEdgeFade extends StatelessWidget {
  const ChatEdgeFade({
    required this.child,
    required this.topClear,
    this.boxTopFromBottom = 0,
    this.boxFade = defaultBoxFade,
    this.topFade = defaultFadeExtent,
    this.positions,
    this.lastIndex,
    this.topRestInset = 0,
    super.key,
  });

  final Widget child;

  /// 上部バーの下端の高さ。バーが無い時は0。
  final double topClear;

  /// 入力欄の上端の位置（一覧の下端から測る）。0なら入力欄は無く、下端はフェードしない。
  final double boxTopFromBottom;

  /// 入力欄の上端の手前で、薄くなり始める長さ。
  final double boxFade;

  /// 上部バーの下端から、不透明になるまでの長さ。
  final double topFade;

  /// 一覧のアイテム位置。[lastIndex]と合わせて、一番古い側の端に着いたかを調べる。
  final ValueListenable<Iterable<ItemPosition>>? positions;

  /// 画面上で一番上（一番古い）のアイテムの番号。reverse:trueの一覧では最後の番号。
  final int? lastIndex;

  /// 一番古いアイテムが、止まった時に一覧の上端から離れる高さ（上余白）。
  final double topRestInset;

  /// 既定のフェード幅。メッセージ1行分に少し足した大きさ。
  static const double defaultFadeExtent = 32;

  /// 入力欄の上端へ向けたフェードの既定の長さ。一番新しいメッセージが止まった時に薄く
  /// ならないよう、一覧の下余白にも、この長さを足すこと。
  static const double defaultBoxFade = 24;

  /// 端から離れ始めて、フェードが全幅になるまでの距離。
  static const double _edgeRamp = 24;

  /// 一番古いアイテムの上端が、止まった位置から[offset]だけ上へ動いた時の、
  /// 上端フェードの強さ（0〜1）。止まっている時は0。
  @visibleForTesting
  static double topStrength(double offset) =>
      (offset / _edgeRamp).clamp(0.0, 1.0);

  /// 一覧の高さ[height]・各長さから、マスクの色の並びと位置を作る。
  /// 位置は0〜1の割合で、単調に増える。[topStart]より上は透明。
  @visibleForTesting
  static ({List<double> alphas, List<double> stops}) buildMask({
    required double height,
    required double topClear,
    required double topFade,
    double topStart = 0,
    double boxTopFromBottom = 0,
    double boxFade = defaultBoxFade,
  }) {
    if (height <= 0) {
      return (alphas: const [1.0, 1.0], stops: const [0.0, 1.0]);
    }
    final start = topStart.clamp(0.0, height);
    final topEnd = (topClear + topFade).clamp(start, height);

    final alphas = <double>[];
    final stops = <double>[];
    void add(double y, double alpha) {
      final t = (y / height).clamp(0.0, 1.0);
      if (stops.isNotEmpty && t < stops.last) return;
      stops.add(t);
      alphas.add(alpha);
    }

    add(0, 0);
    add(start, 0);
    if (topEnd > start) {
      for (var i = 1; i <= kEdgeFadeSteps; i++) {
        final u = i / kEdgeFadeSteps;
        add(start + (topEnd - start) * u, edgeFadeEase(u));
      }
    } else {
      add(start, 1);
    }
    if (boxTopFromBottom > 0) {
      final end = (height - boxTopFromBottom).clamp(topEnd, height);
      final boxStart = (end - boxFade).clamp(topEnd, end);
      add(boxStart, 1);
      if (end > boxStart) {
        for (var i = 1; i <= kEdgeFadeSteps; i++) {
          final u = i / kEdgeFadeSteps;
          add(boxStart + (end - boxStart) * u, edgeFadeEase(1 - u));
        }
      } else {
        add(end, 0);
      }
      add(height, 0);
    } else {
      add(height, 1);
    }
    return (alphas: alphas, stops: stops);
  }

  @override
  Widget build(BuildContext context) {
    // キーボード・ぺったんドックで本体全体が上へずれている間は、画面の上端も、ずれた分だけ
    // 下がる。
    final shift = KeyboardShiftScope.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        Widget masked(double strength) {
          final mask = buildMask(
            height: height,
            topStart: shift,
            topClear: topClear + shift,
            topFade: topFade * strength,
            boxTopFromBottom: boxTopFromBottom,
            boxFade: boxFade,
          );
          // 透明にするだけでは、枠線の輪郭が薄くてもくっきり残るので、端へ近いほどぼかす。
          final topEnd = topClear + shift + topFade * strength;
          // 位置の割合は単調に増える。同じ位置が続いても良い。
          final faded = ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [for (final a in mask.alphas) Color.fromRGBO(0, 0, 0, a)],
              stops: mask.stops,
            ).createShader(bounds),
            child: child,
          );
          return Stack(
            fit: StackFit.passthrough,
            children: [
              faded,
              ...edgeBlurStrips(
                offset: shift,
                extent: topEnd - shift,
                atTop: true,
              ),
              if (boxTopFromBottom > 0)
                ...edgeBlurStrips(
                  offset: boxTopFromBottom,
                  extent: boxFade,
                  atTop: false,
                ),
            ],
          );
        }

        final listenable = positions;
        final last = lastIndex;
        if (listenable == null || last == null || height <= 0) {
          return masked(1);
        }
        return ValueListenableBuilder<Iterable<ItemPosition>>(
          valueListenable: listenable,
          builder: (context, items, _) {
            ItemPosition? oldest;
            for (final p in items) {
              if (p.index == last) {
                oldest = p;
                break;
              }
            }
            // 一番古いアイテムが見えていない間は、常に全幅。見えている時は、止まった
            // 位置からどれだけ上へ動いたかで、0から全幅へ。
            final strength = oldest == null
                ? 1.0
                : topStrength(
                    topRestInset - (1 - oldest.itemTrailingEdge) * height,
                  );
            return masked(strength);
          },
        );
      },
    );
  }
}
