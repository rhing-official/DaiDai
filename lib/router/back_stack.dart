import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/interactive_swipe_back.dart';

/// 戻る・進む履歴を保持するタブ単位のスコープ（2026-10-06追加）。履歴は
/// タブ毎に独立しており、あるタブの「戻る」が別のタブの状態を戻すことは
/// ない（タブの切り替え自体は履歴に記録しない）。
enum BackScope { talks, profile, settings, admin, yokocho }

/// タブ毎に保存する履歴件数の上限（2026-10-06、ユーザー指示）。
/// 設定画面からは変更せず、ここで事前に決める。
const kMaxBackHistory = 30;

/// 「戻る」「進む」ボタン（ブラウザ・Androidの戻る・デスクトップのマウスの
/// 戻る/進むボタン）を、アプリ内のローカルな画面状態（ペイン・選択・
/// カテゴリ・ダイアログ）と対応させる為の仕組み（2026-10-04追加、
/// 2026-10-06にタブ別の論理履歴へ再設計）。
///
/// アプリの画面切り替えの大半は`setState`のローカル状態でブラウザ履歴に残らず、
/// 戻るボタン1回でアプリの外へ出てしまっていた。ブラウザ履歴は「戻る要求の
/// 入口」としてのみ使い（ホーム表示中は常に1件の透明な「ベース」ルート
/// `/_b/0`を積み、戻る操作で消えたら処理して積み直す）、実際の戻り先は
/// このコントローラ内のタブ別スタックで管理する。履歴の長さの上限はアプリ内
/// のスタックだけに適用する（ブラウザ履歴の件数は制御出来ない為）。
///
/// 戻る要求（[requestBack]）の優先順位:
/// 1. 開いているダイアログ・ポップアップ（全タブ共通）の最新を閉じる
/// 2. 現在のタブ（[activeScope]）で最後に登録された有効なエントリの`onBack`
/// 3. 何も無ければ何もしない（アプリの外へは出ない）
class BackStackController extends ChangeNotifier {
  /// 最初の透明ルート（ブラウザ履歴の入口）のid。以降は単調増加。
  static const int baseId = 0;

  BackStackController({int? tokenCount})
    : _tokenCount = tokenCount ?? (kIsWeb ? kMaxBackHistory + 1 : 1);

  /// 一度に積む透明ルート（履歴トークン）の数。Webでは、戻っても積み直さずに
  /// 済むよう戻れる回数分を事前に積み、ブラウザの「進む」履歴を残す
  /// （2026-10-07）。ネイティブは進むをマウスボタンで直接処理するので1個。
  final int _tokenCount;

  void Function(int id)? _push;

  /// 現在表示しているタブ。`HomeScreen`が切り替えのたびに設定する。
  BackScope activeScope = BackScope.talks;

  final List<_Entry> _stack = [];
  final Map<int, VoidCallback> _dialogs = {};
  final Map<BackScope, List<VoidCallback>> _redo = {};
  final List<int> _tokens = [];
  final Set<int> _forwardIds = {};
  int _nextTokenId = baseId;
  int _nextId = 1;
  int _nextDialogKey = 1;

  @override
  void dispose() {
    _backBatchTimer?.cancel();
    _externalOverlayTimer?.cancel();
    super.dispose();
  }

  /// ルーターへの実際のpushを結びつける（`goRouterProvider`が呼ぶ）。
  void attach({required void Function(int id) push}) {
    _push = push;
  }

  bool get hasBase => _tokens.isNotEmpty;

  /// ダイアログ・ポップアップ・メニュー・全画面ビューア等が開いているか
  /// （2026-10-10追加）。ホーム画面のチップ帯のなぞり遷移が、これらの背後で
  /// タブを切り替えない為の判定。ホームの上には常に透明ルート`/_b/*`が
  /// 積まれていて`ModalRoute.isCurrent`では判定出来ない為、透明ルートを
  /// 数えないこちらを使う。
  bool get hasOpenOverlay => _dialogs.isNotEmpty;

  /// 指定idの透明ルートが有効か（積んでいる、又は戻るで消えてブラウザの
  /// 「進む」で復元されうる）。ルーターの`redirect`が、リロード等で来た無効な
  /// `/_b/*`を弾くのに使う。
  bool isLive(int id) => _tokens.contains(id) || _forwardIds.contains(id);

