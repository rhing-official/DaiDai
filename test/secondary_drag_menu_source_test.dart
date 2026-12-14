import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 長押しで押したまま選べるメニューは、右クリックでも、押したまま選べる（2026-12-14）。
/// 長押しのジェスチャーは右ボタンを扱えないので、ポインターを直接見る作りを、
/// ソースの形で確かめる。実際の操作は、実画面で確かめる。
void main() {
  for (final path in [
    'lib/features/chat/chat_screen.dart',
    'lib/features/chat/talks_tab.dart',
  ]) {
    test('$path: 右ボタンの押下・移動・離しを見て、押したまま選べる', () {
      final src = File(path).readAsStringSync();
      expect(src, contains('kSecondaryButton'));
      expect(src, contains('_secondaryHeld'));
      expect(src, contains('onPointerMove: _onPointerMove'));
    });
  }

  test('語らいの行の右クリックは、クリック選択だけの showMenu にしない', () {
    final src = File('lib/features/chat/talks_tab.dart').readAsStringSync();
    final start = src.indexOf('class _ConversationGesturesState');
    final end = src.indexOf('\nclass ', start + 10);
    final body = src.substring(start, end < 0 ? src.length : end);
    expect(body, isNot(contains('showMenu<')));
    expect(body, isNot(contains('onSecondaryTapDown')));
  });

  test('吹き出しの右クリックは、onSecondaryTapDown で開かない', () {
    final src = File('lib/features/chat/chat_screen.dart').readAsStringSync();
    final start = src.indexOf('class _MessageBubbleTapAreaState');
    final end = src.indexOf('\nclass ', start + 10);
    final body = src.substring(start, end < 0 ? src.length : end);
    expect(body, isNot(contains('onSecondaryTapDown')));
  });

  test('押したまま選べるメニューの項目は、指の形のポインターを指定する', () {
    for (final path in [
      'lib/features/chat/chat_screen.dart',
      'lib/features/chat/talks_tab.dart',
      'lib/widgets/press_drag_menu.dart',
      'lib/features/chat/attachment_popup_button.dart',
    ]) {
      final src = File(path).readAsStringSync();
      expect(src, contains('SystemMouseCursors.click'), reason: path);
    }
  });

  test('項目を選んだら、メニューは動きを待たず直ちに閉じる（右クリックの遅れ）', () {
    final chat = File('lib/features/chat/chat_screen.dart').readAsStringSync();
    final start = chat.indexOf('class _MessageBubbleTapAreaState');
    final end = chat.indexOf('\nclass ', start + 10);
    final body = chat.substring(start, end < 0 ? chat.length : end);
    expect(
      RegExp(
        r'_removeOverlay\(immediate: true\);\s*_handleAction',
      ).allMatches(body).length,
      greaterThanOrEqualTo(2),
    );
  });

  test('語らいの行の右クリックは、出したプロフィールカードをメニューを開く時に閉じない', () {
    final src = File('lib/features/chat/talks_tab.dart').readAsStringSync();
    final start = src.indexOf('void _openDragMenu(Offset position)');
    // 冒頭の数行（開く前の後片付け）だけを見る。
    final body = src.substring(start, start + 120);
    expect(src.substring(start, start + 500), contains('showUntilClosed'));
    // 開く前に`_removeOverlay`を呼ぶと、直前に出したカードを直ちに閉じる（2026-12-14）。
    expect(body, contains('_removeMenu();'));
    expect(body, isNot(contains('_removeOverlay();')));
  });
}
