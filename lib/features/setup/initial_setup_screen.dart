import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/strings.dart';
import '../../l10n/taste_quiz_strings.dart';
import '../../models/app_ui_style.dart';
import '../../providers/kiwami_providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/block/block_theme.dart';
import '../../theme/chalk/chalk_theme.dart';
import '../../models/font_design.dart';
import '../../theme/backdrop_base.dart';
import '../../theme/gekiga/gekiga_colors.dart';
import '../../theme/gekiga/gekiga_theme.dart';
import '../../widgets/gekiga/gekiga_rect_box.dart';
import '../../widgets/glass/glass_surface.dart';
import '../../theme/glass/glass_theme.dart';
import '../../theme/kinari/kinari_theme.dart';
import '../../theme/slant/slant_theme.dart';
import '../../providers/background_particles_provider.dart';
import '../../utils/platform_info.dart';
import '../../widgets/apply_skeleton.dart';
import '../../widgets/background_particles.dart';
import '../../widgets/toggles/app_radio.dart' show AppRadioMark;
import '../../widgets/fixed_font_theme.dart';
import '../guide/tutorial/practice_home.dart';
import '../settings/settings_tab.dart' show TextSizeFolder;
import 'taste_quiz.dart';
import 'taste_snapshot.dart';

/// 好みから設定を作る画面（2026-12-10）。初回の初期設定と、設定からの再実行で、同じ画面を使う。
///
/// 2026-10-31に作った、固定の3プリセットと設定そのものを順に見せる初期設定を、好みの質問に
/// 作り直した。背景に練習用のホーム（[PracticeHome]、操作不可）を見せ、パネルで答える。
/// 答えは溜めておき、最後に1回だけ、全設定へ書く。書いた結果は、背景のホームで確かめられる。
/// 文字の大きさだけは、設定と同じバー（[TextSizeFolder]）で、その場に反映する。
/// 始めた時点の設定は端末に控え（[TasteSnapshot]）、やめた時と、やり直し・元に戻す時に使う。
class InitialSetupScreen extends ConsumerStatefulWidget {
  const InitialSetupScreen({
    required this.onCompleted,
    this.userId,
    this.initialKiwami = false,
    this.closable = false,
    this.previewBuilder,
    super.key,
  });

  /// 最後まで進んだ時、又は「後で」を押した時に、1回だけ呼ぶ。
  final VoidCallback onCompleted;

  /// 極みの判定に使う住人。無ければ、極みでない扱い。
  final String? userId;

  /// 住人データが届くまでの、極みの判定。住人データは取り直して読み続け、届いたらそちらに従う。
  final bool initialKiwami;

  /// 設定から開いた時。システムの戻る操作を、やめる操作として扱う。
  final bool closable;

  /// テスト用。背景のプレビューの作り方（既定は[PracticeHome]）。
  final Widget Function(PracticeFocus focus)? previewBuilder;

  @override
  ConsumerState<InitialSetupScreen> createState() => _InitialSetupScreenState();
}

enum _Phase { questions, result }

