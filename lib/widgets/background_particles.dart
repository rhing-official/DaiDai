import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// 背景の粒子と線（2026-12-02）。ホームページ（横丁）の背景（`ParticlesBackground.tsx`）と
/// 同じ見た目: 近い粒子どうしを線でつなぎ、ポインターの近くでは、粒子からポインターへ線が伸びる。
/// 点は標準のプリセット・登録色・今のアクセントカラー、線は今のアクセントカラー（2026-12-10。以前はロゴの4色と淡い緑灰）。アプリ全体の背景の最下層に敷く（`main.dart`）ので、
/// 触れる操作は通す（ポインターは、全体の経路から読む）。
class BackgroundParticles extends StatefulWidget {
  const BackgroundParticles({super.key});

  @override
  State<BackgroundParticles> createState() => _BackgroundParticlesState();
}

/// 粒子の色（2026-12-10）。点の色の一覧と、線の色。アプリ全体の上（`main.dart`）で、
/// 標準のプリセット・そのアカウントの登録色・今のアクセントカラーから決めて渡す。
/// 無い時（テスト等）は、従来のロゴの4色と淡い緑灰。
class ParticleColors extends InheritedWidget {
  const ParticleColors({
    required this.palette,
    required this.link,
    required super.child,
    super.key,
  });

  final List<Color> palette;
  final Color link;

  static const fallbackPalette = [
    Color(0xFF2ECC71),
    Color(0xFFE74C3C),
    Color(0xFFEE7800),
    Color(0xFF7DB29A),
  ];
  static const fallbackLink = Color(0xFF9FB8AD);

  static ({List<Color> palette, Color link}) of(BuildContext context) {
    final w = context.dependOnInheritedWidgetOfExactType<ParticleColors>();
    return (
      palette: w?.palette ?? fallbackPalette,
      link: w?.link ?? fallbackLink,
    );
  }

  @override
  bool updateShouldNotify(ParticleColors old) =>
      old.link != link || !listEquals(old.palette, palette);
}

class _Particle {
  _Particle(this.x, this.y, this.vx, this.vy, this.radius, this.colorSeed);

  double x;
  double y;
  double vx;
  double vy;
  final double radius;

  /// 0以上1未満。色の一覧の何番目に当たるかは、描く時に決める（一覧の数が変わっても、
  /// 粒子を作り直さず、割り当てが保たれる）。
  final double colorSeed;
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
      _random.nextDouble(),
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

/// 背景の層と同じ粒子を、不透明な面（横丁の読み込み中の覆い、詳細の裏打ち）の上へ描く。
/// 触れる操作は通す。粒子の座標は画面全体のものなので、この部品の画面上の位置の分だけずらして描く。
/// 位置は描くたびに調べる（2026-12-07）。組み立てた時に1回だけ測る作りは、画面の外で組み立てた
/// タブが、画面外の位置を覚えたままになり、粒子が全て範囲の外に出ていた。
///
/// 画面遷移に粒子を巻き込まない（2026-12-14、ユーザー指示）。祖先の`Transform`（スライド・縮小・
/// 拡大）を受けても、粒子が画面に固定されて見えるよう、平行移動だけでなく、画面までの変換の
/// 逆行列を掛けて描く。変換が変わった時は、粒子の更新を待たずに、その場で描き直す。
/// 妥協点: 不透明度・切り抜き・ぼかしは、複製の外側の部品が掛けるので、打ち消せない。
/// 複製と、下の画面の複製と、本物の粒子は同じ座標に在り、どれも固定なので、フェードと切り抜きでは
/// 粒子の位置は変わらない。ぼかしだけは、動く側の粒子がぼける。
class BackgroundParticlesOverlay extends StatefulWidget {
  const BackgroundParticlesOverlay({super.key});

