import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_ui_style.dart';
import 'app_ui_style_provider.dart';
import 'repository_providers.dart';

const _prefsKey = 'selectionMotion';

/// 旧: 水で移すか（オン/オフ）。[SelectionMotion]へ引き継ぐ。
const _legacyPrefsKey = 'selectionWaterMotion';

/// 選択の動き（2026-11-26）。メニューチップの帯の構造も、この値で決まる。
enum SelectionMotion {
  /// チップを1つずつ分けて、選択色が水のように流れ込む。
  liquid,

  /// チップを1つずつ分けて、選択色が、ペンで往復して塗られる（2026-11-26追加）。
  draw,

  /// チップを1つずつ分けて、アクセントカラーの塗り1枚が、選択中の項目へゆっくり滑る。
  /// スワイプで切り替わる画面では、指に追従する（2026-11-27追加）。
  slide,

  /// 帯を1本にして、選択中を丸で囲む。丸が次の項目へ滑る。
  /// 並びは、液体・描き・滑り・囲み・無し（2026-11-27、ユーザー指示で、囲みと滑りを入れ替えた）。
  ring,

  /// チップを1つずつ分けて、選択が変わった瞬間に、項目が一斉に蹴られて約0.1秒で戻り、
  /// 選択色が斜めの縁を持つ面で満ちる（2026-12-12追加、参考動画から。`impact_motion.dart`）。
  impact,

  /// チップを1つずつ分けて、選択色は即時に切り替わり、選択中は、水色とピンクの欠片が、止まらずに
  /// 明滅し続ける（2026-12-12追加、参考動画から。`flicker_motion.dart`）。
  flicker,

  /// チップを1つずつ分けて、選択色は即時に切り替わる。
  none;

  static SelectionMotion? parse(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return null;
  }

  /// 旧い保存値（水で移す=true）から。
  static SelectionMotion fromLegacy(bool water) => water ? liquid : none;
}

/// 端末に保存されている初期値。端末の「動きを減らす」設定には関係なく、保存が無い時は液体
/// （2026-11-26、ユーザー指示。アプリ全体のアニメーションと同じ方針）。
final initialSelectionMotionProvider = Provider<SelectionMotion>(
  (ref) => SelectionMotion.liquid,
);

Future<SelectionMotion> loadInitialSelectionMotion() async {
  final prefs = await SharedPreferences.getInstance();
  final saved = SelectionMotion.parse(prefs.getString(_prefsKey));
  if (saved != null) return saved;
  final legacy = prefs.getBool(_legacyPrefsKey);
  return legacy == null
      ? SelectionMotion.liquid
      : SelectionMotion.fromLegacy(legacy);
}

class SelectionMotionNotifier extends Notifier<SelectionMotion> {
  @override
  SelectionMotion build() => ref.watch(initialSelectionMotionProvider);

  Future<void> setMotion(SelectionMotion motion) async {
    state = motion;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, motion.name);
    final userId = ref.read(authStateProvider).value?.uid;
    if (userId == null) return;
    await ref
        .read(userRepositoryProvider)
        .updateUserPreference(userId, 'selectionMotion', motion.name);
  }

  /// ログイン時、Firestoreに保存されている値で端末側を上書きする。
  Future<void> syncFromRemote(SelectionMotion motion) async {
    state = motion;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, motion.name);
  }
}

final selectionMotionProvider =
    NotifierProvider<SelectionMotionNotifier, SelectionMotion>(
      SelectionMotionNotifier.new,
    );

/// 選択色を、水が流れ込むように移すか（液体の時だけ）。設定・身だしなみの一覧、語らいのタブ、
/// 分けたメニューチップが見る。丸で囲む時・なしの時は、これらは即時に切り替わる。
final selectionWaterMotionProvider = Provider<bool>(
  (ref) => ref.watch(selectionMotionProvider) == SelectionMotion.liquid,
);

/// 選択色を、ペンで塗るように移すか（描きの時だけ）。
final selectionDrawMotionProvider = Provider<bool>(
  (ref) => ref.watch(selectionMotionProvider) == SelectionMotion.draw,
);

/// 選択色を、塗り1枚が滑って移るか（滑りの時だけ）。
final selectionSlideMotionProvider = Provider<bool>(
  (ref) => ref.watch(selectionMotionProvider) == SelectionMotion.slide,
);

/// 選択が変わった瞬間に、項目が蹴られて戻るか（衝撃の時だけ）。
final selectionImpactMotionProvider = Provider<bool>(
  (ref) => ref.watch(selectionMotionProvider) == SelectionMotion.impact,
);

/// 選択中が、止まらずに明滅するか（揺らぎの時だけ）。
final selectionFlickerProvider = Provider<bool>(
  (ref) => ref.watch(selectionMotionProvider) == SelectionMotion.flicker,
);

/// メニューチップの選択色を、チップの外の層（水・ペン・滑る塗り）で描くか（液体・描き・滑り）。
/// そのとき、チップ自身は選択の塗りを描かない。
final navFillOverlayProvider = Provider<bool>((ref) {
  final m = ref.watch(selectionMotionProvider);
  return m == SelectionMotion.liquid ||
      m == SelectionMotion.draw ||
      m == SelectionMotion.slide;
});

/// メニューチップの選択色を、水が流れ込むように移すか（液体の時だけ。丸で囲む時は、丸が滑る）。
final navWaterMotionProvider = Provider<bool>(
  (ref) => ref.watch(selectionMotionProvider) == SelectionMotion.liquid,
);

/// メニューチップの帯を1本にするか（丸で囲む時だけ）。分ける時は、チップが1つずつ独立する。
final navBandMergedProvider = Provider<bool>(
  (ref) => ref.watch(selectionMotionProvider) == SelectionMotion.ring,
);

/// 劇画の一覧を、個別の箱（`GekigaJointedTileList`）で描くか（2026-11-27）。劇画でも、囲みの時は、他の
/// デザインと同じく、一覧を1つの大きな箱にまとめ、選択中を白い箱で囲む（`RingListBlock`）ので、
/// 個別の箱は使わない。一覧の呼び出し側が、劇画の個別の箱の分岐に入るかの判定に使う。
final gekigaBoxedListProvider = Provider<bool>(
  (ref) =>
      ref.watch(appUiStyleProvider) == AppUiStyle.gekiga &&
      !ref.watch(navBandMergedProvider),
);
