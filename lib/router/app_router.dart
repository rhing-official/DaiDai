import '../widgets/preserved_motion.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode, kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/call/urgent_call.dart';
import '../features/call/pinned_call_overlay.dart';
import '../features/admin/admin_gate.dart';
import '../features/not_found/not_found_screen.dart';
import '../features/app_gate.dart';
import '../features/auth/auth_gate.dart';
import '../features/call/active_call_session.dart';
import '../features/call/call_mini_flight.dart';
import '../features/call/call_screen.dart';
import '../features/call/group_call_screen.dart';
import '../features/board/board_screen.dart';
import '../features/notice/notice_screen.dart';
import '../features/chat/chat_panes.dart';
import '../features/chat/join_group_screen.dart';
import '../features/chat/notification_chat_opener.dart';
import '../features/chat/talks_search_screen.dart';
import '../features/guide/tutorial/practice_home.dart';
import '../features/guide/tutorial/tutorial_stage_screen.dart';
import '../features/profile/invite_screen.dart';
import '../models/app_user.dart';
import '../models/call.dart';
import '../models/direct_message.dart';
import '../models/group.dart';
import '../l10n/strings.dart';
import '../providers/chat_navigation_providers.dart';
import '../providers/repository_providers.dart';
import '../theme/motion.dart';
import '../utils/auto_dismiss_banner.dart';
import '../utils/platform_info.dart';
import '../widgets/interactive_swipe_back.dart';
import '../widgets/slide_drilldown.dart';
import 'back_stack.dart';

/// 語らい系の画面遷移をURL付きのブラウザ履歴に載せる為のルーター。
/// これによりブラウザ/マウスの「戻る」「進む」がアプリ内の画面遷移と対応する
/// （素朴なNavigator.pushだけだとWebでは履歴に乗らず、「戻る」でサイトごと
/// 離脱してしまうため導入した）。
///
/// 画面間で受け渡すデータ（DirectMessage・Groupなど）はURLに載せず、
/// go_routerの`extra`で渡す。そのためブラウザの直接URL入力や
/// リロードからの復元は現状未対応（フェーズ1のスコープ外）。
class DmChatArgs {
  const DmChatArgs({
    required this.currentUser,
    required this.dm,
    required this.roomId,
    required this.roomName,
    this.showRoomTabBar = true,
    this.enterFromRight = false,
    this.instant = false,
  });
  final AppUser currentUser;
  final DirectMessage dm;
  final String roomId;
  final String roomName;

  /// AppBar直下に寄合の横スクロールタブバー（`RoomTabBar`）を表示するか
  /// （2026-09-11追加）。縦表示のアイコン＋寄合一覧レイアウト
  /// （`TalksListLayoutStyle.iconSplit`）の寄合一覧から遷移してきた場合は、
  /// 既にそちらで寄合を選んで来ているためfalseにして重複表示を避ける
  /// （`talks_tab.dart`の`_DmDetailWithRooms.openRoomFullscreen`参照）。
  final bool showRoomTabBar;

  /// trueなら入場アニメーションを画面右外からのスライドイン（既定の
  /// `slideDetailPage`の演出）にする（2026-09-11追加、2026-09-12に
  /// 語らい一覧からの通常遷移にも適用範囲を拡大）。右スワイプで戻る動き
  /// （`InteractiveSwipeBackTransition`）と対称に見えるようにするため
  /// （`talks_tab.dart`の`_openDirectMessage`/`openRoomFullscreen`参照）。
  /// falseなら旧来の`buildPopSlideTransition`（フェード＋下からのポップ
  /// 演出）のまま（部屋作成直後の自動遷移等、一覧からの遷移ではない経路が
  /// 引き続き使う）。[instant]がtrueの場合はこの値は無視される。
  final bool enterFromRight;

  /// trueの場合、入場アニメーション自体を行わず即時表示する
  /// （2026-09-14追加）。寄合一覧上の左スワイプで指の動きに追従する
  /// プレビュー（`talks_tab.dart`の`_SwipeToOpenRoomPreview`）が既に
  /// 「開き切った」見た目までドラッグで表示し終えた直後にこの遷移を行う
  /// 場合に使う。既にプレビューで同じ絵が見えている為、ここで通常の
  /// スライドインを再生すると二重にアニメーションして見えてしまうため。
  final bool instant;
}

