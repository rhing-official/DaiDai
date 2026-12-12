import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/motion.dart';
import '../../models/app_ui_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../gekiga/settings_tile.dart';
import '../flicker_motion.dart';
import '../../theme/style_shapes.dart';
import 'toggle_style.dart';
import '../../theme/slant/slant_theme.dart';

/// 弾むチェックボックス（2026-11-05、Material標準の`Checkbox`の置き換え）。枠が塗りに
/// 変わり、チェックが描かれ、ポンと弾む。アニメーションの設定がオフでも動く（選択の動きの扱い）。
class AppCheckbox extends ConsumerStatefulWidget {
  const AppCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.onDarkSurface = false,
    this.foreground,
    this.background,
  });

  final bool value;
  final ValueChanged<bool?>? onChanged;

  /// 劇画の黒いタイルの上に置く時、白黒を反転する。
  final bool onDarkSurface;

  /// 反転配色のポップアップ（文字色[foreground]・地の色[background]）で使う時に渡す。
  /// 渡すと、スタイルの色の代わりにこの2色で描く。
  final Color? foreground;
  final Color? background;

  @override
  ConsumerState<AppCheckbox> createState() => _AppCheckboxState();
}

class _AppCheckboxState extends ConsumerState<AppCheckbox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    value: widget.value ? 1 : 0,
    animationBehavior: AnimationBehavior.preserve,
  );
  bool _focused = false;

  bool get _enabled => widget.onChanged != null;

  @override
  void didUpdateWidget(AppCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    final target = widget.value ? 1.0 : 0.0;
    _c.animateTo(target, duration: toggleDurationFor(ref, springDuration));
  }

  void _toggle() {
    if (!_enabled) return;
    HapticFeedback.selectionClick();
    widget.onChanged!(!widget.value);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.foreground;
    final bg = widget.background;
    final colors = (fg != null && bg != null)
        ? ToggleColors(
            onFill: fg,
            offFill: Colors.transparent,
            onThumb: bg,
            offThumb: fg,
            border: fg.withValues(alpha: 0.7),
            borderWidth: 1.5,
            check: fg,
          )
        : ToggleColors.of(context, ref, onDark: widget.onDarkSurface);
    final scheme = Theme.of(context).colorScheme;
    // チェックの色: 設定の「アクセント上のフォントカラー」（`onPrimary`）を使う（2026-12-12、ユーザー
    // 指示）。以前は、塗りとの明暗の比で、白か黒を選んでいた。呼び出し側が色を渡した時と、劇画
    // （白い塗りに黒い印）は、そのまま。
    final checkColor =
        (fg != null && bg != null) ||
            ref.watch(appUiStyleProvider) == AppUiStyle.gekiga
        ? (colors.checkOnFill ?? colors.onThumb)
        : scheme.onPrimary;
    final box = AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        // 弾み: 0→1の途中で少し大きくなってから戻る。
        final bump = 1 + 0.18 * math.sin(math.pi * t);
        final fill = Color.lerp(Colors.transparent, colors.onFill, t);
        final radius = BorderRadius.circular(6);
        final border = Border.all(
          color: _focused
              ? scheme.onSurface
              : Color.lerp(colors.border, colors.onFill, t)!,
          width: _focused ? 2 : colors.borderWidth,
        );
        return Transform.scale(
          scale: bump,
          // 揺らぎ: チェックを入れた間、箱の縁に欠片が明滅する。
          child: FlickerOverlay(
            selected: widget.value,
            shape: appRoundShape(context, radius),
            child: Container(
              width: 22,
              height: 22,
              decoration: colors.recessed
                  ? appKinariInset(
                      context,
                      color: fill,
                      borderRadius: radius,
                      border: border,
                    )
                  : appBoxDecoration(
                      context,
                      color: fill,
                      borderRadius: radius,
                      border: border,
                      keepSmallEdge: true,
                    ),
              child: CustomPaint(
                painter: _CheckPainter(
                  progress: Curves.easeOut.transform(t),
                  color: checkColor,
                ),
              ),
            ),
          ),
        );
      },
    );
    return Semantics(
      checked: widget.value,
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
          onTap: _toggle,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Opacity(
              opacity: _enabled ? 1 : 0.4,
              // 独特の形（劇画・版画・チョーク・紙肌、2026-12-12）。
              child: StyleShapeScope(
                kind: styleShapeKindOf(ref.watch(appUiStyleProvider)),
                child: box,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.02) return;
    final path = Path()
      ..moveTo(size.width * 0.24, size.height * 0.52)
      ..lineTo(size.width * 0.43, size.height * 0.71)
      ..lineTo(size.width * 0.76, size.height * 0.30);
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

/// 行全体のタップで切り替わるチェックボックス付きの行（`CheckboxListTile`の置き換え）。
class AppCheckboxListTile extends ConsumerWidget {
  const AppCheckboxListTile({
    super.key,
    required this.value,
    required this.onChanged,
    this.title,
    this.subtitle,
    this.secondary,
    this.contentPadding,
    this.dense,
    this.controlAffinity = ListTileControlAffinity.platform,
  });

  final bool? value;
  final ValueChanged<bool?>? onChanged;
  final Widget? title;
  final Widget? subtitle;
  final Widget? secondary;
  final EdgeInsetsGeometry? contentPadding;
  final bool? dense;
  final ListTileControlAffinity controlAffinity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checked = value ?? false;
    final gekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    final control = AppCheckbox(
      value: checked,
      onChanged: onChanged,
      onDarkSurface: gekiga,
    );
    final leading = controlAffinity == ListTileControlAffinity.leading;
    return SettingsTile(
      contentPadding: contentPadding,
      enabled: onChanged != null,
      leading: leading ? control : secondary,
      title: title,
      subtitle: subtitle,
      trailing: leading ? secondary : control,
      onTap: onChanged == null ? null : () => onChanged!(!checked),
    );
  }
}
