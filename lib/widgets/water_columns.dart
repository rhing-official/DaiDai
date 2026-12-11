import 'dart:math' as math;

/// 水槽の水面の高さ場（2026-11-26）。細い柱の列（仮想パイプ法、O'Brien・Hodgins）で、
/// 隣り合う柱の水深の差が、柱の間の流れ（[flux]）を加速し、その流れが水を隣へ運ぶ。
/// 水は、運ばれた分だけ増減するので、**量が保たれる**。水は片側から流れ込むと、底を
/// 這って広がり、反対の壁で跳ね返って揺れ、やがて平らに収まる（スロッシング）。
///
/// 水深は、正規化している（1が満水＝チップの高さいっぱい）。
class WaterColumns {
  WaterColumns({this.count = 24, this.gravity = 40000, this.damping = 2.5})
    : depths = List<double>.filled(count, 0),
      flux = List<double>.filled(count - 1, 0),
      _weights = List<double>.filled(count, 0),
      _baseGravity = gravity;

  /// 柱の数。
  final int count;

  /// 重力（水深の差が流れを加速する強さ）。大きいほど波が速く進む。[fitWidth]で、
  /// 項目の幅に合わせて変わる。
  double gravity;

  final double _baseGravity;
  double _fittedWidth = 0;

  /// [gravity]が基準の値になる幅（px）。これより狭い項目は、基準のまま。
  static const double referenceWidth = 140;

  /// 幅に応じた重力の下限（基準に対する比）。実寸どおり幅の2乗に反比例させると、広い行
  /// （320px以上）で、入った水が広がる前に入口へ盛り上がり、容器の高さの1.5倍以上に
  /// なって、1秒を過ぎても偏ったままだった（2026-12-11、ユーザー報告。0.15で測定）。
  /// 下限0.5では、600pxでも、最大深さは従来と同じ水準の約1.2で、1.6秒で平らに収まる。
  /// 妥協: 実寸どおりなら、広い行の波はもっと遅い。見た目を保つ為に、遅くするのは約3割まで。
  static const double minGravityScale = 0.5;

  /// 流れの加速に掛ける水深の下限。浅い所や水の先端で、広がりが止まって見えない為。
  /// 0.15では、入った水が入口に盛り上がり、最大深さが1.3〜1.9になった（測定）。0.5で
  /// 約1.2に収まる。実際の浅い水の波は、もっと遅い（妥協）。
  static const double minFlowDepth = 0.5;

  /// 計算用の作業領域（`add`・`remove`の重み。毎回確保しない）。
  final List<double> _weights;

  /// 項目の幅（px）に、波の速さを合わせる（2026-12-11）。柱は0〜1に正規化しているので、
  /// そのままでは、幅の広い行でも小さなチップでも、波が同じ時間で端に着く。実際の寸法では、
  /// 波は、幅に反比例して遅くなる（柱の間隔が広がる）はずなので、重力を幅の2乗に反比例
  /// させる（波の速さは重力の平方根）。基準より狭い項目は、基準のまま（速く動かすと、
  /// 刻みが増えて重くなる）。理想は、高さも含めた実寸の波だが、水深は正規化しており、
  /// 幅だけで決めた。
  void fitWidth(double widthPx) {
    if (widthPx <= 0 || (widthPx - _fittedWidth).abs() < 0.5) return;
    _fittedWidth = widthPx;
    final ratio = referenceWidth / widthPx;
    gravity = _baseGravity * (ratio * ratio).clamp(minGravityScale, 1.0);
  }

  /// 流れが減衰する速さ（1/秒）。
  final double damping;

  /// 各柱の水深（0〜[maxDepth]）。
  final List<double> depths;

  /// 柱[i]から柱[i+1]への流れ（水深×柱／秒。正が右向き）。
  final List<double> flux;

  /// 水深の上限。これ以上は、溢れる。
  static const double maxDepth = 1.08;

  /// 波が1ステップで進む柱の数の上限。これを超えると不安定になる為、刻みを細かくする。
  static const double _maxColumnsPerStep = 0.67;

  /// 時間刻みの上限。波の速さは、柱の数で数えて`sqrt(重力×最大の水深)`。
  double get maxStep => _maxColumnsPerStep / math.sqrt(gravity * maxDepth);

  /// [dt]秒進める。刻みは等分し、減衰の係数は、1回の[step]で1度だけ求める。
  void step(double dt) {
    if (dt <= 1e-9) return;
    final n = (dt / maxStep).ceil();
    final h = dt / n;
    final decay = math.exp(-damping * h);
    for (var k = 0; k < n; k++) {
      _substep(h, decay);
    }
  }

