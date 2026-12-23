import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../l10n/strings.dart';
import '../../models/app_user.dart';
import '../../models/nav_chip_layout.dart';
import '../../providers/account_switcher_providers.dart';
import '../../providers/icon_split_mirrored_provider.dart';
import '../../providers/nav_chip_layout_provider.dart';
import '../../providers/talks_list_layout_style_provider.dart';
import '../../utils/yokocho.dart';
import '../../widgets/chalk_nav_bar.dart';
import '../../widgets/flicker_motion.dart';
import '../../widgets/ios_home_indicator_inset.dart';
import '../../widgets/liquid_chip_highlight.dart';
import '../../widgets/nav_chip.dart';
import '../../widgets/overflow_inset.dart';
import '../../widgets/screen_edge_inset.dart';
import '../chat/talks_tab.dart';

/// ホームの外枠（安全な領域・外周の余白・メニューチップの帯の位置）。ホーム（`HomeScreen`）と、
/// ログイン中の骨組み（[HomeFrameForSkeleton]）が同じ部品を使い、位置が食い違わないようにする
/// （2026-12-23、`home_screen.dart`から切り出した）。

/// タブのアイコン（`HomeTabId`の順）。
const kHomeTabIcons = [
  Icons.forum_outlined,
  Icons.face_outlined,
  Icons.settings_outlined,
  Icons.switch_account_outlined,
  Icons.storefront_outlined,
];

/// [kHomeTabIcons]の各グリフの見た目の密度差を補正する表示サイズ（2026-08-27追加）。
/// face_outlined/settings_outlinedはforum_outlinedよりグリフ内側の余白が大きく同じ24でも
/// 小さく見える為、個別に拡大する。
const kHomeTabIconSizes = [24.0, 28.0, 28.0, 26.0, 26.0];

/// 縦画面で、語らいタブの下余白を外して、画面の下限まで伸ばすか。
bool homeExtendsTalksToBottom(
  BuildContext context,
  WidgetRef ref, {
  required bool isWide,
  required NavChipAlignment chipAlignment,
}) {
  // スマホのアイコン+寄合一覧では、条件を満たす時アイコン列が画面の下限まで伸びる
  // （語らいタブだけ下余白を外す。寄合一覧側の余白は語らいタブが自分で取る）。
  return !isWide &&
      (iconRailExtendsToBottom(
            context,
            style: ref.watch(talksListLayoutStyleProvider),
            mirrored: ref.watch(iconSplitMirroredProvider),
            chipAlignment: chipAlignment,
          ) ||
          // アイコンのみ（標準の1列）は、一覧の中で下の余白を取る。
          standardListExtendsToBottom(
            context,
            style: ref.watch(talksListLayoutStyleProvider),
          ));
}

/// タブの層の中の余白。上下の安全な領域は、層の塗りの内側の、内容だけで空ける。
class HomeTabInsets extends StatelessWidget {
  const HomeTabInsets({
    required this.isWide,
    required this.reachesBottom,
    required this.child,
    super.key,
  });

  final bool isWide;

  /// 下のチップの帯の裏まで内容を伸ばすか。
  final bool reachesBottom;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // 広い画面で、縦のチップ列の幅だけ内容を右へ空ける幅。空けるのは各タブの層の中で、
    // 層そのものは画面の全幅に広げる（2026-12-13、ユーザー指示）。外側を空けて切り抜くと、
    // 切り替えの動く画面や現れる画面の塗りが、チップ列の右端でぱっきり切れて見える。
    const leftInset = kNavChipRailInset - kScreenEdgeInset;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: isWide ? leftInset : 0,
          bottom: isWide || reachesBottom
              ? 0
              : kNavChipSize + kNavChipMargin * 2,
        ),
        child: child,
      ),
    );
  }
}

/// 内容の上に、メニューチップの帯を重ねる。
class HomeFrame extends StatelessWidget {
  const HomeFrame({
    required this.content,
    required this.chips,
    required this.liquidEntries,
    required this.selectedIndex,
    required this.isWide,
    required this.chipLayout,
    required this.wrapStrip,
    this.slidePosition,
    this.bandKey,
    super.key,
  });

  final Widget content;
  final List<Widget> chips;
  final List<LiquidChipEntry> liquidEntries;
  final int? selectedIndex;
  final ValueListenable<double?>? slidePosition;
  final bool isWide;
  final NavChipLayout chipLayout;
  final Key? bandKey;

