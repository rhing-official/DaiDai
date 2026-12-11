import 'dart:ui';

import 'package:daidai/features/yokocho/yokocho_webview_tab.dart';
import 'package:daidai/utils/yokocho.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Webの横丁タブは、幅が1024以下の画面だけ出す', () {
    expect(yokochoTabAvailableOnWeb(const Size(390, 844)), isTrue);
    expect(yokochoTabAvailableOnWeb(const Size(1024, 768)), isTrue);
    expect(yokochoTabAvailableOnWeb(const Size(768, 1024)), isTrue);
    expect(yokochoTabAvailableOnWeb(const Size(1440, 900)), isFalse);
    expect(yokochoTabAvailableOnWeb(const Size(1025, 600)), isFalse);
  });

  test('ぺったん／意匠の切り替えは、kindが変わる置き換えだけ、一覧を滑らせる', () {
    final js = yokochoTransitionScript();
    // kindが変わる置き換えだけが、切り替えの動きを呼ぶ。他の置き換えは、これまでどおり動かさない。
    expect(js, contains('animateKind('));
    expect(js, contains('e.navigationType==="replace"'));
    expect(js, contains('from!==to'));
    // 向きは、意匠へなら右から、ぺったんへなら左から。
    expect(js, contains('to==="design"?"forward":"back"'));
    // 設定の画面遷移（描きの塗り広げ）には従わず、transformだけで動かす。
    final animateKind = js.substring(
      js.indexOf('function animateKind('),
      js.indexOf('function kindOf('),
    );
    expect(animateKind, contains('translateX('));
    expect(animateKind, isNot(contains('clipPath')));
    expect(animateKind, isNot(contains('cfg.style')));
  });

  test('切り替えの動きは、待たずに始め、差し込みの入れ直しで消えない', () {
    final js = yokochoTransitionScript();
    final animateKind = js.substring(
      js.indexOf('function animateKind('),
      js.indexOf('function kindOf('),
    );
    // 待つと、その間に新しい内容が滑らずに見える（一括カート追加のボタンが一瞬出た、2026-12-11）。
    // 待機を持たなければ、`__daidaiTransOff`の`clearTimeout`でも、動きは消えない。
    expect(animateKind, isNot(contains('setTimeout')));
    expect(animateKind, contains('queueMicrotask(run)'));
    // 入れ直しを跨いで、同じ要素を二重に動かさない印を、windowに持つ。
    expect(animateKind, contains('window.__daidaiKindDone'));
    // 切り替えを受ける所も、待たずに呼ぶ。
    final onNavigate = js.substring(js.indexOf('function onNavigate('));
    expect(
      onNavigate.substring(0, onNavigate.indexOf('var d="forward"')),
      isNot(contains('setTimeout')),
    );
  });

  test('横スワイプは、2枚のページと隣のタブを、指に付けて動かす', () {
    final js = yokochoSwipeScript();
    // 引き始めに、今の内容の写しを作り、実物を切り替える。切り替えの動きは、この1回だけ止める。
    expect(js, contains('daidai-kind-ghost'));
    expect(js, contains('cloneNode(true)'));
    expect(js, contains('window.__daidaiKindSkip=true'));
    // 動かす前に画面の幅を測って持つ（要素を外へ出すと、`innerWidth`が広がる）。
    expect(js, contains('w:window.innerWidth'));
    // 隠れた要素には、動きを残さない。
    expect(js, contains('n.hidden?""'));
    // 隣のタブへ向かう時は、合図だけを送る。指の動きは、Dartが画面座標で拾う。
    expect(js, contains('tab("tabdrag")'));
    expect(js, isNot(contains('tab("prev")')));
    expect(js, isNot(contains('tab("next")')));
    // 切り替えの`replaceState`で差し込みを入れ直されても、引いている最中の見張りを残す。
    expect(js, contains('window.__daidaiSwipeVer===V'));
    expect(js, isNot(contains('__VER__')));
    expect(js, isNot(contains('__TOPKEYS__')));
    // 切り替えの動きは、スワイプ中の切り替えでは動かさない。
    expect(yokochoTransitionScript(), contains('window.__daidaiKindSkip'));
  });

  test('切り替えの動きは、入れ物を横に切り取り、右上のバーを動かさない', () {
    final swipe = yokochoSwipeScript();
    final trans = yokochoTransitionScript();
    // 外へ出した分で、ページの幅が広がると、右上のバーが、右の外へずれる（2026-12-11）。
    expect(swipe, contains('box.style.overflowX="clip"'));
    expect(swipe, isNot(contains('root.style.overflowX')));
    final animateKind = trans.substring(
      trans.indexOf('function animateKind('),
      trans.indexOf('function kindOf('),
    );
    expect(animateKind, contains('box.style.overflowX="clip"'));
    expect(animateKind, isNot(contains('root.style.overflowX')));
  });

  test('スイッチは、表示している面積が大きい側をオンにする', () {
    final swipe = yokochoSwipeScript();
    // 引いた量が、画面の半分を越えたかで、見た目の側を決める。サイトの状態とは別の層。
    expect(swipe, contains('Math.abs(x)>w/2?g.newKind:g.oldKind'));
    expect(swipe, contains('data-daidai-kind'));
    // 引き始めは、今の側のまま。離した後は、確定なら新しい側、戻すなら今の側。
    expect(swipe, contains('showKind(oldKind)'));
    expect(swipe, contains('showKind(commit?d.newKind:d.oldKind)'));
    // 上書きは、インラインの値（つまみのバネ）に勝つ`!important`のCSS。
    expect(
      yokochoInjectedCss(),
      contains(
        'button[role="switch"][data-daidai-kind="design"]>span[aria-hidden]{transform:translateX(100%)!important}',
      ),
    );
  });

  test('一括カート追加のボタンは、件数が未確定の間、見せない', () {
    // 購入済みかをサーバーへ聞く間、仮の件数のボタンが一瞬見え、確定すると消えた。
    expect(
      yokochoInjectedCss(),
      contains(
        '[role="status"] button[aria-busy="true"]{visibility:hidden!important}',
      ),
    );
  });

  test('ページ内のスクロールバーを描かない', () {
    final css = yokochoInjectedCss();
    expect(css, contains('*{scrollbar-width:none}'));
    expect(css, contains('*::-webkit-scrollbar{display:none}'));
  });
}