class GroupChatArgs {
  const GroupChatArgs({
    required this.currentUser,
    required this.group,
    required this.roomId,
    required this.roomName,
    this.showRoomTabBar = true,
    this.enterFromRight = false,
    this.instant = false,
  });
  final AppUser currentUser;
  final Group group;
  final String roomId;
  final String roomName;

  /// [DmChatArgs.showRoomTabBar]と同じ理由（2026-09-11追加）。
  final bool showRoomTabBar;

  /// [DmChatArgs.enterFromRight]と同じ理由（2026-09-11追加）。
  final bool enterFromRight;

  /// [DmChatArgs.instant]と同じ理由（2026-09-14追加）。
  final bool instant;
}

/// 談論の全画面（`/chat/board`、狭い画面、2026-12-02）。
class BoardArgs {
  const BoardArgs({
    required this.currentUser,
    required this.isDm,
    required this.parentId,
    required this.boardId,
    required this.canManage,
    required this.allMemberIds,
  });
  final AppUser currentUser;
  final bool isDm;

  /// 広場のid、または一対のid。
  final String parentId;
  final String boardId;
  final bool canManage;
  final List<String> allMemberIds;
}

/// お触れの全画面（`/chat/notice`、狭い画面、2026-12-03）。
class NoticeArgs {
  const NoticeArgs({
    required this.currentUser,
    this.group,
    this.dmId,
    required this.noticeId,
  });
  final AppUser currentUser;

  /// 広場は[group]、一対は[dmId]。
  final Group? group;
  final String? dmId;
  final String noticeId;
}

class CallArgs {
  const CallArgs({
    required this.call,
    required this.isCaller,
    required this.currentUserId,
  });
  final Call call;
  final bool isCaller;
  final String currentUserId;
}

class GroupCallArgs {
  const GroupCallArgs({
    required this.groupCallId,
    required this.groupId,
    required this.currentUser,
    required this.isVideo,
  });
  final String groupCallId;
  final String groupId;
  final AppUser currentUser;
  final bool isVideo;
}

/// いま一番上に、全画面のメッセージ画面（`/chat/*`、スマホで`push`されたもの）が開いているか
/// （2026-11-06）。`currentConfiguration.uri`は`push`した（命令的な）ルートを反映しない
/// （go_routerの仕様）ため、一番上のマッチの`matchedLocation`を見る。
bool isFullscreenChatOpen(GoRouter router) {
  final top = router.routerDelegate.currentConfiguration.lastOrNull;
  return top?.matchedLocation.startsWith('/chat/') ?? false;
}

/// [goRouterProvider]が構築した`GoRouter`インスタンスへの参照。Riverpodの
/// `ref`を持たない場所（`push_notifications.dart`の通知タップハンドラ等）
/// から画面遷移する為に使う（2026-09-02追加）。Providerは遅延初期化だが、
/// `MaterialApp.router`が起動時に`goRouterProvider`を読むため、通知タップが
/// 起こり得るタイミングには必ず埋まっている。
final Map<String, AnimationStatus> _diagRouteStatus = {};

GoRouter? globalRouter;

/// [globalRouter]と同じく、`ref`を持たない場所（通知タップのハンドラ）から戻る履歴の
/// 制御を触るための参照（2026-11-12）。
BackStackController? globalBackStack;

