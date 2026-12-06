import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// 背景の粒子と線（2026-12-02）。ホームページ（横丁）の背景（`ParticlesBackground.tsx`）と
/// 同じ見た目: 近い粒子どうしを線でつなぎ、ポインターの近くでは、粒子からポインターへ線が伸びる。
/// 点はロゴの4色、線は淡い緑灰（ライト・ダーク共通）。アプリ全体の背景の最下層に敷く（`main.dart`）ので、
/// 触れる操作は通す（ポインターは、全体の経路から読む）。
class BackgroundParticles extends StatefulWidget {
  const BackgroundParticles({super.key});

  @override
  State<BackgroundParticles> createState() => _BackgroundParticlesState();
}

class _Particle {
  _Particle(this.x, this.y, this.vx, this.vy, this.radius, this.colorIndex);

  double x;
  double y;
  double vx;
  double vy;
  final double radius;
  final int colorIndex;
}

class ParticleField extends ChangeNotifier {
  final particles = <_Particle>[];
  Offset? pointer;
  Size size = Size.zero;
  final _random = math.Random(11);

  /// 密度は、900×900につき60個（ホームページと同じ）。上限・下限で、極端な画面を抑える。
  static int countFor(Size s) =>
      (60 * s.width * s.height / 810000).round().clamp(18, 110);

  void resize(Size s) {
    if (s == size) return;
    final old = size;
    size = s;
    if (s.isEmpty) return;
    final want = countFor(s);
    if (particles.isEmpty || old.isEmpty) {
      particles.clear();
      for (var i = 0; i < want; i++) {
        particles.add(_spawn());
      }
    } else {
      // サイズが変わった時は、古いサイズに対する相対位置を保ったまま新サイズへ
      // 比例移動する（2026-12-06）。単純clampだと、一時的に小さいconstraintsで
      // 生成された粒子が元の小さい矩形に取り残され、そこから時間経過で画面全体へ
      // 拡散していくように見えてしまっていた。
      final sx = s.width / old.width;
      final sy = s.height / old.height;
      for (final p in particles) {
        p.x = (p.x * sx).clamp(0, s.width);
        p.y = (p.y * sy).clamp(0, s.height);
      }
      while (particles.length > want) {
        particles.removeLast();
      }
      while (particles.length < want) {
        particles.add(_spawn());
      }
    }
  }

  _Particle _spawn() {
    // 速さは、ホームページの`speed: 0.6`（30fps）に近い、毎秒18px。
    final angle = _random.nextDouble() * math.pi * 2;
    final speed = 18 * (0.5 + _random.nextDouble());
    return _Particle(
      _random.nextDouble() * size.width,
      _random.nextDouble() * size.height,
      math.cos(angle) * speed,
      math.sin(angle) * speed,
      1.5 + _random.nextDouble() * 1.5,
      _random.nextInt(4),
    );
  }

  void step(double dt) {
    for (final p in particles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      if (p.x < 0) {
        p.x = 0;
        p.vx = p.vx.abs();
      } else if (p.x > size.width) {
        p.x = size.width;
        p.vx = -p.vx.abs();
      }
      if (p.y < 0) {
        p.y = 0;
        p.vy = p.vy.abs();
      } else if (p.y > size.height) {
        p.y = size.height;
        p.vy = -p.vy.abs();
      }
    }
    notifyListeners();
  }
}

/// 粒子の状態は、アプリ全体で1つ（2026-12-02）。背景の層（[BackgroundParticles]）が動かし、
/// 横丁の部品の背面を通る層（[BackgroundParticlesOverlay]）も同じ粒子を描くので、チップの帯の裏から
/// 横丁の部品の背面まで、1つの粒子の群れとして続いて見える。
final particleField = ParticleField();

/// 背景の層と同じ粒子を、別の場所（横丁のWebView・iframeの部品の背面）へ重ねて描く。触れる操作は通す。
/// 部品の背面を通るので、部品が不透明な間は粒子は隠れて見えない（2026-12-06）。
/// 粒子の座標は画面全体のもの。この部品の画面上の位置の分だけずらして描く。
class BackgroundParticlesOverlay extends StatefulWidget {
  const BackgroundParticlesOverlay({super.key});

