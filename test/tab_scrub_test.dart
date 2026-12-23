import 'dart:io';

import 'package:daidai/utils/tab_scrub.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('scrubLayers', () {
    test('整数の位置は、その番号が下の層で、現れる層は進み具合0', () {
      final l = scrubLayers(2, 5)!;
      expect(l.lo, 2);
      expect(l.hi, 3);
      expect(l.progress, 0);
    });

    test('小数の位置は、次の番号が、小数部だけ現れる', () {
      final l = scrubLayers(1.25, 5)!;
      expect(l.lo, 1);
      expect(l.hi, 2);
      expect(l.progress, closeTo(0.25, 1e-9));
    });

    test('組が切り替わる所で、進み具合は1から0へ連続する（区切りの再生し直しが無い）', () {
      final before = scrubLayers(1.9999, 5)!;
      final after = scrubLayers(2.0001, 5)!;
      expect(before.hi, 2);
      expect(before.progress, closeTo(1, 1e-3));
      expect(after.lo, 2);
      expect(after.progress, closeTo(0, 1e-3));
    });

    test('最後の位置では、現れる層が無い', () {
      final l = scrubLayers(4, 5)!;
      expect(l.lo, 4);
      expect(l.hi, isNull);
    });

    test('範囲外は端へ寄せる', () {
      expect(scrubLayers(-3, 5)!.lo, 0);
      expect(scrubLayers(-3, 5)!.progress, 0);
      expect(scrubLayers(99, 5)!.lo, 4);
      expect(scrubLayers(99, 5)!.hi, isNull);
    });

    test('タブが無ければnull', () {
      expect(scrubLayers(0, 0), isNull);
    });
  });

  group('scrubTarget', () {
    test('最も近い整数へ寄せる', () {
      expect(scrubTarget(1.4, 5), 1);
      expect(scrubTarget(1.6, 5), 2);
    });

    test('はじいた向きの隣へ進む', () {
      expect(scrubTarget(1.2, 5, velocity: 2), 2);
      expect(scrubTarget(1.8, 5, velocity: -2), 1);
    });

    test('両端の外へは出ない', () {
      expect(scrubTarget(-1, 5), 0);
      expect(scrubTarget(9, 5), 4);
    });
  });

  test('ホームは、なぞり・横スワイプで画面遷移を再生し直さず、指から位置を決める', () {
    final src = File('lib/features/home/home_screen.dart').readAsStringSync();
    // なぞりの更新は、指に追従する。チップごとの切り替え（再生し直し）を呼ぶのは、選択の動き
    // 「衝撃」の時だけ（`replayPerChip`、2026-12-23）。
    final update = src.substring(
      src.indexOf('void _handleSwipeUpdate('),
      src.indexOf('/// `_selectedIndex`（`IndexedStack`用'),
    );
    expect('_switchTab('.allMatches(update), hasLength(1));
    expect(update, contains('replayPerChip ? _switchTab(next)'));
    expect(update, contains('_setScrub('));
    // 横スワイプも、画面遷移を使う時に、量を数えるだけにせず、追従する。
    final delta = src.substring(
      src.indexOf('void _onDragDelta('),
      src.indexOf('double _dragVirtual'),
    );
    expect(delta, contains('_setScrub('));
    // 横画面（縦のチップ列）は、画面を上下にずらす。
    expect(src, contains('Offset(0, posOf(i) - current)'));
    // 離したら、最も近いタブへ寄せて確定する。
    expect(src, contains('_settleScrubTo('));
  });

  group('tabSwitchPeels', () {
    test('番号が減る向きは、今の画面がめくれる。増える向きは、行き先が重なる', () {
      expect(tabSwitchPeels(fromPos: 2, toPos: 1), isTrue);
      expect(tabSwitchPeels(fromPos: 4, toPos: 0), isTrue);
      expect(tabSwitchPeels(fromPos: 1, toPos: 2), isFalse);
      expect(tabSwitchPeels(fromPos: 0, toPos: 3), isFalse);
    });

    test('並びに無いタブが絡む時は、重ねて現す', () {
      expect(tabSwitchPeels(fromPos: -1, toPos: 0), isFalse);
      expect(tabSwitchPeels(fromPos: 2, toPos: -1), isFalse);
    });

    test('指に追従する切り替えと同じ向き（大きいほうが上の層）', () {
      // 3から2へなぞる間、上の層は3（今の画面）で、退く。
      final l = scrubLayers(2.5, 5)!;
      expect(l.hi, 3);
      expect(tabSwitchPeels(fromPos: 3, toPos: 2), isTrue);
    });

    test('ホームは、今の画面が退く時、今の画面を上にして、逆再生で動かす', () {
      final src = File('lib/features/home/home_screen.dart').readAsStringSync();
      expect(src, contains('tabSwitchPeels('));
      expect(src, contains('ReverseAnimation(_slide)'));
      expect(src, contains('peeling ? from : _selectedIndex'));
    });
  });
}