  /// 現在のタブの有効なエントリ数（テスト・デバッグ用）。
  int depthOf(BackScope scope) =>
      _stack.where((e) => e.scope == null || e.scope == scope).length;

  /// ホームの履歴トークンを積む（残りがあれば何もしない）。積み直しは進む先を
  /// 捨てることになる為、トークンが尽きた時だけ行う。
  void ensureBase() {
    if (_tokens.isNotEmpty) return;
    _forwardIds.clear();
    for (var i = 0; i < _tokenCount; i++) {
      final id = _nextTokenId++;
      _tokens.add(id);
      _push?.call(id);
    }
    _log('tokens pushed: $_tokenCount');
  }

  /// ローカル状態を開いた時に呼ぶ。戻る要求で[onBack]が呼ばれる。[onForward]
  /// を渡すと、そのエントリを戻った後の「進む」でやり直せる。[scope]がnullなら
  /// どのタブからでも戻れる共通エントリ。
  ///
  /// [layer]がtrueのエントリは、カレンダー・ノート・アルバム・通話のように
  /// メッセージ画面の上に重なる「層」（[closeTopLayer]が閉じる対象）。語らいの
  /// 会話・寄合の履歴のような、層ではない履歴エントリと区別する。
  int add(
    VoidCallback onBack, {
    BackScope? scope,
    VoidCallback? onForward,
    bool layer = false,
    bool skipOnSwipe = false,
  }) {
    final id = _nextId++;
    _stack.add(_Entry(id, scope, onBack, onForward, layer, skipOnSwipe));
    _log('add id=$id scope=${scope?.name} depth=${_stack.length}');
    return id;
  }

  /// ローカル状態がアプリ内の操作で閉じた時に呼ぶ。
  void remove(int id) {
    final removed = _stack.length;
    _stack.removeWhere((e) => e.id == id);
    if (_stack.length != removed) {
      _log('remove id=$id depth=${_stack.length}');
    }
  }

  /// ダイアログ・ポップアップ・ボトムシートの登録（履歴は積先ず、戻る要求が
  /// 来た時に最優先で閉じられる）。
  int addDialog(VoidCallback close) {
    final key = _nextDialogKey++;
    _dialogs[key] = close;
    return key;
  }

  /// 画面内の状態（位置調整中など）が自分で閉じた時に、その登録を外す。
  /// [removeDialog]と違い、ルートごと閉じられたわけではないので時刻は覚えない。
  void releaseDialog(int key) => _dialogs.remove(key);

  /// 登録済みのダイアログを外す。登録されていたら、自分の`closeTopOverlay`以外
  /// （ルートごとNavigatorに消された・ユーザーが閉じた）で閉じたことになる為、
  /// その時刻を覚える（[onRouteGone]が、同じ戻る操作で二重に戻らない為に使う）。
  void removeDialog(int key) {
    if (_dialogs.remove(key) == null) return;
    _externalOverlayTimer?.cancel();
    _externalOverlayTimer = Timer(
      _backBatchWindow,
      () => _externalOverlayTimer = null,
    );
  }

  Timer? _externalOverlayTimer;

  /// 透明ルート`/_b/{id}`が消えた（戻る操作・ルーターのリセット等）時に
  /// 呼ぶ。[NavigatorObserver]から届く。ブラウザ/Androidの戻るはここへ来て、
  /// 戻る要求として処理した後、[BackBaseGuard]がルートを積み直す。
  void onRouteGone(int id) {
    if (!_tokens.remove(id)) return;
    // 戻るで消えたトークンはブラウザの「進む」で復元されうる。
    _forwardIds.add(id);
    // 1回の戻る操作で複数のトークンが同時に消えること（履歴の復元・リダイレクトで
    // ルートがまとめて入れ替わる等）がある。その全てで戻る要求を処理すると、
    // 1回の操作で何階層も戻ってしまう（2026-10-14、診断ログで1回の戻るに対し
    // 戻る要求が10回以上走っていたのを確認）。短い間に続けて消えた分は、
    // 履歴の帳尻合わせだけにして、戻る要求は最初の1回だけ処理する。
    if (_backBatchTimer == null) {
      _backBatchTimer = Timer(_backBatchWindow, () => _backBatchTimer = null);
      if (_externalOverlayTimer != null) {
        // 履歴トークンの下のページが消えた時、その上に重なっていたダイアログ・
        // ビューア（命令的ルート）もNavigatorが一緒に閉じる。それが今回の戻るで
        // 閉じる1階層なので、更に戻る要求を処理しない（二重に戻るのを防ぐ）。
        _externalOverlayTimer?.cancel();
        _externalOverlayTimer = null;
        _log('back: overlay closed together with the route');
      } else {
        requestBack();
      }
    } else {
      _log('back: coalesced (token $id gone in the same batch)');
    }
    if (_tokens.isEmpty) notifyListeners();
  }

