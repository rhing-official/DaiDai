import '../../theme/backdrop_base.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter/gestures.dart' show GestureBinding;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../models/app_user.dart';
import '../../models/nav_chip_layout.dart';
import '../../providers/accent_color_provider.dart';
import '../../providers/appearance_colors_provider.dart';
import '../../providers/background_particles_provider.dart';
import '../../providers/home_shell_providers.dart';
import '../../providers/nav_chip_layout_provider.dart';
import '../../providers/slide_transition_style_provider.dart';
import '../../providers/theme_pack_provider.dart';
import '../../router/back_stack.dart';
import '../../services/app_functions.dart';
import '../../utils/yokocho.dart';
import '../../widgets/nav_chip.dart';
import '../../widgets/vertical_edge_fade.dart';
import 'yokocho_iframe.dart';
import 'yokocho_loading_swipe.dart';
import 'yokocho_tab_drag_relay.dart';
import 'yokocho_skeleton.dart';

/// 横丁に写す、アプリの背景色（2026-11-29）。チョークと、背景画像を持つ意匠は、画面の塗り
/// （`scaffoldBackgroundColor`）を透明にして、本当の背景を、最下層に`colorScheme.surface`の
/// 塗りとして敷く（`main.dart`）。透明のRGBは黒なので、そのまま写すと横丁が黒くなる。
/// 透明な時は`surface`を使う。
@visibleForTesting
Color yokochoBackgroundColor(ThemeData theme) {
  final c = theme.opaqueScaffoldBackground;
  return c.a < 1 ? theme.colorScheme.surface : c;
}

/// [yokochoBackgroundColor]を、横丁のURLへ渡す`RRGGBB`にする（2026-12-02）。
@visibleForTesting
String yokochoBackgroundHex(ThemeData theme) {
  final c = yokochoBackgroundColor(theme);
  int ch(double v) => (v * 255).round().clamp(0, 255);
  String two(double v) => ch(v).toRadixString(16).padLeft(2, '0');
  return '${two(c.r)}${two(c.g)}${two(c.b)}';
}

/// アプリのアクセントカラーを、横丁のURLへ渡す`RRGGBB`にする（2026-12-06）。透明度は捨てる。
/// 横丁は、この色で、青い部分を置き換える。
@visibleForTesting
String yokochoAccentHex(Color c) {
  int ch(double v) => (v * 255).round().clamp(0, 255);
  String two(double v) => ch(v).toRadixString(16).padLeft(2, '0');
  return '${two(c.r)}${two(c.g)}${two(c.b)}';
}

/// 利用者が選んだ「アクセント上の文字色」を、横丁のURLへ渡す`RRGGBB`にする（2026-12-10）。今の外観の
/// 適用中の色だけを渡す。選んでいなければnullで、横丁は、黒と白のうち塗りとの対比が大きい方を使う。
String? yokochoOnAccentHex(Color? c) => c == null ? null : yokochoAccentHex(c);

/// 今の外観で、利用者が選んだ「アクセント上の文字色」。選んでいなければnull。
Color? _appliedOnAccent(WidgetRef ref, {bool watch = true}) {
  if (!watch) {
    final slot = ref.read(currentAppearanceSlotProvider);
    return ref
        .read(appearanceColorsProvider)[slot]?[AppearanceColorKind.onAccent]
        ?.applied;
  }
  final slot = ref.watch(currentAppearanceSlotProvider);
  return ref.watch(
    appearanceColorsProvider.select(
      (s) => s[slot]?[AppearanceColorKind.onAccent]?.applied,
    ),
  );
}

/// 差し込みJSが、横丁のトップと認めるクエリのキー（JSの配列、2026-12-06）。Dartの
/// `isYokochoTopUri`と同じ集合（[kYokochoAppQueryKeys]）から作り、食い違わないようにする。
@visibleForTesting
String yokochoTopQueryKeysJs() => jsonEncode(kYokochoAppQueryKeys.toList());

/// アプリが横丁を開く時に、URLへ付けるクエリ。キーを足す時は、[kYokochoAppQueryKeys]にも足す。
/// 漏れると、トップの一覧と判定されず、横スワイプが働かなくなる。漏れはテストで検出する。
@visibleForTesting
Map<String, String> yokochoEmbedQuery({
  required String platform,
  required bool dark,
  required String bg,
  required String accent,
  String? onAccent,
}) => {
  'embed': '1',
  'platform': platform,
  'theme': dark ? 'dark' : 'light',
  'bg': bg,
  'accent': accent,
  'onaccent': ?onAccent,
};

/// 横丁の面は、下のチップの帯の裏まで広げる（2026-12-08）。ページの末尾がチップに隠れない
/// よう、ページの中で下に取る余白。横表示の広い画面では帯が左にあるので0。
@visibleForTesting
double yokochoBottomInset(double screenWidth) =>
    screenWidth >= kNavChipWideBreakpoint
    ? 0
    : kNavChipSize + kNavChipMargin * 2;

/// テスト用。WebViewへ差し込む、横丁の見た目のCSS。右上のバー（お気に入り・カート・アカウント）を
/// 埋め込みでも出す規則が入っていることを、テストで守る（2026-12-06）。
@visibleForTesting
String yokochoInjectedCssForTest() => _YokochoWebViewTabState._injectedCss;

/// ホームの「横丁」タブ（2026-11-28）。Android・iOSでは、横丁のWeb（HomePage）を
/// WebViewでそのまま開く。見た目・機能は横丁と同じで、横丁を直せばアプリの更新無しで反映される。
/// Web版のアプリはWebViewが使えないので、このタブは出さない。
///
/// 横丁とアプリはログイン状態を共有しない。開く時にCloud Functions `createWebSignInToken`で
/// 使い捨てのカスタムトークンを受け取り、URLのハッシュで渡して、横丁側が同じアカウントで入る。
/// ヘッダー等を隠す`embed=1`と、有料の価格・購入の導線を隠す処理は、横丁側が受け持つ。
class YokochoTab extends ConsumerWidget {
  const YokochoTab({required this.currentUser, super.key});

  final AppUser currentUser;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 横丁では、意匠の取得とアンインストールが出来る。離れた時に、適用中の意匠と
    // 設定の一覧を確かめ直す（2026-12-25）。
    ref.listen<int>(homeSelectedTabProvider, (previous, next) async {
      final yokocho = HomeTabId.yokocho.index;
      if (previous != yokocho || next == yokocho) return;
      // 確認の途中でこのタブが消えても使えるように、先に取り出す。
      final container = ProviderScope.containerOf(context, listen: false);
      await container.read(themePackProvider.notifier).verify();
      container.invalidate(themePackListProvider);
    });
    // Web版はWebViewが使えない為、iframeで開く（2026-12-02）。
    if (kIsWeb) return _YokochoIframeTab(currentUser: currentUser);
    return _YokochoWebViewTab(currentUser: currentUser);
  }
}

