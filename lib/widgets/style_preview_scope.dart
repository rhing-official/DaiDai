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
/// 今のスタイルが斜陽の時、共有の部品（`appBoxDecoration`・`appShape`など）は、
/// `isSlantTheme(context)`を見て、全ての箱を平行四辺形にする。その為、版画・ガラス・フラットの
/// 見本まで、斜めに描かれていた。ここで、斜陽の目印を外し、スタイルの値も固定する。
///
/// [style]が斜陽の時は、何も変えない。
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
    // 今のスタイルが形を持つ時（劇画など）も、見本は、そのスタイル自身の形で描く（2026-12-12）。
    final shaped = StyleShapeScope(kind: styleShapeKindOf(style), child: child);
    if (style == AppUiStyle.slant || !isSlantTheme(context)) return shaped;
    final theme = Theme.of(context);
    return ProviderScope(
      overrides: [
        appUiStyleProvider.overrideWith(() => _FixedStyleNotifier(style)),
      ],
      child: Theme(
        data: theme.copyWith(
          extensions: [
            for (final e in theme.extensions.values)
              if (e is! SlantThemeMarker) e,
          ],
        ),
        child: shaped,
      ),
    );
  }
}