  /// 履歴トークンのページが戻る操作で消される直前に呼ぶ（`GoRoute.onExit`）。
  /// トークンのページが消えると、その上に重なっているダイアログ・ビューア・
  /// 工房のカード編集など（命令的ルート）もNavigatorがまとめて閉じてしまい、
  /// 戻る1回で何階層も戻っていた（2026-10-14）。ここで先に戻る要求を処理して
  /// 1階層だけ閉じ、閉じられたら`true`を返してページの消失を中止させる。
  /// 閉じるものが無ければ`false`（通常どおりトークンを消す）。同じ戻る操作の
  /// 間（[_backBatchWindow]内）の2回目以降は、何もせず中止（`true`）する。
  bool interceptTokenExit() {
    if (_bypassGuards) {
      _log('back: bypassed (programmatic navigation)');
      return false;
    }
    if (_backBatchTimer != null) {
      _log('back: coalesced (token exit in the same batch)');
      return true;
    }
    final handled = requestBack();
    if (handled) {
      _backBatchTimer = Timer(_backBatchWindow, () => _backBatchTimer = null);
    }
    return handled;
  }

  bool _bypassGuards = false;
  Timer? _bypassTimer;

  /// これからの短い間（[_bypassWindow]）、画面の遷移を「戻る操作」として横取りしない
  /// （2026-11-12）。通知のタップなど、プログラムから`go()`で別の画面へ移る時に使う。
  /// 横取りされると、`/_b/*`トークンの消失（[interceptTokenExit]）や`/chat/*`の
  /// 終了（[closeTopLayer]）が、選択中の会話の履歴などを1つ戻す処理として扱われ、
  /// 遷移そのものが中止されていた（通知をタップしても語らい一覧の先頭が出るだけ）。
  void bypassGuardsBriefly() {
    _bypassGuards = true;
    _bypassTimer?.cancel();
    _bypassTimer = Timer(_bypassWindow, () => _bypassGuards = false);
  }

  static const _bypassWindow = Duration(milliseconds: 1500);

  /// 同じ戻る操作とみなす、トークンの消失の間隔。
  static const _backBatchWindow = Duration(milliseconds: 150);
  Timer? _backBatchTimer;

  /// ブラウザの「進む」で履歴トークン`/_b/{id}`が復元された時に呼ぶ
  /// （[BackStackObserver]から届く）。直前の戻るをやり直す。
  void onBrowserForward(int id) {
    if (!_forwardIds.remove(id)) return;
    _tokens.add(id);
    _log('forward from browser id=$id');
    requestForward();
  }

  /// 開いているダイアログ・ポップアップ・全画面ビューア（画像・動画等、
  /// [BackStackObserver]が検知した命令的ルート）の最新を閉じる。閉じたらtrue。
  /// ブラウザの戻るでgo_routerのルート（`/chat/*`）が消える前に、
  /// `GoRoute.onExit`からも呼ばれる（2026-10-06追加）。
  bool closeTopOverlay() {
    if (_dialogs.isEmpty) return false;
    final key = _dialogs.keys.last;
    final close = _dialogs.remove(key);
    _log('close overlay (${_dialogs.length} left)');
    close?.call();
    return true;
  }