final goRouterProvider = Provider<GoRouter>((ref) {
  late final GoRouter router;

  // PageRoute（既定でopaque: true）は、遷移完了後は背後のルートを
  // ビルド・ペイントしなくなる最適化が働く。インタラクティブな戻る
  // スワイプで背後の画面を実際に見せるには、このopaque最適化自体を
  // 無効化する必要がある（Route自身のAnimationControllerをドラッグで
  // 動かさない限り、Transform.translateで見た目だけ動かしても背後は
  // 描画されないまま。2026-09-07判明、詳細は日記参照）。go_routerの
  // `builder:`（既定でopaque:trueのPageになる）ではなく`pageBuilder:`で
  // `CustomTransitionPage(opaque: false, ...)`を返すことで対応する。
  // 入場アニメーションは[transition]で選べ、既定は画面右外からの
  // スライドイン（`buildSlideInFromRightTransition`）。
  // 寄合一覧の左スワイプで開く本物のメッセージ画面は、開き切るまで透明にしておく
  // （`chatOpenHold`）。透明の間も画面は作られ、読み込みが進む。
  Widget _holdWhileOpening(Widget child) => ValueListenableBuilder<bool>(
    valueListenable: chatOpenHold,
    child: child,
    builder: (context, hold, child) => IgnorePointer(
      ignoring: hold,
      child: Opacity(opacity: hold ? 0 : 1, child: child),
    ),
  );

  Page<void> opaqueFalsePage(
    GoRouterState state,
    Widget child, {
    Widget Function(Animation<double>, Widget) transition =
        buildSlideInFromRightTransition,
    Duration transitionDuration = const Duration(milliseconds: 300),
  }) => AppTransitionPage<void>(
    key: state.pageKey,
    opaque: false,
    // 描きは、ペンの往復が見える長さにする（2026-11-28）。
    transitionDuration: activeSlideTransitionStyle.usesDraw
        ? drawSlideDuration
        : transitionDuration,
    reverseTransitionDuration: activeSlideTransitionStyle.usesDraw
        ? drawSlideDuration
        : transitionDuration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      // 診断ログ（debugのみ、2026-11-12。画面が見えないのにタッチが効く状態の切り分け用）。
      // 遷移アニメーションの状態が変わった時だけ出す。
      if (kDebugMode) {
        final key = '${state.pageKey}';
        final status = animation.status;
        if (_diagRouteStatus[key] != status) {
          _diagRouteStatus[key] = status;
          debugPrint(
            '[DIAG-ROUTE] ${state.matchedLocation} status=$status '
            'value=${animation.value.toStringAsFixed(2)}',
          );
        }
      }
      return transition(animation, child);
    },
    child: child,
  );

  // pushで開く画面向けの共通ヘルパー（旧`interactiveChatSwipeBack`/
  // `slideInChatFromRight`/`swipeBack`を統合、2026-09-12）。右スワイプでの
  // インタラクティブな「戻る」（`InteractiveSwipeBackTransition`、指の位置に
  // リアルタイムに追従し途中で離すとキャンセル出来るジェスチャー。左スワイプ
  // での「戻る」は誤操作につながるため2026-09-10に廃止済み）を必ず適用し、
  // 入場アニメーションのみ[transition]で選べる。通話画面（/call・
  // /group-call）は誤スワイプでの離脱・切断事故を避けるため対象外にしている。
  Page<void> slideDetailPage(
    GoRouterState state,
    Widget child, {
    Widget Function(Animation<double>, Widget) transition =
        buildSlideInFromRightTransition,
    bool Function()? consumeBack,
    // 裏打ちの上に背景の粒子を重ねるか（メッセージ画面と看板、2026-12-08）。
    bool particles = false,
  }) => opaqueFalsePage(
    state,
    InteractiveSwipeBackTransition(
      onBack: () {
        if (router.canPop()) router.pop();
      },
      // 全画面のメッセージ画面は、`onExit`が上の層（寄合の切り替えの履歴・カレンダー等）を
      // 先に閉じてpopを止める。止められた後に画面が右へ消えたまま固まらないよう、指を
      // 離した時に先に層を閉じて、画面を元の位置へ戻す（2026-11-15）。
      consumeBack: consumeBack,
      // Androidのシステムの戻る（戻るボタン・戻るジェスチャー）は、右スワイプと同じく、上の層を
      // 先に閉じ、無ければこの画面を閉じて一覧へ戻す。ルーター任せだと何も起きないことがあった為、
      // 画面側で確実に受ける（Webはブラウザの履歴で処理するため対象外）。
      // チョーク・背景画像の意匠は画面の塗りが透明で、下の画面が透けるため、不透明に裏打ちする。
      child: consumeBack == null || kIsWeb
          ? OpaqueScreenBackdrop(particles: particles, child: child)
          : BackButtonListener(
              onBackButtonPressed: () async {
                if (consumeBack()) return true;
                if (router.canPop()) {
                  router.pop();
                  return true;
                }
                return false;
              },
              child: OpaqueScreenBackdrop(particles: particles, child: child),
            ),
    ),
    transition: transition,
  );

  // 発信側は、モバイルのみ全画面の/callへpushする。PCでは全画面ルートを
  // 使わず、通話セッションを直接開始するだけにする（2026-08-19変更）。
  // 発信者は既にその会話のメッセージ画面を見ている為、以後は
  // 以後は`CallOverlay`が今の画面の上に通話画面を重ねて表示する。
  Future<void> startCall(
    BuildContext context,
    AppUser currentUser,
    DirectMessage dm, {
    bool isVideo = false,
    String? roomId,
    bool urgent = false,
  }) async {
    // 緊急の発信（長押し）は、初めて使う時に確認する（2026-11-25）。
    if (urgent &&
        !await confirmUrgentCall(context, ref.read(appStringsProvider)))
      return;
    if (!context.mounted) return;
    // 通話は寄合ごとに別々で、同時に入れるのは1つだけ（2026-12-06）。同じ寄合の通話中なら
    // 進行中の通話画面を開き直し、別の通話中なら切り替える確認を出す（黙って切らない）。
    final ongoing = ref.read(activeCallSessionProvider);
    final hasOngoing = ongoing != null && !ongoing.hasEnded;
    if (hasOngoing &&
        ongoing is OneToOneCallSession &&
        ongoing.call.dmId == dm.dmId &&
        ongoing.call.roomId == roomId) {
      reopenActiveCall(ref.read, ongoing);
      return;
    }
    if (hasOngoing) {
      if (!await confirmSwitchCall(context, ref.read(appStringsProvider)))
        return;
      await ref.read(activeCallSessionProvider.notifier).endForSwitch(ongoing);
      if (!context.mounted) return;
    }
    final callRepository = ref.read(callRepositoryProvider);
    final other = AppUser(
      userId: dm.otherUserId(currentUser.userId),
      rhingSeed: dm.otherRhingSeed(currentUser.userId),
    );
    // 相手が既に一対の通話中なら、呼び出し音を鳴らさずその場で知らせる（2026-11-23）。
    final busyCalls = await callRepository.findActiveCallsFor(other.userId);
    if (anyOneToOneCallLive(busyCalls, DateTime.now())) {
      final overlay = context.mounted ? Overlay.maybeOf(context) : null;
      if (overlay != null) {
        showAutoDismissBannerIn(
          overlay,
          message: ref.read(appStringsProvider).callCalleeBusy,
        );
      }
      return;
    }
    final call = await callRepository.createCall(
      caller: currentUser,
      callee: other,
      dmId: dm.dmId,
      isVideo: isVideo,
      roomId: roomId,
      urgent: urgent,
    );
    // セッションは先に作っておく（2026-11-23、画面遷移の前。モバイルで
    // `/call`をpushした直後の`CallScreen.initState`内で作ると、ウィジェット
    // 構築中の書き込みになりRiverpodの「ビルド中にプロバイダーを変更
    // しようとした」というエラーで落ちる。`startOneToOne`は同じ通話になら
    // 冪等なので、ここで作っておけば`initState`側は既存のセッションを
    // 読むだけになり安全）。
    ref
        .read(activeCallSessionProvider.notifier)
        .startOneToOne(
          call: call,
          isCaller: true,
          callRepository: callRepository,
        );
    if (isMobileCallPlatform) {
      router.push(
        '/call',
        extra: CallArgs(
          call: call,
          isCaller: true,
          currentUserId: currentUser.userId,
        ),
      );
    }
  }

  final backStack = ref.read(backStackControllerProvider);
  // `extra`はブラウザの進むで失われる為、最後に開いたチャット画面の引数を
  // メモリに覚えておき、進むでメッセージ画面を復元出来るようにする
  // （2026-10-07追加。リロードでは消えるので、その場合は下のredirectでホームへ）。
  DmChatArgs? lastDmArgs;
  GroupChatArgs? lastGroupArgs;
  BoardArgs? lastBoardArgs;
  NoticeArgs? lastNoticeArgs;
  router = GoRouter(
    initialLocation: '/',
    observers: [BackStackObserver(backStack)],
    // 未定義のURLは「404 美術館」を表示する（2026-10-10追加）。
    errorBuilder: (context, state) => const NotFoundScreen(),
    // リロード・進むボタンで、有効な履歴エントリの無い`/_b/*`（戻る操作用の
    // 透明ルート、`BackStackController`参照）に来た場合はホームへ戻す。
    redirect: (context, state) {
      final path = state.uri.path;
      if (path.startsWith('/_b/')) {
        final id = int.tryParse(path.substring(4));
        if (id == null || !backStack.isLive(id)) return '/';
      }
      // `extra`（引数）はメモリ上のみで、ブラウザの進む・リロードでは失われる。
      // nullのまま`state.extra!`で例外にならないよう、ホームへ戻す
      // （2026-10-06追加）。
      if (path == '/chat/dm' && state.extra == null && lastDmArgs == null) {
        return '/';
      }
      if (path == '/chat/group' &&
          state.extra == null &&
          lastGroupArgs == null) {
        return '/';
      }
      if (path == '/chat/board' &&
          state.extra == null &&
          lastBoardArgs == null) {
        return '/';
      }
      if (path == '/chat/notice' &&
          state.extra == null &&
          lastNoticeArgs == null) {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/_b/:id',
        // 戻る操作でこのページが消える前に、重なっているダイアログ・ビューア・層を
        // 1階層だけ閉じ、閉じたら消失を中止する（`BackStackController.interceptTokenExit`）。
        onExit: (context, state) => !backStack.interceptTokenExit(),
        pageBuilder: (context, state) => BackPage(
          id: int.parse(state.pathParameters['id']!),
          key: state.pageKey,
        ),
      ),
      GoRoute(
        path: '/',
        pageBuilder: (context, state) =>
            AppMaterialPage<void>(key: state.pageKey, child: const AppGate()),
      ),
      GoRoute(
        path: '/chat/dm',
        // 戻る（ブラウザ・Androidのシステム戻る・マウスの戻る）でこのルートが
        // 消える前に、開いているポップアップ・画像/動画ビューア・カレンダー・
        // ノート・アルバム等の層があれば、それを1つだけ閉じて寄合に留まる
        // （2026-10-06追加、2026-10-07に層（`BackEntry.layer`）まで拡張。
        // `BackStackController.closeTopLayer`）。
        onExit: (context, state) => !backStack.closeTopLayer(),
        pageBuilder: (context, state) {
          final args = (state.extra as DmChatArgs?) ?? lastDmArgs!;
          lastDmArgs = args;
          final pane = DmChatPane(
            currentUser: args.currentUser,
            dm: args.dm,
            roomId: args.roomId,
            roomName: args.roomName,
            onCallPressed: (roomId) =>
                startCall(context, args.currentUser, args.dm, roomId: roomId),
            onVideoCallPressed: (roomId) => startCall(
              context,
              args.currentUser,
              args.dm,
              isVideo: true,
              roomId: roomId,
            ),
            onUrgentCallPressed: (roomId) => startCall(
              context,
              args.currentUser,
              args.dm,
              roomId: roomId,
              urgent: true,
            ),
            onUrgentVideoCallPressed: (roomId) => startCall(
              context,
              args.currentUser,
              args.dm,
              isVideo: true,
              roomId: roomId,
              urgent: true,
            ),
            showRoomTabBar: args.showRoomTabBar,
          );
          if (args.instant) {
            return slideDetailPage(
              state,
              pane,
              consumeBack: backStack.closeTopLayer,
              particles: true,
              transition: (animation, child) => _holdWhileOpening(child),
            );
          }
          return args.enterFromRight
              ? slideDetailPage(
                  state,
                  pane,
                  consumeBack: backStack.closeTopLayer,
                  particles: true,
                )
              : slideDetailPage(
                  state,
                  pane,
                  consumeBack: backStack.closeTopLayer,
                  particles: true,
                  transition: buildPopSlideTransition,
                );
        },
      ),
      GoRoute(
        // お触れの全画面（2026-12-03）。談論・寄合と同じく右からスライドして入り、右スワイプで戻る。
        path: '/chat/notice',
        onExit: (context, state) => !backStack.closeTopLayer(),
        pageBuilder: (context, state) {
          final args = (state.extra as NoticeArgs?) ?? lastNoticeArgs;
          if (args == null) {
            return slideDetailPage(
              state,
              const SizedBox.shrink(),
              consumeBack: backStack.closeTopLayer,
            );
          }
          lastNoticeArgs = args;
          return slideDetailPage(
            state,
            NoticeScreen(
              noticeId: args.noticeId,
              group: args.group,
              dmId: args.dmId,
              currentUser: args.currentUser,
            ),
            consumeBack: backStack.closeTopLayer,
          );
        },
      ),
      GoRoute(
        // 談論（プロジェクトボード）の全画面（2026-12-02）。寄合と同じく右からスライドして入る。
        path: '/chat/board',
        onExit: (context, state) => !backStack.closeTopLayer(),
        pageBuilder: (context, state) {
          final args = (state.extra as BoardArgs?) ?? lastBoardArgs;
          if (args == null) {
            return slideDetailPage(
              state,
              const SizedBox.shrink(),
              consumeBack: backStack.closeTopLayer,
              particles: true,
            );
          }
          lastBoardArgs = args;
          return slideDetailPage(
            state,
            BoardScreen(
              boardId: args.boardId,
              isDm: args.isDm,
              parentId: args.parentId,
              currentUser: args.currentUser,
              canManage: args.canManage,
              allMemberIds: args.allMemberIds,
            ),
            consumeBack: backStack.closeTopLayer,
            particles: true,
          );
        },
      ),
      GoRoute(
        path: '/chat/group',
        // 戻る（ブラウザ・Androidのシステム戻る・マウスの戻る）でこのルートが
        // 消える前に、開いているポップアップ・画像/動画ビューア・カレンダー・
        // ノート・アルバム等の層があれば、それを1つだけ閉じて寄合に留まる
        // （2026-10-06追加、2026-10-07に層（`BackEntry.layer`）まで拡張。
        // `BackStackController.closeTopLayer`）。
        onExit: (context, state) => !backStack.closeTopLayer(),
        pageBuilder: (context, state) {
          final args = (state.extra as GroupChatArgs?) ?? lastGroupArgs!;
          lastGroupArgs = args;
          final pane = GroupChatPane(
            currentUser: args.currentUser,
            group: args.group,
            roomId: args.roomId,
            roomName: args.roomName,
            showRoomTabBar: args.showRoomTabBar,
          );
          if (args.instant) {
            return slideDetailPage(
              state,
              pane,
              consumeBack: backStack.closeTopLayer,
              particles: true,
              transition: (animation, child) => _holdWhileOpening(child),
            );
          }
          return args.enterFromRight
              ? slideDetailPage(
                  state,
                  pane,
                  consumeBack: backStack.closeTopLayer,
                  particles: true,
                )
              : slideDetailPage(
                  state,
                  pane,
                  consumeBack: backStack.closeTopLayer,
                  particles: true,
                  transition: buildPopSlideTransition,
                );
        },
      ),
      GoRoute(
        // モバイル（スマホ・タブレット）＋アイコン＋寄合一覧レイアウト
        // （`TalksListLayoutStyle.iconSplit`）専用の語らい検索フルページ
        // （2026-09-12追加、2026-10-12にタブレットも対象へ拡大）。112px幅の
        // アイコン列内ではインラインの検索結果表示が窮屈なための別ページ化。
        // それ以外（標準レイアウト・コンピューター全般）は`talks_tab.dart`の
        // インライン検索のまま（`TalksSearchScreen`のdocコメント参照）。
        path: '/talks/search',
        pageBuilder: (context, state) => slideDetailPage(
          state,
          TalksSearchScreen(currentUser: state.extra! as AppUser),
        ),
      ),
      GoRoute(
        // 操作を促す使い方ガイド（縁結び）の専用ルート（2026-10-17追加）。ユーザーの
        // 今の画面の上に練習用のホーム（本物の画面＋偽のデータ）を全画面で開き、ガイドを終えると閉じて
        // 元の画面に戻る（`TutorialStageScreen`参照）。
        path: '/guide/practice',
        // 練習用の画面はスライドではなく、じわじわと浮かび上がらせる。
        pageBuilder: (context, state) => opaqueFalsePage(
          state,
          AuthGate(
            builder: (context, currentUser) =>
                const TutorialStageScreen(child: PracticeHome()),
          ),
          transition: (animation, child) => FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            ),
            child: child,
          ),
          transitionDuration: const Duration(milliseconds: 700),
        ),
      ),
      GoRoute(
        path: '/invite/:rhingSeed',
        pageBuilder: (context, state) => slideDetailPage(
          state,
          InviteScreen(rhingSeed: state.pathParameters['rhingSeed']!),
        ),
      ),
      GoRoute(
        // 外部アプリのプレビューのキャッシュ回避用に、末尾へカードの版識別子を
        // 付けたURL（enmusubi_page.dart参照）。ルーティングとしては`:rhingSeed`のみ使う。
        path: '/invite/:rhingSeed/:version',
        pageBuilder: (context, state) => slideDetailPage(
          state,
          InviteScreen(rhingSeed: state.pathParameters['rhingSeed']!),
        ),
      ),
      GoRoute(
        // 広場の招待リンク（2026-12-04）。tokenごとに期限・回数・無効化を持つ。
        path: '/g/:token',
        pageBuilder: (context, state) => slideDetailPage(
          state,
          JoinGroupScreen(token: state.pathParameters['token']!),
        ),
      ),
      GoRoute(
        // 廃止した固定の招待リンク（`/join/:groupId[/:cacheBust]`）。開いた人には、
        // 使えなくなったことと、新しいリンクを頼む案内を出す。
        path: '/join/:groupId',
        pageBuilder: (context, state) =>
            slideDetailPage(state, const JoinGroupScreen(legacyLink: true)),
      ),
      GoRoute(
        path: '/join/:groupId/:cacheBust',
        pageBuilder: (context, state) =>
            slideDetailPage(state, const JoinGroupScreen(legacyLink: true)),
      ),
      GoRoute(
        path: '/call',
        pageBuilder: (context, state) {
          final args = state.extra! as CallArgs;
          return callPage(
            key: state.pageKey,
            child: CallScreen(
              call: args.call,
              isCaller: args.isCaller,
              currentUserId: args.currentUserId,
            ),
          );
        },
      ),
      GoRoute(
        path: '/group-call',
        pageBuilder: (context, state) {
          final args = state.extra! as GroupCallArgs;
          return callPage(
            key: state.pageKey,
            child: GroupCallScreen(
              groupCallId: args.groupCallId,
              groupId: args.groupId,
              currentUser: args.currentUser,
              isVideo: args.isVideo,
            ),
          );
        },
      ),
      GoRoute(
        // 運営向け管理画面（隠しルート、2026-08-12新設）。通常のナビゲーション
        // からは導線を出さず、URLを直接開いた場合のみ到達する。AuthGateで
        // 通常のDaiDaiサインインを要求した上で、AdminGateが管理者クレームを
        // 確認する（未サインインでは管理者判定に届かせない）。
        path: '/admin',
        // 右スワイプで戻る動き（slideDetailPage）は付けない（2026-11-07）。
        pageBuilder: (context, state) => opaqueFalsePage(
          state,
          AuthGate(
            builder: (context, currentUser) =>
                AdminGate(currentUser: currentUser),
          ),
        ),
      ),
      GoRoute(
        // プッシュ通知タップ用のディープリンク（2026-09-02追加）。既存の
        // `/chat/dm`（extraベース）とは別ルート。IDのみから会話を復元する
        // 詳細は`NotificationChatOpener`参照。
        path: '/chat/dm/:dmId',
        // NotificationChatOpenerが内部で既にInteractiveSwipeBackTransitionを
        // 組み込み済みの為、ここではopaque:falseのPage化のみ行う。
        pageBuilder: (context, state) => opaqueFalsePage(
          state,
          AuthGate(
            builder: (context, currentUser) => NotificationChatOpener(
              currentUser: currentUser,
              isDm: true,
              conversationId: state.pathParameters['dmId']!,
              roomId: state.uri.queryParameters['roomId'],
              recipientId: state.uri.queryParameters['recipientId'],
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/chat/group/:groupId',
        pageBuilder: (context, state) => opaqueFalsePage(
          state,
          AuthGate(
            builder: (context, currentUser) => NotificationChatOpener(
              currentUser: currentUser,
              isDm: false,
              conversationId: state.pathParameters['groupId']!,
              roomId: state.uri.queryParameters['roomId'],
              recipientId: state.uri.queryParameters['recipientId'],
            ),
          ),
        ),
      ),
    ],
  );

  backStack.attach(push: (id) => router.push('/_b/$id'));

  globalRouter = router;
  globalBackStack = backStack;
  return router;
});