class _InitialSetupScreenState extends ConsumerState<InitialSetupScreen> {
  final _answers = TasteAnswers();
  late final TasteSnapshot _snapshot;
  int _index = 0;
  _Phase _phase = _Phase.questions;
  TastePlan? _plan;
  bool _cover = false;
  Color _coverColor = Colors.white;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    // 何かを変える前に、今の設定を控える。
    _snapshot = TasteSnapshot.capture(ref);
    _snapshot.save();
  }

  TasteContext _context(BuildContext context, bool kiwami) => TasteContext(
    currentStyle: _snapshot.uiStyle,
    currentThemeMode: _snapshot.themeMode,
    currentVariant: _snapshot.darkVariant,
    currentAccent: _snapshot.accents[_snapshot.uiStyle]!,
    kiwami: kiwami,
    device: classifyDevice(context),
  );

  bool _isKiwami() {
    final id = widget.userId;
    if (id == null) return widget.initialKiwami;
    // アプリ全体と同じ判定（[isKiwamiProvider]）だけを使う。以前は、住人データが届くまで
    // `initialKiwami`へ落としていた為、質問が極みと判定して限定フォントを書いても、アプリ全体が
    // 極みでないと判定して標準へ戻し、設定では課金を求められた（2026-12-10に報告）。
    // アプリが隠す書体を、質問が書かないように、判定の元をそろえる。
    // 住人データは都度読み続けるので、アプリ外で契約した人も、届き次第、極みとして扱う。
    return ref.watch(isKiwamiProvider(id));
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onCompleted();
  }

  /// 質問の途中でやめる。文字の大きさだけが、その場に反映されているので、戻す。
  Future<void> _skip() async {
    await _snapshot.restoreTextSize(ref);
    _finish();
  }

  Future<void> _withCover(Future<void> Function() work) async {
    setState(() {
      _coverColor = Theme.of(context).colorScheme.surface;
      _cover = true;
    });
    // 幕が不透明になるのを待ってから、設定を書く。
    await Future<void>.delayed(const Duration(milliseconds: 220));
    try {
      await work();
    } catch (e, st) {
      debugPrint('好みの設定の適用に失敗: $e\n$st');
    }
    if (!mounted) return;
    setState(() => _cover = false);
  }

  Future<void> _showResult(TasteContext ctx) async {
    final plan = resolveTaste(_answers, ctx);
    _plan = plan;
    await _withCover(() => applyTastePlan(ref, plan, _snapshot));
    if (!mounted) return;
    setState(() => _phase = _Phase.result);
  }

  Future<void> _redo() async {
    await _withCover(() => _snapshot.restore(ref));
    if (!mounted) return;
    setState(() {
      _answers.clear();
      _plan = null;
      _index = 0;
      _phase = _Phase.questions;
    });
  }

  Future<void> _restoreAndClose() async {
    await _withCover(() => _snapshot.restore(ref));
    _finish();
  }

  void _leave() {
    if (_phase == _Phase.result) {
      _restoreAndClose();
    } else {
      _skip();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(tasteQuizStringsProvider);
    final kiwami = _isKiwami();
    final ctx = _context(context, kiwami);
    final steps = tasteStepsFor(_answers, ctx);
    final inResult = _phase == _Phase.result;
    final index = _index.clamp(0, steps.length - 1);
    final step = steps[index];
    final isLast = index >= steps.length - 1;

    // モバイル（スマホ・タブレット）と、狭い画面（コンピューターの狭いウィンドウを含む）では、
    // ポップアップにせず、質問も結果も画面全体に出す（2026-12-10、ユーザー指示）。
    final mobile =
        classifyDevice(context) != DeviceClass.computer ||
        MediaQuery.sizeOf(context).width < 600;
    final focus = inResult ? PracticeFocus.talksList : _focusOf(step);
    // 質問のポップアップを出している間は、背景に語らいとメニューチップを出さない（2026-12-10、
    // ユーザー指示）。無地の面だけにする。結果の画面だけは、書いた設定を背景のホームで確かめる為、
    // 出す。文字の大きさの質問は、反映をその場で見る為の背景が無くなるが、バーを動かすと、
    // ポップアップ自身の文字が拡縮するので、大きさは分かる。
    final preview = inResult && !mobile
        ? IgnorePointer(
            child: ClipRect(
              child:
                  widget.previewBuilder?.call(focus) ??
                  PracticeHome(focus: focus, topPadding: 0),
            ),
          )
        : Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: Theme.of(context).colorScheme.surface),
              // 背景の粒子は出す（2026-12-10、ユーザー指示）。粒子の設定がオンの時だけ。
              if (ref.watch(backgroundParticlesEnabledProvider))
                const BackgroundParticlesOverlay(),
            ],
          );
    final screen = MediaQuery.sizeOf(context);
    final landscape = screen.width > screen.height;
    final landscapeMobile = mobile && landscape;
    // コンピューターの横画面のポップアップも、同じく左右に分ける（2026-12-10、ユーザー指示）。
    final landscapeComputer = !mobile && landscape && screen.width >= 900;
    final twoPane = landscapeMobile || landscapeComputer;
    Widget buildPanel({required bool fullScreen}) => FixedFontTheme(
      child: _Panel(
        fullScreen: fullScreen,
        twoPane: twoPane,
        noWrap: !mobile,
        strings: strings,
        step: step,
        index: index,
        total: steps.length,
        isLast: isLast,
        kiwami: kiwami,
        answers: _answers,
        result: inResult ? _plan : null,
        onPick: (choice, i) => setState(() => _answers.pick(choice, i)),
        onBack: index > 0 && !inResult
            ? () => setState(() => _index = index - 1)
            : null,
        onNext: isLast
            ? () => _showResult(ctx)
            : () => setState(() => _index = index + 1),
        onSkip: _skip,
        onKeep: _finish,
        onRedo: _redo,
      ),
    );
    final panel = buildPanel(fullScreen: false);
    final panelFull = buildPanel(fullScreen: true);

    final body = Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: preview),
            // 質問はポップアップで出す。スクロールさせず、全ての項目が見えるように、
            // 高さが足りない時は、全体を縮めて収める。結果の画面は、背景のホームで確かめられる
            // ように、広い画面では右、狭い画面では下へ寄せる。
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // モバイルと狭い画面は、質問も結果も、画面全体に出す。結果の背景のホームは、
                  // 出さない。書いた設定は、結果の画面自身の見た目で分かる。
                  final fullScreen = mobile;
                  // 選択肢は横1列に1つ。コンピューターのポップアップは、文言が改行しない幅にする。
                  // 画面全体の時も、中身の幅は560までにする。横画面で横いっぱいに広げると、
                  // 視線の移動が大きい（2026-12-10、ユーザー指示）。縦画面の幅は変わらない。
                  final width = fullScreen
                      ? (landscapeMobile
                            ? (constraints.maxWidth * 0.9).clamp(0.0, 980.0)
                            : constraints.maxWidth.clamp(0.0, 560.0))
                      : twoPane
                      ? (constraints.maxWidth * 0.7).clamp(640.0, 1100.0)
                      : (constraints.maxWidth * 0.4).clamp(440.0, 560.0);
                  // 高さが足りない時は、縮めず、選択肢の部分をスクロールさせる（2026-12-10、
                  // ユーザー指示）。見出しと下のボタンは固定。
                  final shell = SizedBox(
                    width: width,
                    height: fullScreen
                        ? constraints.maxHeight
                        : twoPane
                        // 左右に分けるポップアップは、高さを決める（中の選択肢だけがスクロール）。
                        ? (constraints.maxHeight * 0.8).clamp(0.0, 560.0)
                        : null,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: fullScreen
                            ? constraints.maxHeight
                            : constraints.maxHeight -
                                  24 -
                                  (inResult || twoPane
                                      ? 0
                                      : constraints.maxHeight * 0.08),
                      ),
                      child: fullScreen ? panelFull : panel,
                    ),
                  );
                  if (fullScreen) {
                    // 面は、背景の無地と粒子を見せる為、塗らない。
                    return Center(child: shell);
                  }
                  // ポップアップの上端も固定する。選択肢の数で、ポップアップの高さが変わっても、
                  // 見出しの位置が動かない。
                  return Align(
                    // 結果のポップアップは、中央に出す（2026-12-10、ユーザー指示）。背景のホームは、
                    // 結果の画面だけに出る。質問の間は、何も出さない。
                    // 左右に分ける横画面のポップアップは、高さが固定なので、質問も画面の
                    // 縦の中央に置く（2026-12-10、ユーザー指示。以前は少し上だった）。
                    alignment: inResult || twoPane
                        ? Alignment.center
                        : Alignment.topCenter,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        12,
                        inResult || twoPane ? 12 : constraints.maxHeight * 0.08,
                        12,
                        12,
                      ),
                      child: shell,
                    ),
                  );
                },
              ),
            ),
            // 設定を書き換える間と、元へ戻す間、画面全体を覆う。UIスタイルの切り替えで、
            // 一瞬、下地が透けて白く光った不具合の再発を避ける為。
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !_cover,
                child: AnimatedOpacity(
                  opacity: _cover ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  // 文字ではなく、スケルトン（type reveal）で覆う（2026-12-10、ユーザー指示）。
                  child: _cover
                      ? ApplySkeleton(
                          background: _coverColor,
                          semanticsLabel: strings.applying,
                        )
                      : ColoredBox(color: _coverColor),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (!widget.closable) return body;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: body,
    );
  }
}

