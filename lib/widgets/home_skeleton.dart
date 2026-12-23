import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/guide/tutorial/practice_home.dart';
import '../models/app_ui_style.dart';
import '../providers/app_ui_style_provider.dart';
import '../providers/talk_shape_cache_provider.dart';
import '../theme/backdrop_base.dart';
import 'skeletonized.dart';

/// 本物の語らい一覧のホームを、透明で描き、文字・画像を type reveal の棒に変えた骨組み
/// （2026-12-10）。[HomeSkeleton]と、設定の適用中の覆い（`ApplySkeleton`）が使う。
/// 棒を拾えるまでの間は、[fallback]を出す。
class HomeShapedSkeleton extends ConsumerWidget {
  const HomeShapedSkeleton({this.fallback, super.key});

  final Widget? fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      type: MaterialType.transparency,
      child: Skeletonized(
        color: Theme.of(context).colorScheme.onSurface,
        fallback: fallback,
        squareShapes: ref.watch(appUiStyleProvider) == AppUiStyle.gekiga,
        // UIスタイルが変わる間、同じ木のまま作り替えると、一覧の項目のGlobalKeyが古い木と
        // 新しい木で重なる。スタイルごとに作り直し、キーを重ねない。
        child: PracticeHome(
          key: ValueKey(ref.watch(appUiStyleProvider)),
          focus: PracticeFocus.talksList,
          topPadding: 0,
          // 前回と同じ件数と呼び名の幅で出す。記録が無い時は、画面が埋まる件数。
          skeletonNameLengths:
              ref.read(talkShapeCacheProvider).read() ??
              List.filled(
                (MediaQuery.sizeOf(context).height / 64).ceil(),
                kSkeletonNameLength,
              ),
        ),
      ),
    );
  }
}

/// ホーム画面の形をした読み込み中のスケルトン（2026-11-12）。アカウントの追加・切り替えの
/// 直後に、住人データを読み込む間、読み込みが進んでいることが分かるように出す。
/// 2026-12-10に、手描きの点滅から、本物の語らい一覧から作る type reveal の骨組みへ替えた。
/// 2026-12-23から、本物のホームと同じ外枠で、前回の件数と呼び名の幅の一対を並べる。
class HomeSkeleton extends StatefulWidget {
  const HomeSkeleton({super.key, this.delay = Duration.zero});

  /// 出すまでの待ち時間（2026-12-01）。一瞬で終わる読み込みでは、ちらつかないよう、この間は
  /// 背景だけを出す。ログイン中の読み込みでは、語らいの一覧の形のこれを、スピナーの代わりに出す。
  final Duration delay;

  @override
  State<HomeSkeleton> createState() => _HomeSkeletonState();
}

class _HomeSkeletonState extends State<HomeSkeleton> {
  Timer? _timer;
  late bool _visible = widget.delay == Duration.zero;

  @override
  void initState() {
    super.initState();
    if (!_visible) {
      _timer = Timer(widget.delay, () {
        if (mounted) setState(() => _visible = true);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 待ち時間の間と、棒を拾うまでの間は、背景だけ。
    return Scaffold(
      backgroundColor: Theme.of(context).opaqueScaffoldBackground,
      body: _visible ? const HomeShapedSkeleton() : const SizedBox.expand(),
    );
  }
}