  /// 狭い画面のフルスクリーンのメッセージ画面（`/chat/*`）から戻る前に、上に
  /// 重なっている層を1つだけ閉じる（2026-10-07追加）。①ダイアログ・ポップアップ・
  /// 全画面ビューア（[closeTopOverlay]）、②無ければ、現在のタブで最後に登録
  /// されたエントリが層（カレンダー・ノート・アルバム・通話の[BackEntry.layer]）
  /// ならそれ。最後のエントリが語らいの会話・寄合の履歴（層ではない）の場合は
  /// 触らない（フルスクリーンのチャットを表示中に背後の一覧の選択だけが戻って
  /// しまうのを避ける）。閉じたらtrue＝ルートの遷移（一覧へ戻る）を中止する。
  bool closeTopLayer() {
    if (_bypassGuards) return false;
    // 全画面のメッセージ画面を、層を閉じずに意図して抜ける時の1回だけ素通しする
    // （[allowNextChatExit]、2026-11-06）。
    if (_allowChatExit) {
      _allowChatExit = false;
      return false;
    }
    if (closeTopOverlay()) return true;
    final index = _targetIndex(layersOnly: true);
    if (index < 0) {
      _log('closeTopLayer: no layer (overlays=${_dialogs.length})');
      return false;
    }
    final entry = _stack.removeAt(index);
    _log('closeTopLayer: id=${entry.id} depth=${_stack.length}');
    entry.onBack();
    return true;
  }

  bool _allowChatExit = false;

  /// 次に`/chat/*`ルートが閉じられる時、[closeTopLayer]が遷移を中止しないようにする
  /// （1回だけ、2026-11-06）。プロフィールカードから身だしなみの仕立てへ飛ぶ時のように、
  /// メッセージ画面の上の層（ノート・アルバム・通話）ごと、意図して全画面のメッセージ画面を
  /// 閉じる時に使う。呼んだ直後に`router.pop()`すること。
  void allowNextChatExit() => _allowChatExit = true;

  /// 取り消す（`router.pop()`が行われなかった時の後始末）。
  void cancelAllowChatExit() => _allowChatExit = false;

  /// 戻る要求。何かを戻した（閉じた）ならtrue。
  bool requestBack() {
    if (closeTopOverlay()) return true;
    final index = _targetIndex(layersOnly: false);
    if (index >= 0) {
      final entry = _stack.removeAt(index);
      _log(
        'back: scope=${activeScope.name} id=${entry.id} layer=${entry.layer} '
        'depth=${_stack.length}',
      );
      final forward = entry.onForward;
      if (forward != null) {
        final redo = _redo.putIfAbsent(activeScope, () => []);
        redo.add(forward);
        if (redo.length > kMaxBackHistory) redo.removeAt(0);
      }
      entry.onBack();
      return true;
    }
    _log('back: nothing to go back (scope=${activeScope.name})');
    return false;
  }

  /// 進む要求（直前の戻るをやり直す）。やり直せたらtrue。
  bool requestForward() {
    final redo = _redo[activeScope];
    if (redo == null || redo.isEmpty) {
      _log('forward: nothing (scope=${activeScope.name})');
      return false;
    }
    _log('forward: scope=${activeScope.name} left=${redo.length - 1}');
    redo.removeLast()();
    return true;
  }

  /// 新しい操作が記録された時にやり直し分を破棄する（履歴の所有者が呼ぶ）。
  void clearRedo(BackScope scope) => _redo[scope]?.clear();

  /// 直近の戻る操作のログ（診断用、2026-10-13）。URLに`?backdebug=1`を付けた時だけ
  /// 画面に出す（`BackDebugOverlay`）。
  final ValueNotifier<List<String>> debugLines = ValueNotifier(const []);

  void _log(String message) {
    final lines = [...debugLines.value, message];
    if (lines.length > 16) lines.removeRange(0, lines.length - 16);
    debugLines.value = lines;
    if (kDebugMode) debugPrint('[BACK] $message');
  }

  /// 診断用: 観測したルートの出入りなど、外部（[BackStackObserver]）からのログ。
  void log(String message) => _log(message);