/// 質問ごとに、背景のプレビューで見せる画面。
PracticeFocus _focusOf(TasteStep step) => switch (step) {
  TasteStep.feel ||
  TasteStep.layout ||
  TasteStep.topics => PracticeFocus.talksList,
  _ => PracticeFocus.chat,
};

class _Panel extends ConsumerWidget {
  const _Panel({
    required this.fullScreen,
    required this.twoPane,
    required this.noWrap,
    required this.strings,
    required this.step,
    required this.index,
    required this.total,
    required this.isLast,
    required this.kiwami,
    required this.answers,
    required this.result,
    required this.onPick,
    required this.onBack,
    required this.onNext,
    required this.onSkip,
    required this.onKeep,
    required this.onRedo,
  });

  /// 画面全体に出す時。角丸の枠を付けない。
  final bool fullScreen;

  /// 横画面の画面全体。左に見出し、右に選択肢を並べ、見本を大きくする。
  final bool twoPane;

  /// 選択肢の文言を改行させない（足りない時は、文字を縮める）。
  final bool noWrap;
  final TasteQuizStrings strings;
  final TasteStep step;
  final int index;
  final int total;
  final bool isLast;
  final bool kiwami;
  final TasteAnswers answers;

  /// 結果の画面の時だけ、決めた設定。
  final TastePlan? result;
  final void Function(TasteChoice choice, int index) onPick;
  final VoidCallback? onBack;
  final VoidCallback onNext;
  final VoidCallback onSkip;
  final VoidCallback onKeep;
  final VoidCallback onRedo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final inResult = result != null;
    final intro = <Widget>[
      if (!inResult)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              strings.progress(index + 1, total),
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            inResult ? strings.resultTitle : strings.titles[step]!,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            inResult
                ? (result!.isEmpty ? strings.resultEmpty : strings.resultHint)
                : strings.hints[step]!,
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ),
      ),
    ];
    return Material(
      color: fullScreen ? Colors.transparent : colorScheme.surface,
      shape: fullScreen
          ? const RoundedRectangleBorder()
          : appShape(
              context,
              24,
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: fullScreen || twoPane
              ? MainAxisSize.max
              : MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              child: Row(
                children: [
                  // 画面全体の時は、進行の表示を、見出しの上（下げた位置）へ移す。
                  if (!fullScreen && !twoPane)
                    Text(
                      inResult ? '' : strings.progress(index + 1, total),
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  const Spacer(),
                  if (!inResult)
                    OutlinedButton.icon(
                      onPressed: onSkip,
                      icon: const Icon(Icons.close, size: 18),
                      label: Text(strings.skip),
                    ),
                ],
              ),
            ),
            if (fullScreen || twoPane)
              // 画面全体の時と、左右に分けるポップアップは、見出しと選択肢を、上ではなく、縦の真ん中より少し上に置く
              // （2026-12-10、ユーザー指示）。「質問をやめる」は、上端のまま。
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => Padding(
                    // 上端からの高さは固定（画面の高さの12%）。選択肢の数で、見出しの位置が
                    // 動かない（2026-12-10、ユーザー指示。以前は縦の真ん中へ揃えていた）。
                    padding: EdgeInsets.only(
                      top: (box.maxHeight * (twoPane ? 0.06 : 0.12)).clamp(
                        0.0,
                        96.0,
                      ),
                    ),
                    child: twoPane
                        // 横画面は、左に見出しと説明、右に選択肢を並べる。縦に長く改行せず、
                        // 余った横幅を、選択肢と見本を大きくするのに使う（2026-12-10、ユーザー指示）。
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 5,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: intro,
                                ),
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                flex: 6,
                                child: inResult
                                    ? _fitResult(context)
                                    : SingleChildScrollView(
                                        child: _questionBody(ref),
                                      ),
                              ),
                            ],
                          )
                        : Align(
                            alignment: Alignment.topCenter,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ...intro,
                                Flexible(
                                  fit: FlexFit.loose,
                                  child: inResult
                                      ? _fitResult(context)
                                      : SingleChildScrollView(
                                          child: _questionBody(ref),
                                        ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    inResult ? strings.resultTitle : strings.titles[step]!,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    inResult
                        ? (result!.isEmpty
                              ? strings.resultEmpty
                              : strings.resultHint)
                        : strings.hints[step]!,
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                ),
              ),
              Flexible(
                fit: FlexFit.loose,
                child: inResult
                    ? _fitResult(context)
                    : SingleChildScrollView(child: _questionBody(ref)),
              ),
            ],
            Padding(
              padding: const EdgeInsets.all(12),
              child: inResult ? _resultButtons() : _questionButtons(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _questionButtons() => Row(
    children: [
      TextButton(onPressed: onBack, child: Text(strings.back)),
      const Spacer(),
      FilledButton(onPressed: onNext, child: Text(strings.next)),
    ],
  );

  // 「やり直す」と「この設定にする」は、同じ幅で横に並べる。「やり直す」が左、決める側が右。
  Widget _resultButtons() => Row(
    children: [
      Expanded(
        child: OutlinedButton(onPressed: onRedo, child: Text(strings.redo)),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: FilledButton(onPressed: onKeep, child: Text(strings.keep)),
      ),
    ],
  );

  /// 結果の画面は、スクロールさせず、全ての項目が見えるように、高さが足りない時は縮めて収める
  /// （2026-12-11、ユーザー指示）。幅は、枠の幅に固定するので、文は枠の幅で折り返す。
  Widget _fitResult(BuildContext context) => LayoutBuilder(
    builder: (context, box) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.topLeft,
      child: SizedBox(width: box.maxWidth, child: _resultBody(context)),
    ),
  );

  Widget _resultBody(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final plan = result!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final r in plan.reasons)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                strings.reasonLine(
                  strings.titles[r.step]!,
                  strings.options[r.choice]![r.index],
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            strings.resultFooter,
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _questionBody(WidgetRef ref) {
    if (step == TasteStep.textSize) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextSizeFolder(strings: ref.watch(appStringsProvider)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(strings.textSizeSkipNote),
          ),
        ],
      );
    }
    final choices = tasteChoicesOf(step);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (step == TasteStep.typeface && kiwami)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Text(strings.typefaceKiwamiHint),
            ),
          for (final choice in choices) ...[
            _OptionGroup(
              sampleScale: twoPane ? 1.6 : 1,
              noWrap: noWrap,
              strings: strings,
              choice: choice,
              selected: answers.pickOf(choice),
              onPick: (i) => onPick(choice, i),
            ),
          ],
        ],
      ),
    );
  }
}