  @override
  State<BackgroundParticlesOverlay> createState() =>
      _BackgroundParticlesOverlayState();
}

class _BackgroundParticlesOverlayState extends State<BackgroundParticlesOverlay>
    with SingleTickerProviderStateMixin {
  final _repaint = _RepaintSignal();
  late final Ticker _ticker;
  List<double>? _lastTransform;
  int _stableFrames = 0;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    // 動いている間（遷移中）だけ、毎フレーム、画面までの変換を比べて描き直す。変換が3フレーム
    // 続けて変わらなければ止める。止まったままの画面で、フレームを要求し続けない為。
    _ticker = createTicker((_) {
      if (_changed()) {
        _stableFrames = 0;
        _repaint.signal();
      } else if (++_stableFrames >= 3) {
        _ticker.stop();
      }
    });
    _watch();
  }

  /// 実際にフレームが有る度に、変換が変わっていないかを調べる。変わっていたら、描き直しの
  /// 列（[_ticker]）を始める。フレームを要求しないので、動きの無い画面では何も走らない。
  void _watch() {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (_disposed) return;
      if (!_ticker.isActive && _changed()) {
        _stableFrames = 0;
        _ticker.start();
        _repaint.signal();
      }
      _watch();
    });
  }

  /// 前回から変換が変わったか。変わっていれば、今の値を覚える。
  bool _changed() {
    final next = _globalToLocal()?.storage;
    final last = _lastTransform;
    final changed = next == null
        ? last != null
        : last == null || !_same(next, last);
    if (changed) _lastTransform = next == null ? null : List.of(next);
    return changed;
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  static bool _same(List<double> a, List<double> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// 画面の座標から、この部品の座標への変換。測れない時と、つぶれている時はnull。
  Matrix4? _globalToLocal() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    final m = box.getTransformTo(null);
    if (m.determinant().abs() < 1e-9) return null;
    return m..invert();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = ParticleColors.of(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ParticlePainter(
            particleField,
            dark,
            colors.palette,
            colors.link,
            globalToLocal: _globalToLocal,
            extraRepaint: _repaint,
          ),
        ),
      ),
    );
  }
}

class _RepaintSignal extends ChangeNotifier {
  void signal() => notifyListeners();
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
    final colors = ParticleColors.of(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            _sim.resize(constraints.biggest);
            return CustomPaint(
              size: Size.infinite,
              painter: _ParticlePainter(
                _sim,
                dark,
                colors.palette,
                colors.link,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter(
    this.sim,
    this.dark,
    this.palette,
    this.linkColor, {
    this.globalToLocal,
    Listenable? extraRepaint,
  }) : super(
         repaint: extraRepaint == null
             ? sim
             : Listenable.merge([sim, extraRepaint]),
       );

  final ParticleField sim;
  final bool dark;
  final List<Color> palette;
  final Color linkColor;
  final Matrix4? Function()? globalToLocal;

  static const _linkDistance = 150.0;
  static const _grabDistance = 180.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    if (globalToLocal != null) {
      final m = globalToLocal!.call();
      if (m == null) return;
      final v = m.storage;
      final translateOnly =
          v[0] == 1 && v[5] == 1 && v[10] == 1 && v[1] == 0 && v[4] == 0;
      if (translateOnly) {
        canvas.translate(v[12], v[13]);
      } else {
        canvas.transform(v);
      }
    }
    final ps = sim.particles;
    // 点は色の一覧から、線は今のアクセントカラー（2026-12-10。以前はロゴの4色と淡い緑灰）。ライトは白い背景で
    // 見えるよう、濃さを上げる。登録色は利用者が自由に選べるので、見えにくい色でも補正しない（装飾の為）。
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
      final color =
          palette[(p.colorSeed * palette.length).floor().clamp(
            0,
            palette.length - 1,
          )];
      dot.color = color.withValues(alpha: dotAlpha);
      canvas.drawCircle(Offset(p.x, p.y), p.radius, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter old) =>
      old.dark != dark ||
      old.globalToLocal != globalToLocal ||
      old.linkColor != linkColor ||
      !listEquals(old.palette, palette);
}