/// 横丁へ差し込むCSS（テストから文面を確かめる用）。
@visibleForTesting
String yokochoInjectedCss() => _YokochoWebViewTabState._injectedCss;

/// 横丁へ差し込む横スワイプのJS（テストから文面を確かめる用）。
@visibleForTesting
String yokochoSwipeScript() => _YokochoWebViewTabState._swipeScript();

/// 横丁へ差し込む画面遷移のJS（テストから文面を確かめる用）。
@visibleForTesting
String yokochoTransitionScript() => _YokochoWebViewTabState._transitionJs;

/// Web版（狭い画面だけ、[yokochoTabAvailable]）の横丁タブ。横丁をiframeで開く。横丁とは
/// ドメインが違い、中へCSS・JSを差し込めない為、背景色の同期・左上の「daidai横丁」・
/// 右上バーの位置・横スワイプ・画面遷移の動きは、アプリ（WebView）と違って効かない。
/// `embed`・`platform`・`theme`とログイン用のトークンだけを渡す。
class _YokochoIframeTab extends ConsumerStatefulWidget {
  const _YokochoIframeTab({required this.currentUser});

  final AppUser currentUser;

  @override
  ConsumerState<_YokochoIframeTab> createState() => _YokochoIframeTabState();
}

class _YokochoIframeTabState extends ConsumerState<_YokochoIframeTab> {
  Uri? _uri;
  bool _loaded = false;
  bool _starting = false;
  Brightness? _brightness;
  String? _bg;
  String? _accent;
  String? _onAccent;
  String? _userId;

