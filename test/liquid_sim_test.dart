import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/widgets/liquid_sim.dart';

void main() {
  test('5つ跨いでも、途中に水を取り残さず、最後の1つだけが満水になる', () {
    final sim = LiquidSim()
      ..rects = [
        for (var i = 0; i < 6; i++) Rect.fromLTWH(i * 70.0, 0, 56, 56),
      ];
    sim.fillInstantly(0);
    sim.startTransition(0, 5);
    var active = true;
    for (var f = 0; f < 600 && active; f++) {
      active = sim.step(1 / 60);
    }
    for (var i = 0; i < 5; i++) {
      expect(sim.tank(i).water.total, lessThan(0.5), reason: '項目$i');
    }
    expect(sim.tank(5).water.level, greaterThan(0.97));
  });

  test('流量は水位に応じて細くなり、空になるまでの時間は従来（約0.55秒）に近い範囲', () {
    final sim = LiquidSim()
      ..rects = [Rect.fromLTWH(0, 0, 56, 56), Rect.fromLTWH(70, 0, 56, 56)];
    sim.fillInstantly(0);
    sim.startTransition(0, 1);
    const dt = 1 / 240;
    final flows = <double>[];
    double? emptiedAt;
    for (var f = 0; f < 240 * 3; f++) {
      sim.step(dt);
      flows.add(sim.streams.isEmpty ? 0 : sim.streams.first.flowNow);
      if (emptiedAt == null && sim.tank(0).water.total < 0.05 * 24) {
        emptiedAt = (f + 1) * dt;
      }
    }
    // 始めは太く、途中で細くなる。
    final peak = flows.take(120).reduce((a, b) => a > b ? a : b);
    expect(peak, greaterThan(0.5));
    expect(flows[(0.45 * 240).round()], lessThan(peak * 0.6));
    // 空になるまでの時間は、従来の一定の流量（0.55秒）から大きく外れない。
    expect(emptiedAt, isNotNull);
    expect(emptiedAt!, inInclusiveRange(0.4, 0.95));
    // 量は保たれ、次の項目が満水になる。
    expect(sim.tank(1).water.level, greaterThan(0.97));
  });

  test('幅の広いブロックでも、入った水が盛り上がって容器を超えず、収まる', () {
    for (final width in [56.0, 320.0, 600.0]) {
      final sim = LiquidSim()
        ..rects = [
          Rect.fromLTWH(0, 0, width, 56),
          Rect.fromLTWH(0, 60, width, 56),
        ];
      sim.fillInstantly(0);
      sim.startTransition(0, 1);
      var maxDepth = 0.0;
      double spread = 1;
      for (var f = 1; f <= 240 * 2; f++) {
        sim.step(1 / 240);
        final d = sim.tank(1).water.depths;
        final mx = d.reduce((a, b) => a > b ? a : b);
        final mn = d.reduce((a, b) => a < b ? a : b);
        if (mx > maxDepth) maxDepth = mx;
        if (f == 240 * 1.6) spread = mx - mn;
      }
      expect(maxDepth, lessThan(1.3), reason: '幅$width');
      expect(spread, lessThan(0.2), reason: '幅$width');
    }
  });
}
