import 'dart:io';

import 'package:daidai/widgets/nav_chip.dart';
import 'package:flutter_test/flutter_test.dart';

/// 広い画面のホームは、縦のチップ列の幅の空けを、層の外側でなく各タブの層の中で取る
/// （2026-12-13）。外側で空けて切り抜くと、切り替えの動く画面や現れる画面の塗りが、
/// チップ列の右端でぱっきり切れて見える。描画の確認はHomeScreenが重く出来ない為、
/// ソースの形で、外側へ戻されないことを守る。
void main() {
  test('チップ列の幅の空けは、タブの層の中で取る', () {
    final s = File('lib/features/home/home_screen.dart').readAsStringSync();
    expect(
      s.contains('const leftInset = kNavChipRailInset - kScreenEdgeInset;'),
      isTrue,
    );
    final contentStart = s.indexOf('final content = Padding(');
    expect(contentStart, greaterThan(0));
    final head = s.substring(contentStart, contentStart + 120);
    expect(head.contains('EdgeInsets.zero'), isTrue, reason: '外側の層は空けない');
    expect(
      RegExp(
        r'PaneVisibility\([^)]*?child: Padding\(\s*padding: EdgeInsets\.only\(\s*left: isWide \? leftInset : 0',
        dotAll: true,
      ).hasMatch(s),
      isTrue,
      reason: '空けはタブの内容を包むPaddingで取る',
    );
  });

  test('外周の余白は、チップ列の左の余白に統合する（2026-12-13）', () {
    final s = File('lib/features/home/home_screen.dart').readAsStringSync();
    expect(s.contains('child: EdgeToEdge('), isTrue, reason: 'チップ列は外周の余白の外');
    expect(
      RegExp(
        r'Positioned\(\s*//[^\n]*\n\s*//[^\n]*\n\s*left: _chipMargin,\s*top: 0,',
      ).hasMatch(s),
      isTrue,
      reason: '横画面の縦のチップ列は、画面の左端から_chipMargin',
    );
    expect(kNavChipRailInset, kNavChipSize + kNavChipMargin * 2);
  });

  test('現れる間の不透明な塗りの上に、背景の粒子を重ねる（2026-12-13）', () {
    final s = File('lib/features/home/home_screen.dart').readAsStringSync();
    expect(
      RegExp(
        r'color: appearing && i == appearingTab[^;]*?\? Theme\.of\(context\)\.opaqueScaffoldBackground[^;]*?BackgroundParticlesOverlay\(\)',
        dotAll: true,
      ).hasMatch(s),
      isTrue,
      reason: '不透明な塗りが粒子を隠す。同じ粒子を、塗りの上に重ねる',
    );
  });

  test('縦画面も、層は帯の下まで広げ、下の余白は内容の側で取る（走りが帯の背面を通る、2026-12-13）', () {
    final s = File('lib/features/home/home_screen.dart').readAsStringSync();
    final layer = s.substring(
      s.indexOf('child: buildDialogTransition('),
      s.indexOf('fitContent: false'),
    );
    // 下の余白（bottomInset）は、画面遷移の中（タブの内容を包む側）にあり、層の外には無い。
    expect(layer, contains('bottomInset'));
    final before = s.substring(
      s.indexOf("key: ValueKey('home-tab-\$i')"),
      s.indexOf('child: buildDialogTransition('),
    );
    expect(before, isNot(contains('bottomInset')));
  });
}