  Future<void> _start(
    Brightness brightness,
    String bg,
    String accent,
    String? onAccent,
  ) async {
    if (_starting) return;
    _starting = true;
    _brightness = brightness;
    _bg = bg;
    _accent = accent;
    _onAccent = onAccent;
    _userId = widget.currentUser.userId;
    if (mounted) {
      setState(() {
        _uri = null;
        _loaded = false;
      });
    }
    final owned = ref.read(openYokochoOwnedRequestProvider.notifier).consume();
    String? token;
    try {
      final result = await AppFunctions.instanceFor(
        region: 'asia-northeast1',
      ).httpsCallable('createWebSignInToken').call();
      token = (result.data as Map)['customToken'] as String?;
    } catch (_) {
      // トークンを受け取れなくても、横丁は未ログインで見られる。
    }
    _starting = false;
    if (!mounted) return;
    setState(() {
      _uri = Uri.parse(owned ? kYokochoOwnedUrl : kYokochoUrl).replace(
        queryParameters: {
          'embed': '1',
          'platform': 'web',
          'theme': brightness == Brightness.dark ? 'dark' : 'light',
          'bg': bg,
          'accent': accent,
          'onaccent': ?onAccent,
          // 中へ差し込めないので、下の余白はURLで渡し、サイトが取る。
          'inset': '${(kNavChipSize + kNavChipMargin * 2).round()}',
        },
        fragment: token == null ? null : 'token=$token',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final bg = yokochoBackgroundHex(Theme.of(context));
    final accent = yokochoAccentHex(ref.watch(accentColorProvider));
    final onAccent = yokochoOnAccentHex(_appliedOnAccent(ref));
    final selected =
        ref.watch(homeSelectedTabProvider) == HomeTabId.yokocho.index;
    final wantsOwned = ref.watch(openYokochoOwnedRequestProvider);
    // 初めて開いた時に読み込む。明るさ・アクセントカラー・アカウントが変わったら読み込み直す。
    if (selected &&
        !_starting &&
        (wantsOwned ||
            _uri == null && _brightness == null ||
            _brightness != brightness ||
            _bg != bg ||
            _accent != accent ||
            _onAccent != onAccent ||
            _userId != widget.currentUser.userId)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _start(brightness, bg, accent, onAccent);
      });
    }
    final uri = _uri;
    // 下のチップの帯の裏まで広げる。末尾の余白は、横丁の中で取る。
    return SafeArea(
      bottom: false,
      // 背景の層が有る間は塗らず、アプリの背景（粒子を含む）をそのまま見せる（2026-12-07）。
      child: ColoredBox(
        color: backdropLayered(context)
            ? Colors.transparent
            : yokochoBackgroundColor(Theme.of(context)),
        child: Stack(
          children: [
            if (uri != null)
              Positioned.fill(
                child: yokochoIframe(
                  uri,
                  onLoaded: () {
                    if (mounted && !_loaded) setState(() => _loaded = true);
                  },
                ),
              ),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: !_loaded
                      ? const YokochoSkeleton(key: ValueKey('skeleton'))
                      : const SizedBox.shrink(key: ValueKey('none')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _YokochoWebViewTab extends ConsumerStatefulWidget {
  const _YokochoWebViewTab({required this.currentUser});

  final AppUser currentUser;

  @override
  ConsumerState<_YokochoWebViewTab> createState() => _YokochoWebViewTabState();
}

class _YokochoWebViewTabState extends ConsumerState<_YokochoWebViewTab> {
  static const _hosts = {'rhing.jp', 'www.rhing.jp'};

  late final WebViewController _controller;
  bool _activated = false;
  bool _failed = false;
  // 横丁のページを最初に読み終えるまで、骨組みを出す。
  bool _loaded = false;
  bool _canGoBack = false;
  Brightness? _loadedBrightness;

  /// 最後に差し込んだスクリプト。今の内容と違えば、差し込み直す（背景の設定が変わった時や、
  /// 開発中のホットリロードで差し込みの内容が変わった時に、ページを読み直さず反映する為）。
  String? _appliedScript;
  Timer? _preloadTimer;

  /// アプリを開いてから、裏で横丁を読み込み始めるまでの待ち。起動の処理と競わせない為。
  static const _preloadDelay = Duration(seconds: 2);

  late final YokochoTabDragRelay _tabDragRelay;

  @override
  void initState() {
    super.initState();
    _tabDragRelay = YokochoTabDragRelay(
      controller: ref.read(homeTabDragControllerProvider),
      router: GestureBinding.instance.pointerRouter,
      isTop: () async {
        final url = await _controller.currentUrl();
        final uri = url == null ? null : Uri.tryParse(url);
        return uri != null && isYokochoTopUri(uri);
      },
    );
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      // 上限・下限を超えてスクロールさせない（iOSのバウンスを止める、2026-12-05）。
      ..setOverScrollMode(WebViewOverScrollMode.never)
      // スクロールバーは描かない（2026-12-11、ユーザー指示）。AndroidのWebViewは、スクロール中、端末の細い
      // バーを重ねて描く。ページ内のCSSでは消せない為、WebViewの設定で止める。
      ..setVerticalScrollBarEnabled(false)
      ..setHorizontalScrollBarEnabled(false)
      // トップページでの横スワイプを、タブの移動として受け取る（差し込みの`DaidaiTab.postMessage`）。
      ..addJavaScriptChannel(
        'DaidaiTab',
        onMessageReceived: (message) async {
          // 隣のタブへ向けて横に引き始めた。指の動きは、Flutterの画面座標で拾い、タブを追従させる。
          if (message.message == 'tabdrag') {
            if (mounted) _tabDragRelay.start();
            return;
          }
          final delta = switch (message.message) {
            'prev' => -1,
            'next' => 1,
            _ => 0,
          };
          if (delta == 0) return;
          // 差し込みのJSの判定がずれても、トップの一覧以外ではタブを動かさない。
          final url = await _controller.currentUrl();
          final uri = url == null ? null : Uri.tryParse(url);
          if (uri == null || !isYokochoTopUri(uri)) return;
          if (!mounted) return;
          ref.read(homeTabStepProvider.notifier).step(delta);
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null || _hosts.contains(uri.host)) {
              return NavigationDecision.navigate;
            }
            // 横丁の外のサイトは、アプリ内で開かず、ブラウザへ渡す。
            launchUrl(uri, mode: LaunchMode.externalApplication);
            return NavigationDecision.prevent;
          },
          onPageStarted: (_) => _injectStyle(),
          onPageFinished: (_) {
            if (mounted && !_loaded) setState(() => _loaded = true);
            _injectStyle();
            _refreshBack();
          },
          onUrlChange: (_) {
            _injectStyle();
            _refreshBack();
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame ?? false) {
              if (mounted) setState(() => _failed = true);
            }
          },
        ),
      );
  }

  @override
  void dispose() {
    _preloadTimer?.cancel();
    _tabDragRelay.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _YokochoWebViewTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentUser.userId != widget.currentUser.userId &&
        _activated) {
      _start();
    }
  }

  Future<void> _refreshBack() async {
    final canGoBack = await _controller.canGoBack();
    if (!mounted) return;
    // 戻る要求で`BackEntry`が外れた後も、まだ戻れるなら積み直す為、値が同じでも組み直す。
    setState(() {
      _canGoBack = canGoBack;
    });
  }

  /// アプリの背景色（設定>背景、UIスタイル、ダークの種類を全て反映した、今の画面の背景）を、
  /// `RRGGBB`で返す。横丁の背景だけを、これに合わせる（2026-11-29）。
  String _backgroundHex() => yokochoBackgroundHex(Theme.of(context));

  /// ページ移動の動き（2026-11-29）。設定の「画面遷移」（[SlideTransitionStyle]）を、横丁の中の
  /// ページ移動にも当てる。新しいページの内容（`main`）が、設定の動きで現れる。戻る（右スワイプ・
  /// 戻るボタン）はスライドが左から、進むと新しい移動は右から。吸い込み・ポップ・描きは向きに依らない。
  /// 設定は`window.__daidaiTransCfg`（style・ms）で受け取る。何度差し込んでも、見張りは1組だけ。
  /// 描きは、ペンの往復ではなく、下から上への塗り広げで近似する。
  static const _transitionJs = r'''
(function(){
  if(window.__daidaiTransOff)window.__daidaiTransOff();
  var EASE_OUT="cubic-bezier(0.215,0.61,0.355,1)";
  var EASE_BACK="cubic-bezier(0.34,1.56,0.64,1)";
  var EASE_IO="cubic-bezier(0.42,0,0.58,1)";
  var dir="forward";
  var timer=null;
  function animate(d){
    var cfg=window.__daidaiTransCfg||{};
    var main=document.querySelector("main");
    if(!main)return;
    // 右上のバー（position:fixed、`.recede-hide.fixed`）は、`main`の中の入れ物の中に有る。入れ物を
    // 変形させると、固定表示も一緒に動く（変形した要素が、固定表示の基準になる）為、バーを含む入れ物は
    // 動かさず、その中の、バーを含まない要素だけを動かす。
    var targets=[];
    var collect=function(node){
      for(var i=0;i<node.children.length;i++){
        var c=node.children[i];
        if(getComputedStyle(c).position==="fixed")continue;
        if(c.querySelector(".recede-hide.fixed"))collect(c);else targets.push(c);
      }
    };
    collect(main);
    if(!targets.length||!targets[0].animate)return;
    var s=cfg.style,ms=cfg.ms||220;
    var x=d==="back"?"-100%":"100%";
    var root=document.documentElement;
    var prevX=root.style.overflowX;
    root.style.overflowX="hidden";
    var opts=function(easing){return {duration:ms,easing:easing,fill:"none"};};
    var first=null;
    var run=function(el,kf,easing){
      var a=el.animate(kf,opts(easing));
      if(!first)first=a;
    };
    for(var k=0;k<targets.length;k++){
      var el=targets[k];
      if(s==="slideBlur"){
        run(el,[{transform:"translateX("+x+")",opacity:0,filter:"blur(10px)"},{transform:"none",opacity:1,filter:"blur(0)"}],EASE_OUT);
      }else if(s==="slide"){
        run(el,[{transform:"translateX("+x+")"},{transform:"none"}],EASE_OUT);
      }else if(s==="suck"){
        el.style.transformOrigin="100% 100%";
        run(el,[{transform:"scale(0.1)",opacity:0,filter:"blur(10px)"},{transform:"none",opacity:1,filter:"blur(0)"}],EASE_OUT);
      }else if(s==="pop"){
        el.style.transformOrigin="50% 50%";
        run(el,[{transform:"scale(0.6)"},{transform:"none"}],EASE_BACK);
        run(el,[{opacity:0},{opacity:1}],EASE_OUT);
      }else if(s==="draw"){
        run(el,[{clipPath:"inset(100% 0 0 0)"},{clipPath:"inset(0 0 0 0)"}],EASE_IO);
      }else if(s==="sweep"){
        // 掃きは、斜めの縁が走る動きだが、横丁のページ内では、スライドで代える（2026-12-12）。
        // 斜めの縁は`clip-path`の多角形で作れるが、描きの塗り広げ（`clipPath`）で、ページが白くなる
        // 不具合が、2026-12-06に出ている。同じ作りを、確かめずに足さない為、`transform`だけの動きにした。
        // 利用者に見える違い: 横丁の中のページ移動だけ、斜めの縁と帯が出ず、右から滑って現れる。
        run(el,[{transform:"translateX("+x+")"},{transform:"none"}],EASE_IO);
      }
    }
    var done=function(){
      root.style.overflowX=prevX;
      for(var j=0;j<targets.length;j++)targets[j].style.transformOrigin="";
    };
    if(first){first.onfinish=done;first.oncancel=done;}else done();
  }
  function schedule(d){
    clearTimeout(timer);
    timer=setTimeout(function(){animate(d);},80);
  }
  // ぺったん／意匠の切り替え（2026-12-11、ユーザー指示）。スイッチと検索欄の行は動かさず、その後ろ
  // （説明の行と、2つの一覧）だけを、横に滑らせる。意匠へは右から、ぺったんへは左から。
  // 設定の「画面遷移」には従わず、常にスライドにする（ユーザーの選択）。`clipPath`は使わず、
  // `transform`だけで動かす（描きの塗り広げで白くなった2026-12-06の不具合を繰り返さない為）。
  //
  // 動きは、待たずに、`navigate`の処理中に始める。ページ移動用の`schedule`のように80ms待つと、その間に
  // サイトのReactが新しい内容（一括カート追加のボタンを含む説明の行）を、滑らない位置に描き、一瞬見えた
  // （2026-12-11の報告）。また、切り替えの`history.replaceState`でアプリが差し込みを入れ直し、
  // `__daidaiTransOff`が待機中の動きを消していた。待機を持たなければ、入れ直しでも消えない。
  // 印は`window`に持ち、入れ直しを跨いで、同じ要素を二重に動かさない。
  function animateKind(d){
    var sw=document.querySelector('button[role="switch"]');
    var box=sw&&sw.closest(".container");
    if(!box)return;
    var row=sw;
    while(row&&row.parentElement!==box)row=row.parentElement;
    if(!row||!row.animate)return;
    var done=window.__daidaiKindDone||(window.__daidaiKindDone=new WeakSet());
    var x=d==="back"?"-100%":"100%";
    // 外へ出した分で、ページの幅（`innerWidth`）が広がると、右上のバーが、右の外へずれる。`html`の
    // `overflow-x:hidden`では止まらない為、動かす要素の入れ物を、横にだけ切り取る（2026-12-11）。
    var prevX=box.style.overflowX;
    var started=0;
    var run=function(){
      var list=[];
      for(var n=row.nextElementSibling;n;n=n.nextElementSibling){
        if(!done.has(n)&&n.animate)list.push(n);
      }
      if(!list.length)return;
      if(!started)box.style.overflowX="clip";
      list.forEach(function(el){
        done.add(el);
        started++;
        var a=el.animate([{transform:"translateX("+x+")"},{transform:"none"}],{duration:220,easing:EASE_OUT,fill:"none"});
        var fin=function(){
          done.delete(el);
          if(--started<=0){started=0;box.style.overflowX=prevX;}
        };
        a.onfinish=fin;a.oncancel=fin;
      });
    };
    // サイトの描画の前に、今ある要素へ付ける。描画の後（マイクロタスク）にも、新しく作られた要素
    // （意匠を初めて開いた時の一覧）へ付ける。どちらも、画面に描かれる前に済む。
    run();
    queueMicrotask(run);
  }
  function kindOf(url){
    try{return new URL(url,location.href).searchParams.get("kind")==="design"?"design":"petan";}catch(_){return null;}
  }
  function onNavigate(e){
    // 同じページの置き換え（URLの書き換えだけ）は、ページ移動ではない。ただし、ぺったん／意匠の切り替え
    // （`kind`が変わる置き換え）だけは、一覧を滑らせる。それ以外の置き換えは、動かさない。
    if(e.navigationType==="replace"){
      // スワイプ中の切り替え（指に付けて動かす）では、切り替えの動きを重ねない。
      if(window.__daidaiKindSkip)return;
      if(e.destination&&e.destination.sameDocument){
        var from=kindOf(location.href),to=kindOf(e.destination.url);
        if(from&&to&&from!==to)animateKind(to==="design"?"forward":"back");
      }
      return;
    }
    var d="forward";
    if(e.navigationType==="traverse"&&e.destination&&window.navigation&&navigation.currentEntry){
      d=e.destination.index<navigation.currentEntry.index?"back":"forward";
    }
    dir=d;
    try{sessionStorage.setItem("__daidaiDir",d);}catch(_){}
    if(e.destination&&e.destination.sameDocument)schedule(d);
  }
  var onPop=function(){dir="back";schedule("back");};
  if(window.navigation&&navigation.addEventListener){
    navigation.addEventListener("navigate",onNavigate);
  }else{
    window.addEventListener("popstate",onPop);
  }
  window.__daidaiTransOff=function(){
    clearTimeout(timer);
    if(window.navigation&&navigation.removeEventListener)navigation.removeEventListener("navigate",onNavigate);
    window.removeEventListener("popstate",onPop);
  };
  // ページを読み込み直した時（ページ全体の移動）は、直前に記録した向きで、1回だけ動かす。最初の読み込みは動かさない。
  if(!window.__daidaiLoadAnimated){
    window.__daidaiLoadAnimated=true;
    var seen=false,d0="forward";
    try{
      seen=sessionStorage.getItem("__daidaiSeen")==="1";
      d0=sessionStorage.getItem("__daidaiDir")||"forward";
      sessionStorage.setItem("__daidaiSeen","1");
      sessionStorage.removeItem("__daidaiDir");
    }catch(_){}
    if(seen){
      if(document.readyState==="loading")document.addEventListener("DOMContentLoaded",function(){schedule(d0);});
      else schedule(d0);
    }
  }
})();
''';

  /// アプリで開いた横丁にだけ当てるCSS。横丁のサイトの実装は変えず、アプリ側から差し込む
  /// （2026-11-29、ユーザー指示）。
  ///
  /// - 背景: ページを透明にして、背面のアプリの背景（粒子を含む）を透かす（Androidは2026-12-07に
  ///   実機で確認。iOS・iPadOSも同じ作りにした）。
  /// - 左上: ホームページでRhingのロゴが有る場所に、「daidai横丁」を置く。押すと横丁のトップへ移る。
  ///   要素は[_injectStyle]が作る（`#daidai-app-home`）。
  /// - 右上: バーは、サイトが全ページ共通のアカウントのメニュー（`AccountMenuLoader`）を`embed-hide`で包んだ為、
  ///   埋め込みでは消える（2026-12-06）。`#account-chips-slot`を含む包みだけ、表示へ戻す。バーの選択は、翻訳される
  ///   `aria-label`ではなく、`#account-chips-slot`を子に持つ`nav`にする。
  ///   バー（お気に入り・カート・アカウント）は、ホームページのバーと同じ並び（左からお気に入り、
  ///   カート、アカウント）で、チップの間を縦線にして、上の端へ寄せる。ホームページの実装は
  ///   `DaidaiYokochoMenu.tsx`。狭い画面では、元の区切りが横線（`h-px w-6`）になる為、縦線に直す。
  ///   見た目は、ホームページのヘッダーのバー（半透明の面・細い縁・影・ぼかし・丸いボタン）に揃える。
  ///   ホームページのバーに入っているハンバーガーとモード切り替えは、入れない。
  static const _injectedCss = r'''
html,body{overscroll-behavior:none!important}
html,body{background:transparent!important}
main{padding-top:4.5rem!important}
main{padding-bottom:var(--embed-bottom-inset,0px)!important}
main{-webkit-mask-image:linear-gradient(to bottom,transparent var(--daidai-fade-t0,0px),#000 var(--daidai-fade-t1,0px),#000 var(--daidai-fade-a,100%),transparent var(--daidai-fade-b,100%));mask-image:linear-gradient(to bottom,transparent var(--daidai-fade-t0,0px),#000 var(--daidai-fade-t1,0px),#000 var(--daidai-fade-a,100%),transparent var(--daidai-fade-b,100%))}
html[data-embed] .embed-hide:has(#account-chips-slot){display:block!important}
nav:has(>#account-chips-slot){flex-direction:row!important;background:color-mix(in srgb,var(--color-surface) 80%,transparent)!important;border:1px solid color-mix(in srgb,var(--color-outline-variant) 60%,transparent)!important;box-shadow:var(--shadow-elevation-3)!important;-webkit-backdrop-filter:blur(12px)!important;backdrop-filter:blur(12px)!important;border-radius:9999px!important}
nav:has(>#account-chips-slot) span[aria-hidden].block{width:1px!important;height:1.5rem!important}
nav:has(>#account-chips-slot) a,nav:has(>#account-chips-slot) button{border-radius:9999px!important}
.recede-hide.fixed{top:.75rem!important;right:.75rem!important;left:auto!important}
button[role="switch"][data-daidai-kind]>span[aria-hidden]{transition:transform .22s cubic-bezier(.215,.61,.355,1)!important}
/* ページ内の要素のスクロールバーも描かない（2026-12-11、ユーザー指示）。 */
*{scrollbar-width:none}
*::-webkit-scrollbar{display:none}
/* 一括カート追加のボタンは、件数が確定するまで見せない（2026-12-11、ユーザー報告）。サイトは、ログイン中の未確定の間は
   見えない枠にするが、実機では、その判定が効かず、購入済みかをサーバーへ聞く間、仮の件数のボタンが見えた。確定すると消える。
   未確定の印`aria-busy="true"`の間は隠す。場所は、そのまま残る。 */
[role="status"] button[aria-busy="true"]{visibility:hidden!important}
button[role="switch"][data-daidai-kind="petan"]>span[aria-hidden]{transform:translateX(0%)!important}
button[role="switch"][data-daidai-kind="design"]>span[aria-hidden]{transform:translateX(100%)!important}
button[role="switch"][data-daidai-kind="petan"]>span:nth-child(2),button[role="switch"][data-daidai-kind="design"]>span:nth-child(3){color:var(--color-on-primary)!important}
button[role="switch"][data-daidai-kind="petan"]>span:nth-child(3),button[role="switch"][data-daidai-kind="design"]>span:nth-child(2){color:var(--color-on-surface-subtle)!important}
#daidai-app-home{position:absolute;top:.75rem;left:1rem;height:48px;display:flex;align-items:center;z-index:50;font-family:var(--font-sans),sans-serif;font-size:1.25rem;font-weight:500;letter-spacing:.15em;color:var(--color-on-surface);text-decoration:none;-webkit-tap-highlight-color:transparent}
''';

  /// 横スワイプの差し込み（2026-12-11、ユーザー指示）。トップページ（一覧）では、指に付いて動く。
  ///
  /// - ぺったん／意匠の切り替えが出来る向き: 2枚のページが、隙間なく並んで、指に付く。出ていく側は、
  ///   引き始めに複製した静止した写し（影の覆い）、入る側は、引き始めに実際に切り替えた実物。サイトは
  ///   両方の種類を同時に描かない為、この作りにした。写しは、画像・動きが止まる。初めて意匠を開く時は、
  ///   読み込みが終わるまで、枠だけが見える。足りずに離すと、状態を元へ戻す（切り替えを2回行う）。
  /// - 隣のタブへ移る向き（ぺったんで右、意匠で左）: JSは`tabdrag`の合図だけを送る。指の動きは、
  ///   ビューが動くと座標がずれる為、Dart側が画面座標で拾い、`HomeScreen`へ渡す（[YokochoTabDragRelay]）。
  /// - トップ以外のページ: 離した時に、戻る・進む。
  ///
  /// 本文の写しを`window.__daidaiSwipeVer`に持ち、同じなら入れ直さない。切り替えの`history.replaceState`で
  /// アプリが差し込みを入れ直し、引いている最中の見張りを外してしまう為。
  static const _swipeJs = r'''
(function(){
  var V="__VER__";
  if(window.__daidaiSwipeVer===V)return;
  if(window.__daidaiSwipeOff)window.__daidaiSwipeOff();
  window.__daidaiSwipeVer=V;
  var EASE="cubic-bezier(0.215,0.61,0.355,1)";
  var sx=0,sy=0,st=0,ok=false,locked=false,mode=null,g=null,pts=[];
  function tab(m){if(window.DaidaiTab)DaidaiTab.postMessage(m);}
  function hscroll(el){
    while(el&&el!==document.body){
      var cs=getComputedStyle(el);
      if((cs.overflowX==="auto"||cs.overflowX==="scroll")&&el.scrollWidth>el.clientWidth+1)return true;
      el=el.parentElement;
    }
    return false;
  }
  // トップページ（一覧）を開いている間は、タブの移動・切り替えにする。それ以外のページは、戻る・進む。
  // 道筋だけでは、トップの一覧と決められない（実機で、詳細の内容が出ている間に、道筋が一覧へ戻って
  // いた）。画面に、一覧の検索欄が有り、何も入力していない時だけ、トップとする。
  function topNow(){
    var q=document.querySelector('input[aria-label="検索"]');
    return location.pathname.replace(/\/+$/,"")==="/daidai-yokocho"&&!!q&&q.value===""&&Array.from(new URLSearchParams(location.search).keys()).every(function(k){return __TOPKEYS__.indexOf(k)>=0;});
  }
  function parts(sw){
    var box=sw.closest(".container");
    if(!box)return null;
    var row=sw;
    while(row&&row.parentElement!==box)row=row.parentElement;
    return row?{box:box,row:row}:null;
  }
  // 実物の、スイッチの行より後ろの要素（影の覆いは含まない）。隠れているものも含める。
  function sibs(p){
    var l=[];
    for(var n=p.row.nextElementSibling;n;n=n.nextElementSibling){
      if(n.id!=="daidai-kind-ghost")l.push(n);
    }
    return l;
  }
  // 今の内容（隠れていないもの）。切り替えの直後は、サイトの描画が済む前後で、隠れ方が変わる。
  function lives(p){return sibs(p).filter(function(n){return !n.hidden;});}
  function begin(dx,sw,p){
    var olds=lives(p);
    if(!olds.length)return false;
    var box=p.box;
    var posSet=getComputedStyle(box).position==="static";
    if(posSet)box.style.position="relative";
    var cs=getComputedStyle(box),first=olds[0];
    var ghost=document.createElement("div");
    ghost.id="daidai-kind-ghost";
    ghost.setAttribute("aria-hidden","true");
    ghost.style.cssText="position:absolute;pointer-events:none;will-change:transform;left:"+cs.paddingLeft+";right:"+cs.paddingRight+";top:"+(first.offsetTop-(parseFloat(getComputedStyle(first).marginTop)||0))+"px";
    olds.forEach(function(n){ghost.appendChild(n.cloneNode(true));});
    box.appendChild(ghost);
    // 画面の幅は、動かす前に測って持つ。要素を画面の外へ出すと、ページの幅が広がり、`innerWidth`が
    // 変わって、動かす量が増え続ける。
    // 動かす間、入れ物を横にだけ切り取る。外へ出した分で、ページの幅が広がると、右上のバーが、右の外へ
    // ずれる（`html`の`overflow-x:hidden`では止まらない、2026-12-11の報告）。
    var oldKind=sw.getAttribute("aria-checked")==="true"?"design":"petan";
    g={sw:sw,p:p,box:box,ghost:ghost,posSet:posSet,sign:dx>0?1:-1,prevX:box.style.overflowX,x:0,w:window.innerWidth,settling:false,mo:null,oldKind:oldKind,newKind:oldKind==="design"?"petan":"design",shown:oldKind};
    box.style.overflowX="clip";
    // スイッチの見た目は、サイトの状態とは別に、今、表示している側へ合わせる。サイトの状態は、この後の
    // 切り替えで、すぐ新しい側になる為、引き始めに、今の側のまま固定する（差し込みのCSSの属性）。
    showKind(oldKind);
    // 切り替えの動き（`animateKind`）は、この切り替えでは動かさない。
    window.__daidaiKindSkip=true;
    try{sw.click();}finally{window.__daidaiKindSkip=false;}
    // 描画の後に増えた要素・隠れ方の変化にも、位置を合わせ続ける。
    g.mo=new MutationObserver(function(){if(g&&!g.settling)place(g.x);});
    g.mo.observe(box,{childList:true,subtree:true,attributes:true,attributeFilter:["hidden"]});
    place(0);
    return true;
  }
  // スイッチの見た目を、`k`（petan|design）の側にする。属性だけを書き、サイトの状態は変えない。
  var kindTimer=null;
  function showKind(k){
    if(!g||g.shown===k&&g.sw.getAttribute("data-daidai-kind")===k)return;
    clearTimeout(kindTimer);
    g.shown=k;
    g.sw.setAttribute("data-daidai-kind",k);
  }
  function place(x){
    var w=g.w;
    g.x=x;
    // 表示している面積が大きい側を、スイッチのオンにする。半分を越えた時に切り替わり、戻せば戻る。
    showKind(Math.abs(x)>w/2?g.newKind:g.oldKind);
    g.ghost.style.transform="translateX("+x+"px)";
    // 隠れた要素には、動きを残さない（後で現れた時に、ずれて見えない様に）。
    sibs(g.p).forEach(function(n){n.style.transform=n.hidden?"":"translateX("+(x-g.sign*w)+"px)";});
  }
  function finish(){
    var d=g;
    if(!d)return;
    if(d.mo)d.mo.disconnect();
    d.ghost.remove();
    d.box.style.position=d.posSet?"":d.box.style.position;
    d.box.style.overflowX=d.prevX;
    // サイトのつまみのバネが落ち着くまで、見た目の固定を残してから、外す。
    var sw=d.sw;
    clearTimeout(kindTimer);
    kindTimer=setTimeout(function(){sw.removeAttribute("data-daidai-kind");},450);
    g=null;
  }
  function settle(v){
    var d=g,w=d.w,x=d.x;
    var commit=Math.abs(x)>=w*0.35||(Math.abs(v)>600&&v*d.sign>0);
    d.settling=true;
    showKind(commit?d.newKind:d.oldKind);
    var els=lives(d.p);
    var gx=commit?d.sign*w:0,nx=commit?0:-d.sign*w;
    var dur=Math.max(120,Math.min(260,Math.abs(gx-x)/w*320));
    var opt={duration:dur,easing:EASE,fill:"forwards"};
    var anims=[d.ghost.animate([{transform:"translateX("+x+"px)"},{transform:"translateX("+gx+"px)"}],opt)];
    els.forEach(function(n){anims.push(n.animate([{transform:"translateX("+(x-d.sign*w)+"px)"},{transform:"translateX("+nx+"px)"}],opt));});
    var done=false;
    var fin=function(){
      if(done)return;
      done=true;
      anims.forEach(function(a){try{a.cancel();}catch(_){}});
      sibs(d.p).forEach(function(n){n.style.transform="";});
      // 足りなかった時は、状態を元へ戻す。写しを消すのと同じ処理の中で行い、見た目が途切れない。
      if(!commit){
        window.__daidaiKindSkip=true;
        try{d.sw.click();}finally{window.__daidaiKindSkip=false;}
      }
      finish();
    };
    anims[0].onfinish=fin;
    setTimeout(fin,dur+150);
  }
  // 直近100msの速さ。標本の間が100msより空いた時は、1つ前の時刻の標本との間で出す。時刻は、処理した
  // 時刻ではなく、指の時刻（`timeStamp`）を使う。切り替えの描画で処理が遅れると、`touchmove`は
  // まとめられて数個しか届かず、離した点は最後の`touchmove`と同じ時刻になる事が有る。同じ時刻の
  // 標本との間では速さが0になり、はじいても戻っていた（2026-12-23）。
  function velocity(){
    var b=pts[pts.length-1],i=pts.length-1;
    while(i>0&&pts[i][0]>=b[0])i--;
    while(i>0&&b[0]-pts[i-1][0]<=100)i--;
    var a=pts[i],dt=b[0]-a[0];
    var v=dt>0?(b[1]-a[1])/dt*1000:0;
    // 短いはじきは、全体の平均とも比べ、速い方を使う。終わり際の標本が間を空けて届くと、直近の速さは
    // 小さく出て、同じはじきでも、切り替わったり戻ったりした。向きが逆の時は、直近の速さのままにする。
    var all=b[0]-pts[0][0];
    if(all>0&&all<=250){
      var avg=(b[1]-pts[0][1])/all*1000;
      if(v*avg>=0&&Math.abs(avg)>Math.abs(v))return avg;
    }
    return v;
  }
  function ts(e){
    if(g||e.touches.length!==1){ok=false;return;}
    var t=e.touches[0];
    sx=t.clientX;sy=t.clientY;st=Date.now();locked=false;mode=null;pts=[[e.timeStamp,sx]];
    var w=window.innerWidth;
    ok=sx>24&&sx<w-24&&!hscroll(e.target)&&!/^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName);
  }
  function tm(e){
    if(!ok||e.touches.length!==1)return;
    var t=e.touches[0];
    var dx=t.clientX-sx,dy=t.clientY-sy;
    pts.push([e.timeStamp,t.clientX]);
    if(pts.length>8)pts.splice(1,1);
    if(!locked){
      if(Math.abs(dx)<10&&Math.abs(dy)<10)return;
      locked=true;
      // 隣のタブへ移る向きと、ぺったん／意匠の切り替えは、他のタブと同じく、縦が横を超えなければ受ける。
      // 戻る・進むは、縦スクロールと間違えない様に、横に近い動きだけにする。
      if(Math.abs(dy)>Math.abs(dx))return;
      var flat=Math.abs(dy)<=Math.abs(dx)*0.5;
      if(topNow()){
        var sw=document.querySelector('button[role="switch"]');
        var p=sw&&parts(sw);
        var design=!!sw&&sw.getAttribute("aria-checked")==="true";
        if(p&&((dx>0&&design)||(dx<0&&!design))){
          if(begin(dx,sw,p))mode="kind";
        }else{
          mode="tab";
          tab("tabdrag");
        }
      }else if(flat){
        mode="page";
      }
    }
    if(mode==="kind"&&g){
      if(e.cancelable)e.preventDefault();
      follow(dx);
    }else if(mode==="tab"){
      if(e.cancelable)e.preventDefault();
    }
  }
  // 切り替えの2枚を、指の量に合わせる。
  function follow(dx){
    var w=g.w;
    place(g.sign>0?Math.max(0,Math.min(dx,w)):Math.min(0,Math.max(dx,-w)));
  }
  function te(e){
    var m=mode;
    ok=false;locked=false;mode=null;
    if(m==="kind"&&g){
      // 離した位置も数える。素早くはじくと、最後の`touchmove`より先まで指が進んでいる。ただし、位置が
      // 変わらず、直後に離した時は数えない。離した通知が遅れて届いた分で、速さが小さく出る為。タブの
      // 移動の`GestureDetector`と同じく、止まって待った時は遅い扱いにする。
      var end=e.changedTouches[0],last=pts[pts.length-1];
      if(Math.abs(end.clientX-last[1])>=1||e.timeStamp-last[0]>100)pts.push([e.timeStamp,end.clientX]);
      follow(end.clientX-sx);
      settle(velocity());
      return;
    }
    if(m!=="page")return;
    var t=e.changedTouches[0];
    var dx=t.clientX-sx,dy=t.clientY-sy,dt=Date.now()-st;
    if(Math.abs(dx)<80||Math.abs(dy)>Math.abs(dx)*0.5||dt>600)return;
    if(dx>0)history.back();else history.forward();
  }
  function tc(){
    var m=mode;
    ok=false;locked=false;mode=null;
    if(m==="kind"&&g)settle(0);
  }
  document.addEventListener("touchstart",ts,{passive:true});
  document.addEventListener("touchmove",tm,{passive:false});
  document.addEventListener("touchend",te,{passive:true});
  document.addEventListener("touchcancel",tc,{passive:true});
  window.__daidaiSwipeOff=function(){
    if(g){var d=g;d.settling=true;sibs(d.p).forEach(function(n){n.style.transform="";});finish();}
    clearTimeout(kindTimer);
    var sw0=document.querySelector('button[role="switch"]');
    if(sw0)sw0.removeAttribute("data-daidai-kind");
    document.removeEventListener("touchstart",ts);
    document.removeEventListener("touchmove",tm);
    document.removeEventListener("touchend",te);
    document.removeEventListener("touchcancel",tc);
  };
})();
''';

  static String _swipeScript() {
    final keys = yokochoTopQueryKeysJs();
    final body = _swipeJs.replaceAll('__TOPKEYS__', keys);
    return body.replaceAll('__VER__', '${body.hashCode}');
  }

  /// 背景をアプリの設定に合わせ、[_injectedCss]を差し込む。何度呼んでも同じ結果になる。
  /// 読み込みの始め・終わり・ページの移動のたびに呼ぶ（ページが作り直されても、差し込みが残るように）。
  String _injectionScript() {
    final swipeScript = _swipeScript();
    final hex = _backgroundHex();
    final accentHex = yokochoAccentHex(ref.read(accentColorProvider));
    final onAccentHex = yokochoOnAccentHex(_appliedOnAccent(ref, watch: false));
    final dark = Theme.of(context).brightness == Brightness.dark;
    final transition = ref.read(slideTransitionStyleProvider);
    final bottom = yokochoBottomInset(MediaQuery.sizeOf(context).width);
    final particleHex = ref
        .read(particlePaletteProvider)
        .map(yokochoAccentHex)
        .join(',');
    return '''
(function(){
  var e=document.documentElement;
  if(!e)return;
  e.style.setProperty("--color-surface","#$hex");
  e.style.setProperty("--embed-bottom-inset","${bottom}px");
  // 青い部分を、アプリのアクセントカラーに置き換える。アプリで色を変えた時も、読み直さずに反映する。
  try{window.sessionStorage.setItem("rhing-embed-accent","$accentHex");${onAccentHex == null ? 'window.sessionStorage.removeItem("rhing-embed-onaccent");' : 'window.sessionStorage.setItem("rhing-embed-onaccent","$onAccentHex");'}if(window.__rhingApplyAccent)window.__rhingApplyAccent();}catch(_){}
  // 背景の粒子の点の色（標準のプリセット・登録色・今のアクセントカラー）。サイトの粒子が使う。
  try{window.sessionStorage.setItem("rhing-embed-particle-colors","$particleHex");}catch(_){}
  // サイト側の明るさの設定（保存値・OSの設定）に関わらず、アプリの明るさに揃える。
  e.classList.toggle("dark",$dark);
  e.style.colorScheme=${dark ? '"dark"' : '"light"'};
  var id="daidai-app-style";
  var st=document.getElementById(id);
  if(!st){st=document.createElement("style");st.id=id;(document.head||e).appendChild(st);}
  st.textContent=${jsonEncode(_injectedCss)};
  // ページの下端を、他のタブと同じく、透明へ滲ませる。マスクは`main`の座標で掛かるので、
  // 画面の下端の位置を、スクロールと`main`の位置に合わせて、変数へ入れ直す。
  if(!window.__daidaiFade){
    var fadeQueued=false;
    var fadeUpdate=function(){
      fadeQueued=false;
      var m=document.querySelector("main");
      if(!m)return;
      var top=m.getBoundingClientRect().top;
      var edge=window.innerHeight-top;
      var t0=Math.max(0,-top);
      m.style.setProperty("--daidai-fade-t0",t0+"px");
      m.style.setProperty("--daidai-fade-t1",(t0+24)+"px");
      m.style.setProperty("--daidai-fade-a",(edge-24)+"px");
      m.style.setProperty("--daidai-fade-b",edge+"px");
    };
    var fadeSchedule=function(){
      if(fadeQueued)return;
      fadeQueued=true;
      requestAnimationFrame(fadeUpdate);
    };
    window.__daidaiFade=fadeSchedule;
    window.addEventListener("scroll",fadeSchedule,{passive:true});
    window.addEventListener("resize",fadeSchedule);
    if(window.MutationObserver&&document.body){
      new MutationObserver(fadeSchedule).observe(document.body,{childList:true,subtree:true});
    }
  }
  if(window.__daidaiFade)window.__daidaiFade();
  if(!window.__daidaiTitleObserver){
    var hideTitle=function(){
      var hs=document.querySelectorAll("h1");
      for(var i=0;i<hs.length;i++){
        var h=hs[i];
        if(h.textContent.trim()==="daidai横丁"){
          var box=h.closest(".container")||h.parentElement;
          if(box)box.style.display="none";
        }
      }
    };
    hideTitle();
    window.__daidaiTitleObserver=new MutationObserver(hideTitle);
    window.__daidaiTitleObserver.observe(document.documentElement,{childList:true,subtree:true});
  }
  if(document.body&&!document.getElementById("daidai-app-home")){
    var a=document.createElement("a");
    a.id="daidai-app-home";
    a.href="/daidai-yokocho";
    a.textContent="daidai横丁";
    document.body.appendChild(a);
  }
})();
$swipeScript
window.__daidaiTransCfg=${jsonEncode({'style': transition.name, 'ms': transition.usesSweep ? 500 : (transition.usesDraw ? 420 : 220)})};
$_transitionJs
''';
  }

  Future<void> _injectStyle() async {
    if (!mounted) return;
    final js = _injectionScript();
    _appliedScript = js;
    try {
      await _controller.runJavaScript(js);
    } catch (_) {
      // ページがまだ作られていない間は、次の呼び出しで差し込む。
    }
  }

  void _activate() {
    _activated = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start();
    });
  }

  /// [_start]の呼び出しの番号。後から始めた読み込みを、前の読み込みで上書きしない為。
  int _startSeq = 0;

  Future<void> _start() async {
    final seq = ++_startSeq;
    final owned = ref.read(openYokochoOwnedRequestProvider.notifier).consume();
    final brightness = Theme.of(context).brightness;
    final bg = yokochoBackgroundHex(Theme.of(context));
    _loadedBrightness = brightness;
    final platform = Theme.of(context).platform == TargetPlatform.iOS
        ? 'ios'
        : 'android';
    if (mounted) {
      setState(() {
        _failed = false;
        _loaded = false;
      });
    }
    // WebViewを透明にして、背面の層を透かす。
    await _controller.setBackgroundColor(Colors.transparent);
    String? token;
    try {
      final result = await AppFunctions.instanceFor(
        region: 'asia-northeast1',
      ).httpsCallable('createWebSignInToken').call();
      token = (result.data as Map)['customToken'] as String?;
    } catch (_) {
      // トークンを受け取れなくても、横丁は未ログインで見られる。
    }
    if (!mounted || seq != _startSeq) return;
    final uri = Uri.parse(owned ? kYokochoOwnedUrl : kYokochoUrl).replace(
      queryParameters: yokochoEmbedQuery(
        platform: platform,
        dark: brightness == Brightness.dark,
        bg: bg,
        accent: yokochoAccentHex(ref.read(accentColorProvider)),
        onAccent: yokochoOnAccentHex(_appliedOnAccent(ref, watch: false)),
      ),
      fragment: token == null ? null : 'token=$token',
    );
    await _controller.loadRequest(uri);
  }

  @override
  Widget build(BuildContext context) {
    // 初めて開いた時に待たされないよう、アプリを開いて少し経ったら、裏で読み込み始める
    // （2026-11-29）。タブを先に開いた場合は、その場で始める。チップを消している間は読まない。
    // 画面遷移の設定が変わったら、差し込み直す（`_injectionScript`の中身が変わる）。
    ref.watch(slideTransitionStyleProvider);
    // アクセントカラーが変わったら組み直し、差し込みを新しい色で入れ直す。
    ref.watch(accentColorProvider);
    _appliedOnAccent(ref);
    final particles = ref.watch(backgroundParticlesEnabledProvider);
    final selected =
        ref.watch(homeSelectedTabProvider) == HomeTabId.yokocho.index;
    final chipEnabled = ref.watch(
      navChipLayoutProvider.select((l) => l.yokochoChipEnabled),
    );
    if (!_activated) {
      if (selected) {
        _preloadTimer?.cancel();
        _activate();
      } else if (chipEnabled && _preloadTimer == null) {
        _preloadTimer = Timer(_preloadDelay, () {
          if (mounted && !_activated) setState(_activate);
        });
      }
    }
    // 読み込み済みの時に「購入済み」を頼まれたら、読み込み直す。未読み込みの時は、
    // 上の[_activate]から始まる[_start]が受け取る。
    if (ref.watch(openYokochoOwnedRequestProvider) && _activated && selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ref.read(openYokochoOwnedRequestProvider)) _start();
      });
    }
    // アプリの明るさが変わったら、横丁もその明るさで読み込み直す。
    if (_activated &&
        _loadedBrightness != null &&
        _loadedBrightness != Theme.of(context).brightness) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _start();
      });
    }

    if (_activated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _appliedScript != _injectionScript()) {
          _injectStyle();
        }
      });
    }

    return BackEntry(
      // 画面の戻る・Androidの戻るも、横丁の中のページを戻す。
      active: _activated && _canGoBack,
      scope: BackScope.yokocho,
      onBack: () => _controller.goBack(),
      onForward: () => _controller.goForward(),
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // 横丁の面とWebViewは、下のチップの帯の裏まで広げる（2026-12-08）。末尾の余白は、
            // 差し込みでページの中に取る。
            Positioned.fill(
              // 背景の層が有る間は塗らない。アプリの背景（粒子を含む）が、下のチップの帯の裏と
              // 同じ層のまま、透明なページ越しに見える（2026-12-07）。
              child: ColoredBox(
                color: backdropLayered(context)
                    ? Colors.transparent
                    : yokochoBackgroundColor(Theme.of(context)),
                child: Stack(
                  children: [
                    if (_activated) WebViewWidget(controller: _controller),
                    // 読み込みが終わるまで骨組みを出し、終わると薄れて消える。
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: _activated && !_loaded && !_failed
                              ? YokochoSkeleton(
                                  key: const ValueKey('skeleton'),
                                  particles: particles,
                                )
                              : const SizedBox.shrink(key: ValueKey('none')),
                        ),
                      ),
                    ),
                    // 読み込み中は、ページの中の差し込みが無い。横に引いた指を、隣のタブへの追従へ渡す。
                    if (_activated && !_loaded && !_failed)
                      Positioned.fill(
                        child: YokochoLoadingSwipeLayer(
                          controller: ref.read(homeTabDragControllerProvider),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (_failed)
              Center(
                child: GestureDetector(
                  onTap: _start,
                  child: Icon(
                    Icons.refresh,
                    size: 32,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