  /// チップの帯に、なぞりの操作を付ける。
  final Widget Function(Widget child, {required bool vertical}) wrapStrip;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // iPhone・iPadは、下の操作バーの余白を詰める。
      body: IosHomeIndicatorInset(
        // 縦画面は、上下の安全な領域を、ここでは空けない（2026-12-23、ユーザー指示）。タブの層を
        // 画面の上端から下端まで広げ、画面遷移が、時刻・通知の列の背面まで描かれるようにする。
        // 余白は、層の中の内容と、チップの側で取る。
        child: SafeArea(
          top: isWide,
          bottom: isWide,
          // メニューチップ列は、アプリ共通の外周の余白（[ScreenEdgeInset]）を打ち消し、画面の
          // 左端いっぱいに付ける（2026-12-13、ユーザー指示。外周の余白をチップ列に統合する）。
          // 内容は、外周の余白を足し直して、従来の位置のまま。
          child: EdgeToEdge(
            child: Stack(
              children: [
                // 劇画スタイル時のハーフトーン柄・ダイアゴナルアクセントの背景装飾
                // （2026-07-30追加）は、語らいタブ等で中途半端に模様が透けて見える
                // 見た目が良くないとの指摘を受け廃止した（2026-08-04）。背景は
                // テーマの`scaffoldBackgroundColor`（`GekigaColors.background`）
                // による単色の塗り潰しのみにする。
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: kScreenEdgeInset,
                  ),
                  child: content,
                ),
                if (isWide)
                  Positioned(
                    // 外周の余白を左の余白に統合し、画面の左端から[kNavChipMargin]に置く
                    // （2026-12-13、ユーザー指示）。チップは欠けさせない。
                    left: kNavChipMargin,
                    top: 0,
                    bottom: 0,
                    // GestureDetectorをCenterの外側に置くことで、当たり判定を
                    // チップ自体の大きさではなく帯全体（Positionedの領域）に
                    // 広げる。内側だとCenterの中でChild自身のサイズに縮んで
                    // しまい、チップとチップの間の余白でスワイプしても
                    // 反応しなかった。
                    child: wrapStrip(
                      vertical: true,
                      Align(
                        alignment: switch (chipLayout.wideAlignment) {
                          NavChipAlignment.start => Alignment.topCenter,
                          NavChipAlignment.center => Alignment.center,
                          NavChipAlignment.end => Alignment.bottomCenter,
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: kNavChipMargin,
                          ),
                          child: NavChipBand(
                            entries: liquidEntries,
                            selectedIndex: selectedIndex,
                            slidePosition: slidePosition,
                            vertical: true,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (var i = 0; i < chips.length; i++) ...[
                                  if (i > 0)
                                    const SizedBox(height: kNavChipGap),
                                  chips[i],
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: kNavChipMargin,
                    child: SafeArea(
                      top: false,
                      child: wrapStrip(
                        vertical: false,
                        Align(
                          alignment: switch (chipLayout.alignment) {
                            NavChipAlignment.start => Alignment.centerLeft,
                            NavChipAlignment.center => Alignment.center,
                            NavChipAlignment.end => Alignment.centerRight,
                          },
                          child: Padding(
                            // 外周の余白を、帯の左右の余白に統合する。帯は画面の左右の端から
                            // [kNavChipMargin]（2026-12-13、ユーザー指示）。
                            padding: const EdgeInsets.only(
                              left: kNavChipMargin,
                              right: kNavChipMargin,
                            ),
                            // Webの横丁（iframe）が帯の裏まで広がるので、帯の上の操作を
                            // iframeに奪われないようにする（2026-12-08）。
                            // 揺らぎの2枚のラベルは、チップの外へ広がる。`PointerInterceptor`は、自身の
                            // 矩形で子を切り抜くので、矩形を、ラベルの広がり（[FlickerOverlay.overflow]）の
                            // 分だけ広げ、配置は変えない（[OverflowInset]、2026-12-12）。
                            child: OverflowInset(
                              inset: FlickerOverlay.overflow,
                              child: PointerInterceptor(
                                child: Padding(
                                  padding: const EdgeInsets.all(
                                    FlickerOverlay.overflow,
                                  ),
                                  child: NavChipBand(
                                    key: bandKey,
                                    entries: liquidEntries,
                                    selectedIndex: selectedIndex,
                                    slidePosition: slidePosition,
                                    vertical: false,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        for (
                                          var i = 0;
                                          i < chips.length;
                                          i++
                                        ) ...[
                                          if (i > 0)
                                            const SizedBox(width: kNavChipGap),
                                          chips[i],
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ログイン中の骨組みの下地。ホームと同じ外枠に、語らいタブだけを置く。起動直後は常に
/// 語らいなので、語らいを選んだ状態にする。
class HomeFrameForSkeleton extends ConsumerStatefulWidget {
  const HomeFrameForSkeleton({required this.currentUser, super.key});

  final AppUser currentUser;

  @override
  ConsumerState<HomeFrameForSkeleton> createState() =>
      _HomeFrameForSkeletonState();
}

class _HomeFrameForSkeletonState extends ConsumerState<HomeFrameForSkeleton> {
  final _chipKeys = List.generate(kHomeTabIcons.length, (_) => GlobalKey());

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final titles = [
      strings.navTalk,
      strings.navProfile,
      strings.navSettings,
      strings.navAccount,
      strings.navYokocho,
    ];
    final size = MediaQuery.sizeOf(context);
    final isWide = size.width >= kNavChipWideBreakpoint;
    final chipLayout = ref.watch(navChipLayoutProvider);
    final order = visibleNavChipIndexes(
      chipLayout.order,
      showAccount:
          ref.watch(accountTabVisibleProvider) &&
          chipLayout.accountChipEnabled &&
          !isWide,
      showYokocho: yokochoTabAvailable(size) && chipLayout.yokochoChipEnabled,
    );
    final selected = order.indexOf(0);
    return HomeFrame(
      content: HomeTabInsets(
        isWide: isWide,
        reachesBottom: homeExtendsTalksToBottom(
          context,
          ref,
          isWide: isWide,
          chipAlignment: chipLayout.alignment,
        ),
        child: TalksTab(currentUser: widget.currentUser),
      ),
      chips: [
        for (final (n, i) in order.indexed)
          NavChip(
            key: _chipKeys[i],
            ringIndex: n,
            icon: kHomeTabIcons[i],
            iconSize: kHomeTabIconSizes[i],
            label: titles[i],
            selected: i == 0,
            popped: false,
            vertical: isWide,
            onTap: () {},
            liquid: true,
          ),
      ],
      liquidEntries: [
        for (final i in order)
          LiquidChipEntry(
            chipKey: _chipKeys[i],
            icon: kHomeTabIcons[i],
            iconSize: kHomeTabIconSizes[i],
          ),
      ],
      selectedIndex: selected < 0 ? null : selected,
      isWide: isWide,
      chipLayout: chipLayout,
      wrapStrip: (child, {required vertical}) => child,
    );
  }
}
