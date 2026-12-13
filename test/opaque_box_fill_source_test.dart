import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// ガラス以外の箱の塗りが、背景の層（粒子）や下の文字を透かさないことを守る走査（2026-12-13）。
/// ガラスの半透明、アクセントカラーの半透明、スクリム、選択の滲みは、意図した仕様なので対象外。
void main() {
  test('プロフィールの空き枠と文字数バッジの塗りは不透明', () {
    final profile = File(
      'lib/features/profile/profile_tab.dart',
    ).readAsStringSync();
    expect(
      profile.contains(
        'color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),',
      ),
      isFalse,
    );
    final note = File(
      'lib/features/note/note_pane_view.dart',
    ).readAsStringSync();
    expect(
      note.contains('color: widget.background.withValues(alpha: 0.85),'),
      isFalse,
    );
  });
}
