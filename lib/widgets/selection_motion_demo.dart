import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_ui_style.dart';
import '../providers/app_ui_style_provider.dart';
import '../providers/gekiga_background_color_provider.dart';
import '../providers/selection_motion_provider.dart';
import '../theme/gekiga/gekiga_theme.dart';
import 'chalk_nav_bar.dart' show NavChipBand;
import 'liquid_chip_highlight.dart' show LiquidChipEntry;
import 'nav_chip.dart';

/// 選択の動きの実演（2026-12-10）。設定>使い心地の「選択の動き」の各選択肢の横に置き、
/// その動きで、ホームのメニューチップと同じ部品・アイコンの選択が順に移る様子を繰り返す。
///
/// 設定の値には従わず、[motion]を固定で見せる。選択の動きを読む部品は、全て入れ子の
/// `ProviderScope`で、この動きに差し替える。動画ではないので、録画や素材は要らない。
class SelectionMotionDemo extends StatelessWidget {
  const SelectionMotionDemo({super.key, required this.motion});

  final SelectionMotion motion;

  /// 繰り返しの再生。常に動き続けるので、`pumpAndSettle`で終わりを待つテストは、偽にする。
  @visibleForTesting
  static bool autoplay = true;

  /// 実演の幅と高さ。
  static const double width =
      kNavChipSize * 3 + kNavChipGap * 2 + _barPadding + _bandPadding * 2;
  static const double height = kNavChipSize + _barPadding + _bandPadding * 2;
  static const double _bandPadding = 12;

  /// 囲みの帯が、チップの周りに足す余白（片側6）の両側分。
  static const double _barPadding = 12;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: SizedBox(
          width: width,
          height: height,
          // 選択の動きから導かれる値も、親の値を見ずに、この動きから作り直す。
          child: _DemoGround(
            child: Padding(
              padding: const EdgeInsets.all(_bandPadding),
              child: ProviderScope(
                overrides: [
                  selectionMotionProvider.overrideWith(
                    () => _FixedMotion(motion),
                  ),
                  selectionWaterMotionProvider.overrideWithValue(
                    motion == SelectionMotion.liquid,
                  ),
                  selectionDrawMotionProvider.overrideWithValue(
                    motion == SelectionMotion.draw,
                  ),
                  selectionSlideMotionProvider.overrideWithValue(
                    motion == SelectionMotion.slide,
                  ),
                  navFillOverlayProvider.overrideWithValue(
                    motion == SelectionMotion.liquid ||
                        motion == SelectionMotion.draw ||
                        motion == SelectionMotion.slide,
                  ),
                  navWaterMotionProvider.overrideWithValue(
                    motion == SelectionMotion.liquid,
                  ),
                  navBandMergedProvider.overrideWithValue(
                    motion == SelectionMotion.ring,
                  ),
                  // 衝撃・揺らぎ・劇画の個別の箱も、設定の値ではなく、この実演の動きから決める。
                  // 入れ子の`ProviderScope`は、差し替えていない派生の値を、親（設定の値）から読む。
                  // 派生の値を足したら、ここにも足す（`selection_motion_demo_test.dart`が検出する）。
                  selectionImpactMotionProvider.overrideWithValue(
                    motion == SelectionMotion.impact,
                  ),
                  selectionFlickerProvider.overrideWithValue(
                    motion == SelectionMotion.flicker,
                  ),
                  gekigaBoxedListProvider.overrideWith(
                    (ref) =>
                        ref.watch(appUiStyleProvider) == AppUiStyle.gekiga &&
                        motion != SelectionMotion.ring,
                  ),
                ],
                child: const _DemoChips(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 劇画の実演の下地。実際のメニューチップは背景色の上に載る。白黒の選択肢の箱に直接
/// 載せると、チップの外側の縁が箱と同化するので、背景色を敷く（2026-12-25、ユーザー報告）。
class _DemoGround extends ConsumerWidget {
  const _DemoGround({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isGekigaTheme(context)) return child;
    return ColoredBox(
      color: ref.watch(gekigaBackgroundColorProvider),
      child: child,
    );
  }
}

class _FixedMotion extends SelectionMotionNotifier {
  _FixedMotion(this.fixed);

  final SelectionMotion fixed;

  @override
  SelectionMotion build() => fixed;
}

/// ホームのメニューチップと同じアイコン・大きさ（`HomeScreen._icons`・`_iconSizes`の先頭3つ）。
const _icons = [
  Icons.forum_outlined,
  Icons.face_outlined,
  Icons.settings_outlined,
];
const _iconSizes = [24.0, 28.0, 28.0];

class _DemoChips extends StatefulWidget {
  const _DemoChips();

  @override
  State<_DemoChips> createState() => _DemoChipsState();
}

class _DemoChipsState extends State<_DemoChips> {
  int _selected = 0;
  Timer? _timer;
  final _keys = List.generate(_icons.length, (_) => GlobalKey());

  @override
  void initState() {
    super.initState();
    // 動きが見える間隔で、選択を順に移す。端末の「動きを減らす」にも、アニメーションの
    // 設定にも関わらず動く（選択の動きは、常に動く扱い）。
    if (!SelectionMotionDemo.autoplay) return;
    _timer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      if (!mounted) return;
      setState(() => _selected = (_selected + 1) % _icons.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ホームのメニューチップの帯と同じ部品（[NavChipBand]・[NavChip]）をそのまま使う。
    // 選択色・アイコンの色（囲みの丸が重なる割合で変える）も、実物と同じになる。
    final chips = [
      for (var i = 0; i < _icons.length; i++)
        NavChip(
          key: _keys[i],
          icon: _icons[i],
          iconSize: _iconSizes[i],
          label: '',
          selected: _selected == i,
          popped: false,
          vertical: false,
          onTap: () {},
          liquid: true,
          ringIndex: i,
        ),
    ];
    return Align(
      alignment: Alignment.centerLeft,
      child: NavChipBand(
        entries: [
          for (var i = 0; i < _icons.length; i++)
            LiquidChipEntry(
              chipKey: _keys[i],
              icon: _icons[i],
              iconSize: _iconSizes[i],
            ),
        ],
        selectedIndex: _selected,
        vertical: false,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < chips.length; i++) ...[
              if (i > 0) const SizedBox(width: kNavChipGap),
              chips[i],
            ],
          ],
        ),
      ),
    );
  }
}