  @override
  State<BackgroundParticlesOverlay> createState() =>
      _BackgroundParticlesOverlayState();
}

class _BackgroundParticlesOverlayState
    extends State<BackgroundParticlesOverlay> {
  Offset _origin = Offset.zero;

  void _measure() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final o = box.localToGlobal(Offset.zero);
    if (o != _origin && mounted) setState(() => _origin = o);
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ParticlePainter(particleField, dark, origin: _origin),
        ),
      ),
    );
  }
}

class _BackgroundParticlesState extends State<BackgroundParticles>
    with SingleTickerProviderStateMixin {
  final _sim = particleField;
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  /// 30fpsに抑える（ホームページの`fpsLimit: 30`と同じ）。
  static const _frame = Duration(milliseconds: 33);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final delta = elapsed - _last;
      if (delta < _frame) return;
      _last = elapsed;
      _sim.step(math.min(delta.inMicroseconds / 1e6, 0.1));
    })..start();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    _ticker.dispose();
    _sim.pointer = null;
    super.dispose();
  }

  void _onPointer(PointerEvent event) {
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      _sim.pointer = null;
      return;
    }
    if (event is PointerHoverEvent ||
        event is PointerMoveEvent ||
        event is PointerDownEvent) {
      final box = context.findRenderObject();
      if (box is RenderBox && box.hasSize) {
        _sim.pointer = box.globalToLocal(event.position);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            _sim.resize(constraints.biggest);
            return CustomPaint(
              size: Size.infinite,
              painter: _ParticlePainter(_sim, dark),
            );
          },
        ),
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter(this.sim, this.dark, {this.origin = Offset.zero})
    : super(repaint: sim);

  final ParticleField sim;
  final bool dark;
  final Offset origin;

  static const _logoColors = [
    Color(0xFF2ECC71),
    Color(0xFFE74C3C),
    Color(0xFFEE7800),
    Color(0xFF7DB29A),
  ];
  static const _linkDistance = 150.0;
  static const _grabDistance = 180.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.translate(-origin.dx, -origin.dy);
    final ps = sim.particles;
    // 点はロゴの4色、線は淡い緑灰（ライト・ダーク共通、2026-12-02）。ライトは白い背景で見えるよう、濃さを上げる。
    const linkColor = Color(0xFF9FB8AD);
    final linkAlpha = dark ? 0.28 : 0.6;
    final grabAlpha = dark ? 0.6 : 0.85;
    final dotAlpha = dark ? 0.55 : 0.75;
    final line = Paint()
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < ps.length; i++) {
      for (var j = i + 1; j < ps.length; j++) {
        final dx = ps[i].x - ps[j].x;
        final dy = ps[i].y - ps[j].y;
        final d2 = dx * dx + dy * dy;
        if (d2 > _linkDistance * _linkDistance) continue;
        final t = 1 - math.sqrt(d2) / _linkDistance;
        line.color = linkColor.withValues(alpha: linkAlpha * t);
        canvas.drawLine(
          Offset(ps[i].x, ps[i].y),
          Offset(ps[j].x, ps[j].y),
          line,
        );
      }
    }
    final pointer = sim.pointer;
    if (pointer != null) {
      for (final p in ps) {
        final d = (Offset(p.x, p.y) - pointer).distance;
        if (d > _grabDistance) continue;
        line.color = linkColor.withValues(
          alpha: grabAlpha * (1 - d / _grabDistance),
        );
        canvas.drawLine(Offset(p.x, p.y), pointer, line);
      }
    }
    final dot = Paint();
    for (final p in ps) {
      dot.color = _logoColors[p.colorIndex].withValues(alpha: dotAlpha);
      canvas.drawCircle(Offset(p.x, p.y), p.radius, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter old) =>
      old.dark != dark || old.origin != origin;
}
