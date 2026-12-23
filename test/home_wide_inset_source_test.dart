import 'dart:io';

import 'package:daidai/widgets/nav_chip.dart';
import 'package:flutter_test/flutter_test.dart';

/// 広い画面のホームは、縦のチップ列の幅の空けを、層の外側でなく各タブの層の中で取る
/// （2026-12-13）。外側で空けて切り抜くと、切り替えの動く画面や現れる画面の塗りが、
/// チップ列の右端でぱっきり切れて見える。描画の確認はHomeScreenが重く出来ない為、
/// ソースの形で、外側へ戻されないことを守る。
void main() {
  // 外枠（チップの帯の位置・タブの中の余白）は、ログイン中の骨組みと共有する`home_frame.dart`に有る。
  String frame() =>
      File('lib/features/home/home_frame.dart').readAsStringSync();

  test('チップ列の幅の空けは、タブの層の中で取る', () {
    final s = File('lib/features/home/home_screen.dart').readAsStringSync();
    expect(
      frame().contains(
        'const leftInset = kNavChipRailInset - kScreenEdgeInset;',
      ),
      isTrue,
    );
    expect(frame().contains('left: isWide ? leftInset : 0'), isTrue);
    final contentStart = s.indexOf('final content = Padding(');
    expect(contentStart, greaterThan(0));
    final head = s.substring(contentStart, contentStart + 120);
    expect(head.contains('EdgeInsets.zero'), isTrue, reason: '外側の層は空けない');
    expect(
      RegExp(
        r'PaneVisibility\([^)]*?child: HomeTabInsets\(',
        dotAll: true,
      ).hasMatch(s),
      isTrue,
      reason: '空けはタブの内容を包む部品で取る',
    );
  });

  test('外周の余白は、チップ列の左の余白に統合する（2026-12-13）', () {
    final s = frame();
    expect(s.contains('child: EdgeToEdge('), isTrue, reason: 'チップ列は外周の余白の外');
    expect(
      RegExp(
        r'Positioned\(\s*//[^\n]*\n\s*//[^\n]*\n\s*left: kNavChipMargin,\s*top: 0,',
      ).hasMatch(s),
      isTrue,
      reason: '横画面の縦のチップ列は、画面の左端からkNavChipMargin',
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
    // 下の余白は、画面遷移の中（タブの内容を包む`HomeTabInsets`）にあり、層の外には無い。
    expect(layer, contains('HomeTabInsets('));
    final before = s.substring(
      s.indexOf("key: ValueKey('home-tab-\$i')"),
      s.indexOf('child: buildDialogTransition('),
    );
    expect(before, isNot(contains('HomeTabInsets(')));
  });
}