  /// 戻る要求が閉じる対象のエントリの位置。画面の見た目上、層（カレンダー・ノート・
  /// アルバム・通話・寄合の履歴）は常にタブ内の一覧選択等の履歴より前面にある為、
  /// 登録順に関わらず、有効な層のうち最後のものを優先する。層が無ければ最後の
  /// 有効なエントリ（2026-10-13、層より後に登録し直された履歴エントリに
  /// 先に反応して、層が閉じず一覧まで戻ってしまうのを防ぐ）。
  int _targetIndex({required bool layersOnly}) {
    var lastAny = -1;
    for (var i = _stack.length - 1; i >= 0; i--) {
      final entry = _stack[i];
      if (entry.scope != null && entry.scope != activeScope) continue;
      // 右スワイプで画面を戻す間は、スワイプでは閉じない層（ぺったんドック）を飛ばす。
      if (entry.skipOnSwipe &&
          InteractiveSwipeBackController.swipeCommitRecent) {
        continue;
      }
      if (entry.layer) return i;
      if (lastAny < 0) lastAny = i;
    }
    return layersOnly ? -1 : lastAny;
  }
}

class _Entry {
  _Entry(
    this.id,
    this.scope,
    this.onBack,
    this.onForward,
    this.layer,
    this.skipOnSwipe,
  );

  final bool layer;

  /// 右スワイプで画面を戻す間は、閉じる対象にしない（ぺったんドック用、2026-12-10）。
  final bool skipOnSwipe;
  final int id;
  final BackScope? scope;
  final VoidCallback onBack;
  final VoidCallback? onForward;
}

/// 戻る・進むで辿れる値の履歴（カーソル付きのリスト、2026-10-06追加）。
/// 会話・寄合の切り替えやタブ内のカテゴリ移動など、「開いている間だけ」では
/// なく値が移り変わる操作を記録するのに使う。[maxLength]を超えた古い分は
/// 捨てる。
class NavHistory<T> {
  NavHistory({this.maxLength = kMaxBackHistory, T? initial}) {
    if (initial != null) _items.add(initial);
  }

  final int maxLength;
  final List<T> _items = [];
  int _cursor = 0;

  T? get current => _items.isEmpty ? null : _items[_cursor];
  bool get canBack => _cursor > 0;
  bool get canForward => _cursor < _items.length - 1;
  int get length => _items.length;

  /// 新しい値を記録する。現在値と同じなら何もせずfalseを返す。やり直し分
  /// （カーソルより先）は破棄する。
  bool push(T value) {
    if (_items.isNotEmpty && _items[_cursor] == value) return false;
    if (_items.isNotEmpty) _items.removeRange(_cursor + 1, _items.length);
    _items.add(value);
    if (_items.length > maxLength) _items.removeAt(0);
    _cursor = _items.length - 1;
    return true;
  }

  /// 1つ前へ戻り、その値を返す（戻れなければnull）。
  T? back() {
    if (!canBack) return null;
    _cursor--;
    return _items[_cursor];
  }

  /// 1つ先へ進み、その値を返す（進めなければnull）。
  T? forward() {
    if (!canForward) return null;
    _cursor++;
    return _items[_cursor];
  }
}

final backStackControllerProvider = Provider<BackStackController>((ref) {
  final controller = BackStackController();
  ref.onDispose(controller.dispose);
  return controller;
});

/// `/_b/{id}`の透明なルート（ブラウザ履歴1件分の置き場）。見た目は何も無く、
/// 背後の画面はそのまま表示され続ける。フォーカスも奪わない（背後の
/// 入力欄が入力できなくならないよう`requestFocus: false`）。
class BackPage extends Page<void> {
  // ignore: prefer_const_constructors_in_immutables
  BackPage({required this.id, super.key}) : super(name: '_b/$id');

  final int id;

  @override
  Route<void> createRoute(BuildContext context) => _BackRoute(this);
}

/// 画面を持たない（バリアも無い）ルート。`PageRouteBuilder`等の`ModalRoute`は
/// 透明でもバリアが背後の画面へのタップを遮る為、`OverlayRoute`で作る。
class _BackRoute extends OverlayRoute<void> {
  _BackRoute(Page<void> page) : super(settings: page, requestFocus: false);

  @override
  Iterable<OverlayEntry> createOverlayEntries() => [
    OverlayEntry(
      builder: (context) => const SizedBox.shrink(),
      opaque: false,
      maintainState: true,
    ),
  ];
}