class _OptionGroup extends StatelessWidget {
  const _OptionGroup({
    required this.sampleScale,
    required this.noWrap,
    required this.strings,
    required this.choice,
    required this.selected,
    required this.onPick,
  });

  final double sampleScale;
  final bool noWrap;
  final TasteQuizStrings strings;
  final TasteChoice choice;

  /// 選んだ番号。「どちらでもない」は[TasteAnswers.neutral]、未回答は`null`。
  final int? selected;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final labels = strings.options[choice]!;
    // 選択肢が多い質問は複数列に並べ、スクロール無しで全部を見せる。広いほど列を増やす。
    return LayoutBuilder(
      builder: (context, constraints) {
        // 横1列に、選択肢1つ（2026-12-10、ユーザー指示）。
        const columns = 1;
        final tileWidth = (constraints.maxWidth - 8 * (columns - 1)) / columns;
        return Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (var i = 0; i < labels.length; i++)
              SizedBox(
                width: tileWidth,
                child: _OptionTile(
                  noWrap: noWrap,
                  group: choice,
                  label: labels[i],
                  selected: selected == i,
                  leading: choice == TasteChoice.feel
                      ? _FeelSample(
                          style: TasteFeel.values[i].style,
                          scale: sampleScale,
                        )
                      : null,
                  onTap: () => onPick(i),
                ),
              ),
            SizedBox(
              width: tileWidth,
              child: _OptionTile(
                noWrap: noWrap,
                group: choice,
                label: strings.neutral,
                selected: selected == TasteAnswers.neutral,
                onTap: () => onPick(TasteAnswers.neutral),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.noWrap,
    required this.group,
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
  });

  final bool noWrap;
  final Object group;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      shape: appShape(
        context,
        12,
        side: BorderSide(
          color: selected ? colorScheme.onSurface : colorScheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        customBorder: appInkShape(context, BorderRadius.circular(12)),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              // 選択は、左端のラジオボタンで示す。タイル全体のタップで選べる。
              AppRadioMark(selected: selected, group: group),
              const SizedBox(width: 12),
              Expanded(
                child: noWrap
                    // 改行させず、足りない時だけ文字を縮める。
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          label,
                          softWrap: false,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      )
                    : Text(
                        label,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
              // 見本は、文言の右の端に置く。右端に揃えるので、縦の軸が全ての選択肢で揃う。
              if (leading != null) ...[const SizedBox(width: 10), leading!],
            ],
          ),
        ),
      ),
    );
  }
}

