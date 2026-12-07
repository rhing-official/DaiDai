import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/kinari_surface.dart';
import '../theme/kinari/kinari_theme.dart';
import '../theme/chalk/chalk_theme.dart';
import '../widgets/chalk_banner.dart';
import '../theme/gekiga/gekiga_theme.dart';
import '../widgets/accent_banner.dart';

/// 現在画面に浮いている通知バナー（あれば1件のみ）。新しいバナーを表示する
/// 際・[dismissAutoDismissBanner]呼び出し時に即座に取り除く。
OverlayEntry? _activeEntry;

/// 現在表示中の通知バナーを閉じる。バナーの[showAutoDismissBanner]の
/// [actions]に独自ボタンを渡し、そのボタン自身でバナーを閉じたい場合に呼ぶ
/// （例: 「再送」ボタンが自分の処理を始める前にバナーを閉じる）。
void dismissAutoDismissBanner() {
  _activeEntry?.remove();
  _activeEntry = null;
}

/// バナーの種類。失敗・案内は常に出し、成功のお知らせは設定で消せる。
enum BannerKind { failure, success }

/// 成功のお知らせを出すか（設定>通知、`successBannerEnabledProvider`が写す）。
bool successBannersEnabled = true;

/// 通知用途のSnackBarに代わり、画面上部にコンテンツの上へ浮かぶ形で表示して自動的に消える
/// バナーを表示する共通ヘルパー（2026-08-12、`Overlay`を使う浮遊カード）。
///
/// 表示する時間は、ボタン付きが5秒、失敗が4秒、成功が2秒。上へ払うと直ぐ消える
/// （2026-12-07）。消す予定は、バナー自身が持つ。呼び出し元の画面が閉じても消える。
/// 以前は呼び出し元が持つ`Timer`で消しており、画面を閉じる時に取り消されて、バナーが
/// 残り続けた。戻り値の`Timer`は、呼び出し元の形を保つ為だけのもので、取り消しても何も
/// 起きない。
///
/// [actions]を省略すると、閉じるボタンは出さない（2026-08-14）。
Timer showAutoDismissBanner(
  BuildContext context, {
  required String message,
  List<Widget>? actions,
  Timer? previousTimer,
  Duration? duration,
  BannerKind kind = BannerKind.failure,
}) => showAutoDismissBannerIn(
  Overlay.of(context),
  message: message,
  actions: actions,
  previousTimer: previousTimer,
  duration: duration,
  kind: kind,
);

/// [showAutoDismissBanner]の、`Overlay`を直接渡す版（2026-11-11）。画面が閉じた後や
/// 非同期処理の後に出す時は、`BuildContext`が使えなくなっている為、閉じる前に取っておいた
/// `Overlay.maybeOf(context)`を渡す。
Timer showAutoDismissBannerIn(
  OverlayState overlay, {
  required String message,
  List<Widget>? actions,
  Timer? previousTimer,
  Duration? duration,
  BannerKind kind = BannerKind.failure,
}) {
  final handle = Timer(Duration.zero, () {});
  if (kind == BannerKind.success && !successBannersEnabled) return handle;
  dismissAutoDismissBanner();

  late final OverlayEntry entry;
  void dismiss() {
    // 別のバナーに置き換わった後は、既に取り除かれている。
    if (!identical(_activeEntry, entry)) return;
    entry.remove();
    _activeEntry = null;
  }

  final shownFor =
      duration ??
      Duration(
        seconds: (actions?.isNotEmpty ?? false)
            ? 5
            : (kind == BannerKind.success ? 2 : 4),
      );
  entry = OverlayEntry(
    builder: (context) => _FloatingBanner(
      message: message,
      actions: actions ?? const [],
      duration: shownFor,
      onDismiss: dismiss,
    ),
  );
  _activeEntry = entry;
  overlay.insert(entry);
  return handle;
}

/// バナーに出す文から、文末の句点・ピリオドを取り除く（2026-11-25、ユーザー指示）。
/// 文の途中にある句点（複数の文）は残す。「…」「...」のような省略の点は残す。
String stripBannerTrailingPeriod(String message) {
  var text = message.trimRight();
  if (text.endsWith('...') || text.endsWith('…')) return text;
  while (text.endsWith('。') || text.endsWith('．') || text.endsWith('.')) {
    text = text.substring(0, text.length - 1).trimRight();
  }
  return text;
}

/// 中央揃え・テキスト量に応じた可変幅のピル状カード（2026-08-14、画面幅
/// いっぱいに伸びる横長バーから変更）。
class _FloatingBanner extends StatefulWidget {
  const _FloatingBanner({
    required this.message,
    required this.actions,
    required this.duration,
    required this.onDismiss,
  });

  final String message;
  final List<Widget> actions;
  final Duration duration;
  final VoidCallback onDismiss;

  @override
  State<_FloatingBanner> createState() => _FloatingBannerState();
}

class _FloatingBannerState extends State<_FloatingBanner> {
  late final Timer _timer = Timer(widget.duration, widget.onDismiss);
  final _dismissKey = UniqueKey();

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final actions = widget.actions;
    final colorScheme = Theme.of(context).colorScheme;
    // 劇画はアクセントカラーを持たず、チョークは線だけに付ける（2026-12-07）。
    final accent = !isGekigaTheme(context) && !isChalkTheme(context);
    final foreground = accent ? colorScheme.onPrimary : colorScheme.onSurface;
    final body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              stripBannerTrailingPeriod(message),
              textAlign: TextAlign.center,
              style: TextStyle(color: foreground),
            ),
          ),
          ...actions,
        ],
      ),
    );
    // チョーク: 黒板の地の色で塗り（下の内容が透けて読めなくならないように）、チョークの線で囲む。
    // 影は使わない。
    final card = isChalkTheme(context)
        ? ChalkBannerFrame(
            color: colorScheme.surface,
            margin: EdgeInsets.zero,
            child: body,
          )
        : Material(
            color: accent
                ? colorScheme.primary
                : colorScheme.surfaceContainerHigh,
            elevation: isKinariTheme(context) ? 0 : 6,
            shape: isKinariTheme(context)
                ? KinariInsetBorder(borderRadius: BorderRadius.circular(12))
                : RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
            child: accent
                ? Builder(builder: (inner) => accentBannerContent(inner, body))
                : body,
          );
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Center(
            child: Dismissible(
              key: _dismissKey,
              direction: DismissDirection.up,
              onDismissed: (_) => widget.onDismiss(),
              child: card,
            ),
          ),
        ),
      ),
    );
  }
}