/// `/_b/{id}`ルートの消滅と、ダイアログ系ルートの出現・消滅を
/// [BackStackController]へ伝える。
class BackStackObserver extends NavigatorObserver {
  BackStackObserver(this.controller);

  final BackStackController controller;
  final Map<Route<dynamic>, int> _dialogKeys = {};

  static int? backIdOf(Route<dynamic> route) {
    final name = route.settings.name;
    if (name == null || !name.startsWith('_b/')) return null;
    return int.tryParse(name.substring(3));
  }

  void _gone(Route<dynamic> route) {
    controller.log('route gone: ${route.settings.name ?? route.runtimeType}');
    final id = backIdOf(route);
    if (id != null) {
      // Navigatorの更新中に状態を触らないよう、次のマイクロタスクで処理する。
      scheduleMicrotask(() => controller.onRouteGone(id));
      return;
    }
    final key = _dialogKeys.remove(route);
    if (key != null) controller.removeDialog(key);
  }

  /// ダイアログ・ビューア等を開く時に、入力欄のフォーカスを外す（Android・iOSのみ、
  /// 2026-11-12）。外さないと、前の画面のフォーカス範囲が入力欄を覚えたままになり、
  /// ルートを閉じるたびに入力欄へフォーカスが戻ってソフトキーボードが開いてしまう
  /// （画像の拡大表示・ノートのマークダウン表示を閉じる度に起きていた）。Web・
  /// デスクトップは物理キーボードで、閉じた後に入力欄へ戻る方が自然なので触らない。
  /// 開いたルート側の入力欄の`autofocus`は、ルートの構築後に取るので影響しない。
  void _releaseFocusOnMobile() {
    if (kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // ダイアログ・ポップアップに加え、命令的に積まれた全画面ルート（画像・動画
    // ビューア等。go_routerのページは`Page`なので対象外）も、戻る要求ではまず
    // これだけを閉じる（2026-10-06追加）。
    final imperative = route.settings is! Page<dynamic>;
    final backId = backIdOf(route);
    controller.log(
      'route push: ${route.settings.name ?? route.runtimeType}'
      '${imperative ? ' (imperative)' : ''}',
    );
    if (backId != null) {
      // 自前で積んだトークンは対象外（コントローラが`_forwardIds`にあるidだけ
      // 進む操作として扱う）。
      scheduleMicrotask(() => controller.onBrowserForward(backId));
      return;
    }
    if (backIdOf(route) == null &&
        imperative &&
        (route is PopupRoute || route is PageRoute)) {
      _releaseFocusOnMobile();
      _dialogKeys[route] = controller.addDialog(() {
        if (!route.isActive) return;
        final navigator = route.navigator;
        if (navigator == null) return;
        // 一番上のルートは`pop`で閉じ、閉じる動き（画面遷移の種類）を再生する
        // （2026-11-05、マウスの戻るボタン・ブラウザの戻るでも動きが効くように。以前は
        // `removeRoute`で即座に消えていた）。最前面でない時だけ`removeRoute`。
        if (route.isCurrent) {
          navigator.pop();
        } else {
          navigator.removeRoute(route);
        }
      });
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _gone(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _gone(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute != null) _gone(oldRoute);
  }
}

/// ローカルな画面状態が開いている間（[active]がtrue）だけ、戻る要求で
/// [onBack]が呼ばれるようにするエントリを持つ。[scope]は履歴を持つタブ
/// （nullならどのタブからでも戻れる）。[onForward]を渡すと、戻った後に
/// 「進む」でやり直せる。
class BackEntry extends ConsumerStatefulWidget {
  const BackEntry({
    required this.active,
    required this.onBack,
    required this.child,
    this.scope,
    this.onForward,
    this.layer = false,
    this.skipOnSwipe = false,
    super.key,
  });

  /// trueなら、右スワイプで画面を戻す時は、この層を閉じずに画面を戻す（2026-12-10）。システムの
  /// 戻る・ブラウザの戻るでは、従来どおりこの層を先に閉じる。
  final bool skipOnSwipe;

  /// メッセージ画面の上に重なる層（カレンダー・ノート・アルバム・通話）か。
  /// `BackStackController.closeTopLayer`が閉じる対象になる。
  final bool layer;
  final bool active;
  final VoidCallback onBack;
  final VoidCallback? onForward;
  final BackScope? scope;
  final Widget child;

  @override
  ConsumerState<BackEntry> createState() => _BackEntryState();
}

class _BackEntryState extends ConsumerState<BackEntry> {
  late final BackStackController _controller = ref.read(
    backStackControllerProvider,
  );
  int? _id;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant BackEntry oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.active && _id == null) {
      // build中にコントローラへ触れないよう、フレーム後に積む。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.active && _id == null) {
          _id = _controller.add(
            () {
              // 戻る要求で外される為、IDは先に手放す。
              _id = null;
              widget.onBack();
            },
            scope: widget.scope,
            onForward: widget.onForward == null
                ? null
                : () => widget.onForward!(),
            layer: widget.layer,
            skipOnSwipe: widget.skipOnSwipe,
          );
        }
      });
    } else if (!widget.active && _id != null) {
      _release();
    }
  }

  void _release() {
    final id = _id;
    _id = null;
    if (id != null) {
      Future<void>.microtask(() => _controller.remove(id));
    }
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 「畳んだ（全画面表示にした）状態」を、戻る操作で元（3ブロック表示）へ
/// 戻せるようにする[BackEntry]（2026-10-12追加）。[progress]（0=開いている、
/// 1=畳み切り）が[threshold]を超えている間だけ有効なエントリになり、戻る要求
/// （ブラウザの戻る・端からの右スワイプ等）で[onBack]を呼ぶ。語らいタブの
/// アイコン＋寄合一覧レイアウト（タブレット）の全画面表示が、会話・寄合の
/// 履歴（[NavHistoryBackEntry]）に含まれず、戻ってもリロード様の再描画だけで
/// 戻れなかった不具合の対応。
class CollapsedBackEntry extends StatelessWidget {
  const CollapsedBackEntry({
    required this.progress,
    required this.onBack,
    required this.child,
    this.scope,
    this.threshold = 0.5,
    super.key,
  });

  final ValueListenable<double> progress;
  final VoidCallback onBack;
  final Widget child;
  final BackScope? scope;
  final double threshold;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: progress,
      child: child,
      builder: (context, value, child) => BackEntry(
        scope: scope,
        active: value > threshold,
        onBack: onBack,
        child: child!,
      ),
    );
  }
}

