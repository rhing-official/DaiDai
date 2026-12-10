import '../../theme/backdrop_base.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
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
import '../../router/back_stack.dart';
import '../../services/app_functions.dart';
import '../../utils/yokocho.dart';
import '../../widgets/nav_chip.dart';
import '../../widgets/vertical_edge_fade.dart';
import 'yokocho_iframe.dart';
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
    // Web版はWebViewが使えない為、iframeで開く（2026-12-02）。
    if (kIsWeb) return _YokochoIframeTab(currentUser: currentUser);
    return _YokochoWebViewTab(currentUser: currentUser);
  }
}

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
      _uri = Uri.parse(kYokochoUrl).replace(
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
    // 初めて開いた時に読み込む。明るさ・アクセントカラー・アカウントが変わったら読み込み直す。
    if (selected &&
        !_starting &&
        (_uri == null && _brightness == null ||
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

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      // 上限・下限を超えてスクロールさせない（iOSのバウンスを止める、2026-12-05）。
      ..setOverScrollMode(WebViewOverScrollMode.never)
      // トップページでの横スワイプを、タブの移動として受け取る（差し込みの`DaidaiTab.postMessage`）。
      ..addJavaScriptChannel(
        'DaidaiTab',
        onMessageReceived: (message) async {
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
  function onNavigate(e){
    // 同じページの置き換え（ぺったん／意匠の切り替えなど、URLの書き換えだけ）は、ページ移動ではない。
    if(e.navigationType==="replace")return;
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
main{-webkit-mask-image:linear-gradient(to bottom,#000 var(--daidai-fade-a,100%),transparent var(--daidai-fade-b,100%));mask-image:linear-gradient(to bottom,#000 var(--daidai-fade-a,100%),transparent var(--daidai-fade-b,100%))}
html[data-embed] .embed-hide:has(#account-chips-slot){display:block!important}
nav:has(>#account-chips-slot){flex-direction:row!important;background:color-mix(in srgb,var(--color-surface) 80%,transparent)!important;border:1px solid color-mix(in srgb,var(--color-outline-variant) 60%,transparent)!important;box-shadow:var(--shadow-elevation-3)!important;-webkit-backdrop-filter:blur(12px)!important;backdrop-filter:blur(12px)!important;border-radius:9999px!important}
nav:has(>#account-chips-slot) span[aria-hidden].block{width:1px!important;height:1.5rem!important}
nav:has(>#account-chips-slot) a,nav:has(>#account-chips-slot) button{border-radius:9999px!important}
.recede-hide.fixed{top:.75rem!important;right:.75rem!important;left:auto!important}
#daidai-app-home{position:absolute;top:.75rem;left:1rem;height:48px;display:flex;align-items:center;z-index:50;font-family:var(--font-sans),sans-serif;font-size:1.25rem;font-weight:500;letter-spacing:.15em;color:var(--color-on-surface);text-decoration:none;-webkit-tap-highlight-color:transparent}
''';

  /// 背景をアプリの設定に合わせ、[_injectedCss]を差し込む。何度呼んでも同じ結果になる。
  /// 読み込みの始め・終わり・ページの移動のたびに呼ぶ（ページが作り直されても、差し込みが残るように）。
  String _injectionScript() {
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
      var edge=window.innerHeight-m.getBoundingClientRect().top;
      m.style.setProperty("--daidai-fade-a",(edge-12)+"px");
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
(function(){
  if(window.__daidaiSwipeOff)window.__daidaiSwipeOff();
  var sx=0,sy=0,st=0,ok=false;
  function hscroll(el){
    while(el&&el!==document.body){
      var cs=getComputedStyle(el);
      if((cs.overflowX==="auto"||cs.overflowX==="scroll")&&el.scrollWidth>el.clientWidth+1)return true;
      el=el.parentElement;
    }
    return false;
  }
  function ts(e){
    if(e.touches.length!==1){ok=false;return;}
    var t=e.touches[0];
    sx=t.clientX;sy=t.clientY;st=Date.now();
    var w=window.innerWidth;
    ok=sx>24&&sx<w-24&&!hscroll(e.target)&&!/^(INPUT|TEXTAREA|SELECT)\$/.test(e.target.tagName);
  }
  function te(e){
    if(!ok)return;
    ok=false;
    var t=e.changedTouches[0];
    var dx=t.clientX-sx,dy=t.clientY-sy,dt=Date.now()-st;
    if(Math.abs(dx)<80||Math.abs(dy)>Math.abs(dx)*0.5||dt>600)return;
    // トップページ（一覧）を開いている間は、タブの移動にする。右へ引けば前のタブ、左へ引けば、
    // 進めるときは進み、進めなければ次のタブ。それ以外のページは、戻る・進む。
    // 道筋だけでは、トップの一覧と決められない（実機で、詳細の内容が出ている間に、道筋が一覧へ戻って
    // いた）。画面に、一覧の検索欄が有り、何も入力していない時だけ、トップとする。
    var q=document.querySelector('input[aria-label="検索"]');
    var top=location.pathname.replace(/\\/+\$/,"")==="/daidai-yokocho"&&!!q&&q.value===""&&Array.from(new URLSearchParams(location.search).keys()).every(function(k){return ${yokochoTopQueryKeysJs()}.indexOf(k)>=0;});
    var tab=function(d){if(window.DaidaiTab)DaidaiTab.postMessage(d);};
    if(top){
      // ぺったん／意匠のスイッチが有れば、横へ引いて切り替える。切り替えられない端（ぺったんで右、
      // 意匠で左）では、隣のタブへ移る。切り替えは、スイッチのボタンを押して、サイトの処理に任せる。
      var sw=document.querySelector('button[role="switch"]');
      var design=!!sw&&sw.getAttribute("aria-checked")==="true";
      if(dx>0){
        if(sw&&design)sw.click();else tab("prev");
      }else{
        if(sw&&!design)sw.click();else tab("next");
      }
    }else{
      if(dx>0)history.back();else history.forward();
    }
  }
  document.addEventListener("touchstart",ts,{passive:true});
  document.addEventListener("touchend",te,{passive:true});
  window.__daidaiSwipeOff=function(){
    document.removeEventListener("touchstart",ts);
    document.removeEventListener("touchend",te);
  };
})();

window.__daidaiTransCfg=${jsonEncode({'style': transition.name, 'ms': transition.usesDraw ? 420 : 220})};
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

  Future<void> _start() async {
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
    final uri = Uri.parse(kYokochoUrl).replace(
      queryParameters: {
        'embed': '1',
        'platform': platform,
        'theme': brightness == Brightness.dark ? 'dark' : 'light',
        'bg': bg,
        'accent': yokochoAccentHex(ref.read(accentColorProvider)),
        'onaccent': ?yokochoOnAccentHex(_appliedOnAccent(ref, watch: false)),
      },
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