  void _substep(double dt, double decay) {
    for (var i = 0; i < count - 1; i++) {
      // 浅い水の波の速さは`√(重力×水深)`なので、加速に隣り合う柱の平均水深を掛ける
      // （2026-12-11）。水が少ないほど波はゆっくり広がり、満水では従来と同じ。水の先端
      // （片方が空の柱）で広がりが止まらないよう、下限を置く。
      final depth = math.max(minFlowDepth, (depths[i] + depths[i + 1]) * 0.5);
      var f =
          (flux[i] + gravity * depth * (depths[i] - depths[i + 1]) * dt) *
          decay;
      // 水の無い柱から、有る以上は流せない（水深が負にならない）。
      final limit = (f > 0 ? depths[i] : depths[i + 1]) * 0.45 / dt;
      f = f.clamp(-limit, limit);
      flux[i] = f;
    }
    for (var i = 0; i < count; i++) {
      final inflow = i > 0 ? flux[i - 1] : 0.0;
      final outflow = i < count - 1 ? flux[i] : 0.0;
      depths[i] = math.max(0.0, depths[i] + (inflow - outflow) * dt);
    }
  }

  /// 水の量（水深の合計）。満水が[count]。
  double get total => depths.fold(0.0, (a, b) => a + b);

  /// 水位（平均の水深。0〜1）。
  double get level => total / count;

  /// 流れの大きさ。収まったかの判定に使う。
  double get activity {
    var m = 0.0;
    for (final f in flux) {
      m = math.max(m, f.abs());
    }
    return m;
  }

  bool get isEmpty => total < 0.02 && activity < 0.05;

  /// 全ての柱がほぼ満水で、動きが収まっているか。
  bool get isFull =>
      activity < 0.2 && depths.every((d) => d >= 0.985 && d <= 1.03);

  /// 全体を満水にする（動きは止める）。
  void fillInstantly() {
    for (var i = 0; i < count; i++) {
      depths[i] = 1;
    }
    for (var i = 0; i < flux.length; i++) {
      flux[i] = 0;
    }
  }

  /// [x01]を中心に、広がり[spread]のガウスの重みを`_weights`へ入れ、合計を返す。
  /// 4×広がりより外は、重みが1e-7以下なので、計算しない（`exp`の回数を減らす）。
  double _fillWeights(double x01, double spread) {
    final center = x01.clamp(0.0, 1.0) * (count - 1);
    final reach = (spread * 4).ceil();
    final lo = math.max(0, center.floor() - reach);
    final hi = math.min(count - 1, center.ceil() + reach);
    for (var i = 0; i < count; i++) {
      _weights[i] = 0;
    }
    var sum = 0.0;
    for (var i = lo; i <= hi; i++) {
      final d = (i - center) / spread;
      final w = math.exp(-d * d);
      _weights[i] = w;
      sum += w;
    }
    return sum;
  }

  /// 位置[x01]（0〜1）の近くへ、水を[volume]足す。入りきらない分（満水を超える分）を返す。
  double add(double x01, double volume, {double spread = 1.6}) {
    final weightSum = _fillWeights(x01, spread);
    var leftover = 0.0;
    for (var i = 0; i < count; i++) {
      final w = _weights[i];
      if (w == 0) continue;
      final share = volume * w / weightSum;
      final room = maxDepth - depths[i];
      final put = math.min(share, math.max(0.0, room));
      depths[i] += put;
      leftover += share - put;
    }
    return leftover;
  }

  /// 位置[x01]の近くから、水を最大[volume]抜く。抜けた量を返す。
  double remove(double x01, double volume, {double spread = 2.2}) {
    final weightSum = _fillWeights(x01, spread);
    var removed = 0.0;
    for (var i = 0; i < count; i++) {
      final w = _weights[i];
      if (w == 0) continue;
      final share = volume * w / weightSum;
      final take = math.min(share, depths[i]);
      depths[i] -= take;
      removed += take;
    }
    // 近くの柱が空なら、足りない分は、残りの水から抜く（全体では量が足りる限り）。
    var shortfall = volume - removed;
    if (shortfall > 1e-9) {
      for (var i = 0; i < count && shortfall > 1e-9; i++) {
        final take = math.min(shortfall, depths[i]);
        depths[i] -= take;
        removed += take;
        shortfall -= take;
      }
    }
    return removed;
  }

  /// 位置[x01]を叩いて、そこを中心に水を左右へ押し出す（へこんで、波が広がる）。
  void impulse(double x01, double strength, {double width = 2.2}) {
    final center = x01.clamp(0.0, 1.0) * (count - 1);
    for (var i = 0; i < count - 1; i++) {
      final d = (i + 0.5 - center) / width;
      final push = strength * math.exp(-d * d) * (i + 0.5 < center ? -1 : 1);
      // 水の有る所だけ押し出す。
      final limit = math.min(depths[i], depths[i + 1]) * 8;
      flux[i] += push.clamp(-limit, limit);
    }
  }

  /// 片側へ水を寄せる（傾け）。[side]が1なら右へ、-1なら左へ流れる。
  void tilt(double side, double strength) {
    for (var i = 0; i < count - 1; i++) {
      flux[i] += side * strength * math.min(depths[i], depths[i + 1]);
    }
  }

  /// 位置[x01]（0〜1）の水深（柱の間は線形に補間）。
  double depthAt(double x01) {
    final f = x01.clamp(0.0, 1.0) * (count - 1);
    final i = f.floor().clamp(0, count - 2);
    final t = f - i;
    return depths[i] * (1 - t) + depths[i + 1] * t;
  }
}
