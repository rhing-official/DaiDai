import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/motion.dart';
import '../../models/app_ui_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/selection_motion_provider.dart';
import '../flicker_motion.dart';
import '../scribble_paint.dart';
import '../gekiga/settings_tile.dart';
import '../../theme/style_shapes.dart';
import 'toggle_style.dart';
import '../../theme/slant/slant_theme.dart';

/// 弾むスイッチ（2026-11-05、Material標準の`Switch`の置き換え）。押すとつまみが横に
/// 伸び、動いた先で少し行き過ぎてから戻る。トラックの色はなめらかに切り替わり、
/// オンになるとつまみの中にチェックが描かれる。つまみのドラッグでも切り替わる。
/// 動きは「選択の動き」の扱いで、アニメーションの設定がオフでも動く（2026-12-08）。
class AppSwitch extends ConsumerStatefulWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.onDarkSurface = false,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  /// 劇画の黒いタイルの上に置く時、白黒を反転する。
  final bool onDarkSurface;

  @override
  ConsumerState<AppSwitch> createState() => _AppSwitchState();
}

class _AppSwitchState extends ConsumerState<AppSwitch>
    with SingleTickerProviderStateMixin {
  static const _trackWidth = 52.0;
  static const _trackHeight = 30.0;
  static const _thumbRest = 22.0;
  static const _thumbPressed = 28.0;
  static const _inset = 4.0;

  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: widget.value ? 1 : 0,
  );
  bool _pressed = false;
  bool _focused = false;
  double _dragDx = 0;

  bool get _enabled => widget.onChanged != null;

  @override
  void didUpdateWidget(AppSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _animateTo(widget.value);
  }

  void _animateTo(bool on) {
    final target = on ? 1.0 : 0.0;
    _position.animateTo(
      target,
      duration: toggleDurationFor(ref, springDuration),
      curve: springCurve,
    );
  }

  void _toggle() {
    if (!_enabled) return;
    HapticFeedback.selectionClick();
    widget.onChanged!(!widget.value);
  }

  /// トラックの塗り。選択の動きに合わせる（液体=水が満ちる、描き=ペンで塗る、滑り=塗りが
  /// つまみに付いて滑る、囲み・無し=即時。囲みは別に、つまみを線の丸で囲む）。
  Widget _fillLayers(
    SelectionMotion motion,
    ToggleColors colors,
    double t,
    double travel,
    double thumbWidth,
  ) {
    final on = ColoredBox(color: colors.onFill, child: const SizedBox.expand());
    final off = ColoredBox(
      color: colors.offFill,
      child: const SizedBox.expand(),
    );
    switch (motion) {
      case SelectionMotion.liquid:
        return Stack(
          fit: StackFit.expand,
          children: [
            off,
            if (t > 0)
              ClipPath(clipper: _WaveClipper(t, widget.value), child: on),
          ],
        );
      case SelectionMotion.draw:
        return Stack(
          fit: StackFit.expand,
          children: [
            off,
            if (t > 0) ScribbleReveal(progress: t, child: on),
          ],
        );
      case SelectionMotion.slide:
        return Stack(
          fit: StackFit.expand,
          children: [
            off,
            Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                // t=0で0、t=1でトラック全幅。つまみの動きに付いて伸びる。
                width: _trackWidth * t,
                child: on,
              ),
            ),
          ],
        );
      case SelectionMotion.ring:
      case SelectionMotion.impact:
      case SelectionMotion.flicker:
      case SelectionMotion.none:
        return t >= 0.5 ? on : off;
    }
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ToggleColors.of(context, ref, onDark: widget.onDarkSurface);
    final scheme = Theme.of(context).colorScheme;
    final thumbWidth = _pressed ? _thumbPressed : _thumbRest;
    final motion = ref.watch(selectionMotionProvider);

    final control = AnimatedBuilder(
      animation: _position,
      builder: (context, _) {
        final v = _position.value;
        final t = v.clamp(0.0, 1.0);
        final travel = _trackWidth - _inset * 2 - thumbWidth;
        final radius = BorderRadius.circular(_trackHeight / 2);
        // 塗りと溝の影は、枠の外縁まで広げ、枠をその上に描く。枠の内側だけに塗ると、
        // 枠との境に縫い目の隙間が出る（劇画の太い枠で目立つ）。
        return SizedBox(
          width: _trackWidth,
          height: _trackHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: appClipRRect(
                  context,
                  borderRadius: radius,
                  // 揺らぎ: オンの間、トラックの縁に欠片が明滅する。つまみは、この上に描く。
                  child: FlickerOverlay(
                    selected: t >= 0.5,
                    shape: appStadium(context),
                    child: _fillLayers(motion, colors, t, travel, thumbWidth),
                  ),
                ),
              ),
              // 紙肌: 塗りの上から、溝の内側の影を重ねる。
              if (colors.recessed)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: appKinariInset(context, borderRadius: radius),
                    ),
                  ),
                ),
              Positioned.fill(
                child: Container(
                  decoration: appBoxDecoration(
                    context,
                    borderRadius: radius,
                    border: Border.all(
                      color: _focused
                          ? scheme.onSurface
                          : Color.lerp(colors.border, colors.onFill, t)!,
                      width: _focused ? 2 : colors.borderWidth,
                    ),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (motion == SelectionMotion.ring)
                        Positioned(
                          left: _inset - colors.borderWidth + travel * v - 3,
                          top: (_trackHeight - 22) / 2 - colors.borderWidth - 3,
                          width: thumbWidth + 6,
                          height: 28,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: appBoxDecoration(
                                context,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: colors.check.withValues(alpha: t),
                                  width: 1.6,
                                ),
                              ),
                            ),
                          ),
                        ),
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 120),
                        curve: Curves.easeOut,
                        left: _inset - colors.borderWidth + travel * v,
                        top: (_trackHeight - 22) / 2 - colors.borderWidth,
                        width: thumbWidth,
                        height: 22,
                        child: DecoratedBox(
                          decoration: colors.recessed
                              ? appKinariInset(
                                  context,
                                  color: Color.lerp(
                                    colors.offThumb,
                                    colors.onThumb,
                                    t,
                                  ),
                                  borderRadius: BorderRadius.circular(11),
                                )
                              : appBoxDecoration(
                                  context,
                                  color: Color.lerp(
                                    colors.offThumb,
                                    colors.onThumb,
                                    t,
                                  ),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                          child: CustomPaint(
                            painter: _CheckPainter(
                              progress: t,
                              color: colors.check,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    return Semantics(
      toggled: widget.value,
      enabled: _enabled,
      onTap: _enabled ? _toggle : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _toggle();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          onTap: _toggle,
          onHorizontalDragStart: _enabled
              ? (_) => setState(() {
                  _pressed = true;
                  _dragDx = 0;
                })
              : null,
          onHorizontalDragUpdate: _enabled
              ? (d) => _dragDx += d.delta.dx
              : null,
          onHorizontalDragEnd: _enabled
              ? (_) {
                  setState(() => _pressed = false);
                  if (_dragDx > 4 && !widget.value) _toggle();
                  if (_dragDx < -4 && widget.value) _toggle();
                }
              : null,
          child: Opacity(
            opacity: _enabled ? 1 : 0.4,
            // 独特の形（劇画・版画・チョーク・紙肌、2026-12-12）。
            child: StyleShapeScope(
              kind: styleShapeKindOf(ref.watch(appUiStyleProvider)),
              child: control,
            ),
          ),
        ),
      ),
    );
  }
}