/// 画面の「現在位置」（[location]）の移り変わりを自動で履歴（[NavHistory]）に
/// 記録し、戻る・進む要求で過去の位置へ[onRestore]する（2026-10-06追加）。
/// 位置が変わった経路（一覧タップ・タブ内の移動・検索ジャンプ等）を問わず、
/// `build`で導出した位置の変化だけを見る為、操作の箇所を個別に触らずに済む。
/// [location]がnullの間は記録しない（位置がまだ確定していない時用）。
/// 復元の途中経過を新しい操作として記録してやり直し分を消さないよう、復元中は
/// 目標位置に着くまで（最大数フレーム）記録を止める。
class NavHistoryBackEntry<T> extends ConsumerStatefulWidget {
  const NavHistoryBackEntry({
    required this.scope,
    required this.location,
    required this.onRestore,
    required this.child,
    this.layer = false,
    super.key,
  });

  final BackScope scope;
  final T? location;
  final void Function(T location) onRestore;
  final Widget child;

  /// trueなら、この履歴をメッセージ画面の上に重なる「層」として登録する
  /// （`BackStackController.closeTopLayer`が1つ戻す対象になる、2026-10-10追加）。
  /// 狭い画面のフルスクリーンのチャット（`/chat/*`）内の寄合の切り替え履歴用。
  final bool layer;

  @override
  ConsumerState<NavHistoryBackEntry<T>> createState() =>
      _NavHistoryBackEntryState<T>();
}

