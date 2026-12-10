import 'package:flutter/animation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _prefsKey = 'appTextSize';

/// アプリ全体のフォントサイズ（2026-11-05、設定>アプリケーション）。視力が低い人や高齢の
/// 利用者が大きくして使えるようにする。小が従来の大きさ。「アイコン＋寄合一覧」の
/// アイコン列・寄合一覧の幅とアイコンも同じ倍率に連動する。2026-12-10に、特小・特大を足して
/// 5段階にした。保存値の`small`・`medium`・`large`は意味を変えていない。
enum AppTextSize {
  xsmall(0.9),
  small(1.0),
  medium(1.25),
  large(1.5),
  xlarge(1.75);

  const AppTextSize(this.scale);

  final double scale;

  static AppTextSize fromName(String? name) => AppTextSize.values.firstWhere(
    (s) => s.name == name,
    orElse: () => AppTextSize.medium,
  );
}

/// 端末に保存されている初期値は`main()`で起動前に読み込んで渡す（未指定のテストでは小）。
final initialAppTextSizeProvider = Provider<AppTextSize>(
  (ref) => AppTextSize.small,
);

Future<AppTextSize> loadInitialAppTextSize() async {
  final prefs = await SharedPreferences.getInstance();
  return AppTextSize.fromName(prefs.getString(_prefsKey));
}

/// フォントサイズ。画面の大きさが端末毎に違うため、端末毎の保存のみ
/// （Firestoreには同期しない）。
class AppTextSizeNotifier extends Notifier<AppTextSize> {
  @override
  AppTextSize build() => ref.watch(initialAppTextSizeProvider);

  Future<void> setSize(AppTextSize size) async {
    state = size;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, size.name);
  }
}

final appTextSizeProvider = NotifierProvider<AppTextSizeNotifier, AppTextSize>(
  AppTextSizeNotifier.new,
);

/// 拡縮の長さ。
const Duration kTextScaleDuration = Duration(milliseconds: 350);

/// 今、画面に掛けている文字の倍率（2026-12-10）。フォントサイズを変えると、前の倍率から
/// 新しい倍率まで滑らかに動き、文字が実際に大きく・小さくなる様子が見える。
///
/// `Ticker`で進めるので、設定の「アニメーション」や端末の設定
/// （`SemanticsBinding.disableAnimations`）には従わず、常に動く。全画面を毎コマ描き直す為、
/// 動くのは変えた時の約0.35秒だけ。起動直後は動かさない。
class AnimatedTextScaleNotifier extends Notifier<double>
    implements TickerProvider {
  Ticker? _ticker;
  double _from = 1;
  double _to = 1;

  @override
  double build() {
    final target = ref.read(appTextSizeProvider).scale;
    _from = _to = target;
    ref.listen(appTextSizeProvider, (previous, next) {
      if (!ref.read(textSizeHoldProvider)) _animateTo(next.scale);
    });
    // バーに触れている間は動かさず、離した時に、今の目標へ動かす。
    ref.listen(textSizeHoldProvider, (previous, held) {
      if (!held) _animateTo(ref.read(appTextSizeProvider).scale);
    });
    ref.onDispose(() {
      _ticker?.dispose();
      _ticker = null;
    });
    return target;
  }

  void _animateTo(double target) {
    if (target == _to) return;
    _from = state;
    _to = target;
    _ticker?.dispose();
    _ticker = createTicker((elapsed) {
      final t = (elapsed.inMicroseconds / kTextScaleDuration.inMicroseconds)
          .clamp(0.0, 1.0);
      state = _from + (_to - _from) * Curves.easeOutCubic.transform(t);
      if (t >= 1) {
        state = _to;
        _ticker?.stop();
      }
    })..start();
  }

  @override
  Ticker createTicker(TickerCallback onTick) => Ticker(onTick);
}

/// フォントサイズのバーに触れている間、画面の拡縮を止める（2026-12-10）。
///
/// 理由: 拡縮すると、文字の折り返しでバーより上の高さが変わり、広い画面では設定の項目一覧の
/// 幅も変わる。バーが画面の上下左右へ動き、持っているつまみが指から逃げる。スクロールを毎フレーム
/// 補正して留める方法も試したが、補正が配置の後に効き、1フレーム遅れて、かえって揺れた。
/// ページ内だけを止める案は、項目一覧の幅の横ずれが残る為、アプリ全体を止める。離すと、
/// 新しい倍率へ動く。
class TextSizeHoldNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final textSizeHoldProvider = NotifierProvider<TextSizeHoldNotifier, bool>(
  TextSizeHoldNotifier.new,
);

final animatedTextScaleProvider =
    NotifierProvider<AnimatedTextScaleNotifier, double>(
      AnimatedTextScaleNotifier.new,
    );