/// つまみの中に描くチェック。[progress]が0→1で線が描かれていく。
class _CheckPainter extends CustomPainter {
  _CheckPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.02) return;
    final path = Path()
      ..moveTo(size.width * 0.28, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.68)
      ..lineTo(size.width * 0.72, size.height * 0.34);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.progress != progress || old.color != color;
}

/// 行全体のタップで切り替わるスイッチ付きの行（`SwitchListTile`の置き換え）。
class AppSwitchListTile extends ConsumerWidget {
  const AppSwitchListTile({
    super.key,
    required this.value,
    required this.onChanged,
    this.title,
    this.subtitle,
    this.secondary,
    this.contentPadding,
    this.dense,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget? title;
  final Widget? subtitle;
  final Widget? secondary;
  final EdgeInsetsGeometry? contentPadding;
  final bool? dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 劇画は黒いブロックで描く（[SettingsTile]）。黒地の上なので白黒を反転する。
    final gekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    return SettingsTile(
      contentPadding: contentPadding,
      enabled: onChanged != null,
      leading: secondary,
      title: title,
      subtitle: subtitle,
      trailing: AppSwitch(
        value: value,
        onChanged: onChanged,
        onDarkSurface: gekiga,
      ),
      onTap: onChanged == null ? null : () => onChanged!(!value),
    );
  }
}

/// 水が左から満ちる形（右の縁が、小さく波打つ）。
class _WaveClipper extends CustomClipper<Path> {
  _WaveClipper(this.t, this.rising);

  final double t;
  final bool rising;

  @override
  Path getClip(Size size) {
    final edge = size.width * (t * 1.15 - 0.075);
    final path = Path()..moveTo(0, 0);
    path.lineTo(edge, 0);
    const steps = 6;
    final amp = t >= 1 ? 0.0 : 3.0;
    for (var i = 1; i <= steps; i++) {
      final y = size.height * i / steps;
      final dx = math.sin(i * 1.7 + t * 9) * amp;
      path.lineTo(edge + dx, y);
    }
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(_WaveClipper old) => old.t != t;
}