class _NavHistoryBackEntryState<T>
    extends ConsumerState<NavHistoryBackEntry<T>> {
  late final BackStackController _controller = ref.read(
    backStackControllerProvider,
  );
  final NavHistory<T> _history = NavHistory<T>();
  T? _restoreTarget;
  int _restoreFramesLeft = 0;
  int? _entryId;

  void _scheduleRecord() {
    final location = widget.location;
    if (location == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _restoreTarget;
      if (target != null) {
        if (location == target || --_restoreFramesLeft <= 0) {
          _restoreTarget = null;
        }
        return;
      }
      if (_history.push(location)) _controller.clearRedo(widget.scope);
      _syncEntry();
    });
  }

  /// 戻れる間だけ、戻る要求を受けるエントリをコントローラへ登録しておく。
  void _syncEntry() {
    if (_history.canBack && _entryId == null) {
      _entryId = _controller.add(
        () {
          // 戻る要求で既にコントローラから外されている。
          _entryId = null;
          _go(_history.back());
        },
        scope: widget.scope,
        onForward: () => _go(_history.forward()),
        layer: widget.layer,
      );
    } else if (!_history.canBack && _entryId != null) {
      _controller.remove(_entryId!);
      _entryId = null;
    }
  }

  void _go(T? location) {
    if (location == null) return;
    _restoreTarget = location;
    _restoreFramesLeft = 4;
    widget.onRestore(location);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncEntry();
    });
  }

  @override
  void dispose() {
    final id = _entryId;
    _entryId = null;
    if (id != null) {
      Future<void>.microtask(() => _controller.remove(id));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _scheduleRecord();
    return widget.child;
  }
}

/// ホーム画面に置き、ホームを表示している間は常に「ベース」ルートを積んで
/// おく（ブラウザ/Androidの戻るの入口。これより前＝アプリの外へは戻れなく
/// なる）。
class BackBaseGuard extends ConsumerStatefulWidget {
  const BackBaseGuard({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<BackBaseGuard> createState() => _BackBaseGuardState();
}

class _BackBaseGuardState extends ConsumerState<BackBaseGuard> {
  late final BackStackController _controller = ref.read(
    backStackControllerProvider,
  );

  /// Webでは、履歴トークンを「ユーザー操作（クリック・タップ）の中」で積む。
  /// Chromeは、ユーザー操作を伴わずに積まれた履歴エントリを「戻る」で飛ばす
  /// （戻るボタン乗っ取り対策）。起動直後に31個のトークンを自動で積むと、1回の
  /// 戻るで全てがまとめて飛ばされ、トークンが一度に消えて何階層も戻ってしまう
  /// 他、履歴の最初のエントリより前（＝サイトの外）へ出ることがあった
  /// （2026-10-14）。操作の中で積めば、トークン毎に普通のエントリになる。
  bool _waitingForGesture = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_ensure);
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensure());
  }

  void _ensure() {
    if (!mounted) return;
    // 通知はNavigatorの更新中に届くことがある為、フレーム後に積み直す。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _controller.hasBase) return;
      if (kIsWeb) {
        _waitingForGesture = true;
      } else {
        _controller.ensureBase();
      }
    });
  }

  void _onGesture() {
    if (!_waitingForGesture || _controller.hasBase) return;
    _waitingForGesture = false;
    _controller.ensureBase();
  }

  @override
  void dispose() {
    _controller.removeListener(_ensure);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return widget.child;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _onGesture(),
      onPointerUp: (_) => _onGesture(),
      child: widget.child,
    );
  }
}

/// マウスの「戻る」「進む」ボタン（サイドボタン）を[BackStackController]へ
/// つなぐ（2026-10-06追加）。デスクトップのネイティブアプリ専用で、Webでは
/// ブラウザ自身が履歴を操作する（二重に処理しないよう何もしない）。Flutter
/// エンジンはWindows・Linuxでこれらのボタンを[kBackMouseButton]/
/// [kForwardMouseButton]へ割り当てる。子のタップ・スクロール・テキスト選択と
/// 競合しないよう、ヒットテストにだけ参加する`Listener`で押下を見るだけにする。
class MouseBackForwardListener extends ConsumerWidget {
  const MouseBackForwardListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (kIsWeb) return child;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        if (event.kind != PointerDeviceKind.mouse) return;
        final controller = ref.read(backStackControllerProvider);
        if (event.buttons & kBackMouseButton != 0) {
          controller.requestBack();
        } else if (event.buttons & kForwardMouseButton != 0) {
          controller.requestForward();
        }
      },
      child: child,
    );
  }
}
