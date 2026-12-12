import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// 選択の動きの実演は、入れ子の`ProviderScope`で、動きを読む値を全て差し替える（2026-12-12）。
// 差し替えていない派生の値は、親（設定の値）から読まれ、設定が「衝撃」だと、全ての実演が衝撃で
// 動いてしまう。派生の値を足したのに、実演へ足し忘れるのを、ソースの走査で検出する。
void main() {
  test('選択の動きから導く値は、全て実演で差し替えている', () {
    final provider = File(
      'lib/providers/selection_motion_provider.dart',
    ).readAsStringSync();
    final demo = File(
      'lib/widgets/selection_motion_demo.dart',
    ).readAsStringSync();
    // 動きを元にする派生の値（設定そのものと、起動時の初期値は除く）。
    final derived = RegExp(
      r'^final (\w+) = Provider<bool>',
      multiLine: true,
    ).allMatches(provider).map((m) => m.group(1)!).toList();
    expect(derived, isNotEmpty);
    for (final name in derived) {
      expect(
        demo.contains('$name.override'),
        isTrue,
        reason: '$name を、選択の動きの実演（selection_motion_demo.dart）で差し替えていない',
      );
    }
  });
}
