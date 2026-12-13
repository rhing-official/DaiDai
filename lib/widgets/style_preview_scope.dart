import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_ui_style.dart';
import '../providers/app_ui_style_provider.dart';
import '../theme/slant/slant_theme.dart';
import '../theme/style_shapes.dart';

class _FixedStyleNotifier extends AppUiStyleNotifier {
  _FixedStyleNotifier(this._style);

  final AppUiStyle _style;

  @override
  AppUiStyle build() => _style;
}

/// [child]を、[style]自身の見た目で描く（2026-12-12、ユーザー指示）。
///
/// 設定>スタイルの一覧や、見本のように、「選ぶ前に、そのスタイルの見た目を見せる」部品用。
/// 共有の部品は、今のスタイルを、`appUiStyleProvider`と`isSlantTheme(context)`から読む。
/// ラジオも、形と色を今のスタイルから決める。その為、今のスタイルが何であっても、他のスタイルの
/// 行まで、今のスタイルの形に引きずられていた。ここで、スタイルの値を、[style]に固定する。
/// 斜陽の目印も、[style]が斜陽の時だけ付け、他のスタイルでは外す（2026-12-12、ユーザー指示。
/// 各スタイルのラジオは、そのスタイル毎の形で固定して表示する）。
class StylePreviewScope extends StatelessWidget {
  const StylePreviewScope({
    super.key,
    required this.style,
    required this.child,
  });

  final AppUiStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final slant = style == AppUiStyle.slant;
    // 斜陽は、黒い地に白い縁・文字で描く。今のスタイルが他（明るい地）の時、そのテーマの色のままだと、
    // 白い縁も箱も文字も地に溶けて見えない（2026-12-13、ユーザー報告）。斜陽自身の配色を当てる。
    // 今のスタイルが斜陽なら、既に斜陽の配色なので、そのまま使う。
    final theme = slant && base.extension<SlantThemeMarker>() == null
        ? _slantPreviewTheme(base)
        : base;
    return ProviderScope(
      overrides: [
        appUiStyleProvider.overrideWith(() => _FixedStyleNotifier(style)),
      ],
      child: Theme(
        data: theme.copyWith(
          extensions: [
            for (final e in theme.extensions.values)
              if (e is! SlantThemeMarker) e,
            if (slant) const SlantThemeMarker(),
          ],
        ),
        child: StyleShapeScope(kind: styleShapeKindOf(style), child: child),
      ),
    );
  }
}

// 斜陽の見本のテーマ。アクセントと書体ごとに作り直すと重いので、直近の1つを覚える。
ThemeData? _slantPreview;
({Color accent, String? font})? _slantPreviewKey;

ThemeData _slantPreviewTheme(ThemeData base) {
  final key = (
    accent: base.colorScheme.primary,
    font: base.textTheme.bodyMedium?.fontFamily,
  );
  if (_slantPreview == null || _slantPreviewKey != key) {
    _slantPreview = SlantTheme.build(key.accent, key.font);
    _slantPreviewKey = key;
  }
  return _slantPreview!;
}