/// 手触りの見本。そのスタイルのテーマで、カードと吹き出しとボタンを並べた小さな絵。
/// テーマに従う標準の部品だけで描く為、劇画・チョークの手描きの線までは再現しない。
/// 本物の画面に近い見え方は、背景のホームが、結果の画面で見せる。
class _FeelSample extends StatelessWidget {
  const _FeelSample({required this.style, this.scale = 1});

  final AppUiStyle style;

  /// 横画面では、視認性の為、大きく描く。
  final double scale;

  static const _accent = Color(0xFFC2410C);

  ThemeData _theme() => switch (style) {
    AppUiStyle.flat => AppTheme.light(_accent),
    AppUiStyle.glass => GlassTheme.light(_accent),
    AppUiStyle.block => BlockTheme.light(_accent),
    AppUiStyle.chalk => ChalkTheme.build(_accent, null),
    AppUiStyle.kinari => KinariTheme.build(_accent, null),
    AppUiStyle.slant => SlantTheme.build(_accent, null),
    AppUiStyle.gekiga => GekigaTheme.build(const Color(0xFFC1272D)),
  };

  @override
  Widget build(BuildContext context) {
    final theme = _theme();
    final scheme = theme.colorScheme;
    // 本物のデザインに近づけるため、透ける柔らかさとモノクロの漫画風は、実際の部品で描く
    // （2026-12-10、ユーザー指示）。ガラスは、色のある背景をぼかして透かす。劇画は、赤い地に、
    // ギザギザの太い黒線の箱と白い文字。
    Widget label(Color color, {bool bold = false}) => Text(
      'Aa\u3042',
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        // 見本の書体は、スタイルごとの既定に任せず、キウイ丸に揃える（2026-12-10、
        // ユーザー指示）。
        fontFamily: FontDesign.kiwiMaru.fontFamily,
        fontSize: 22,
        color: color,
        fontWeight: bold ? FontWeight.bold : null,
      ),
    );
    final Widget card = switch (style) {
      AppUiStyle.glass => GlassSurface(
        variant: GlassVariant.card,
        borderRadius: BorderRadius.circular(12),
        accentColorOverride: _accent,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: label(scheme.onSurface),
      ),
      AppUiStyle.gekiga => GekigaRectBox(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: label(gekigaTextColor(context), bold: true),
        ),
      ),
      _ => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: label(scheme.onSurface),
        ),
      ),
    };
    final sample = ExcludeSemantics(
      child: IgnorePointer(
        child: SizedBox(
          width: 88,
          height: 56,
          child: Theme(
            data: theme,
            // 切り抜きは、見本のテーマの`context`で決める。外側の`context`だと、今のスタイルが
            // 斜陽の時に、全ての見本が斜めに切れる（2026-12-12）。
            child: Builder(
              builder: (context) => appClipRRect(
                context,
                borderRadius: BorderRadius.circular(8),
                child: DecoratedBox(
                  // 地の色は、そのスタイルの本物の画面の塗り。ガラスも、本物と同じ明るい灰色の地に、
                  // 縁に光彩のある半透明の面を重ねる（2026-12-10、ユーザー指示。以前は、色付きの
                  // グラデーションで、本物とかけ離れていた）。
                  decoration: BoxDecoration(
                    color: style == AppUiStyle.gekiga
                        ? GekigaColors.background
                        : theme.opaqueScaffoldBackground,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    // テーマごとにカードの余白や文字の高さが違い、固定の高さでは溢れる。
                    // 溢れる分は縮めて収める（画素の溢れの表示を出さない）。
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                        width: 76,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [card],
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
    );
    if (scale == 1) return sample;
    return SizedBox(
      width: 88 * scale,
      height: 56 * scale,
      child: FittedBox(child: sample),
    );
  }
}

/// 設定から、好みの質問を開く。初回と同じ画面を、全画面で出す。
Future<void> openTasteQuiz(
  BuildContext context, {
  required String? userId,
  required bool kiwami,
}) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (routeContext) => InitialSetupScreen(
        userId: userId,
        initialKiwami: kiwami,
        closable: true,
        onCompleted: () => Navigator.of(routeContext).pop(),
      ),
    ),
  );
}
