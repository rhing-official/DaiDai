import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/nav_chip_layout.dart';

const _verticalPrefsKey = 'categoryListVertical';

/// 項目一覧の縦の位置（2026-11-07）。上か、下（メニューチップのすぐ上、標準。
/// 2026-11-15に上から変更）か、中央（2026-11-23追加）。全てのUIスタイルで効く。
/// 端末毎に保存する。（劇画UIだけにあった左右の揃えは2026-11-15に廃止。）
/// 2026-11-23、狭い画面（スマホ）だけでなく広い画面（タブレット・PCのサイドバー表示）
/// にも同じ設定を適用するよう一度変更したが、同日中に広い画面はナビチップの縦の揃え
/// （[NavChipAlignment]、`wideAlignment`）へ同期する方式に変更した（両者が同じ
/// 「上/中央/下」という軸になる為、広い画面専用の設定は持たない。[categoryListVerticalFromNavChipAlignment]
/// 参照）。この設定自体は狭い画面専用として引き続き端末毎に保存する。
enum CategoryListVertical {
  top,
  center,
  bottom;

  static CategoryListVertical fromName(String? name) => switch (name) {
    'top' => CategoryListVertical.top,
    'center' => CategoryListVertical.center,
    _ => CategoryListVertical.bottom,
  };
}

final initialCategoryListVerticalProvider = Provider<CategoryListVertical>(
  (ref) => CategoryListVertical.bottom,
);

Future<CategoryListVertical> loadInitialCategoryListVertical() async {
  final prefs = await SharedPreferences.getInstance();
  return CategoryListVertical.fromName(prefs.getString(_verticalPrefsKey));
}

class CategoryListVerticalNotifier extends Notifier<CategoryListVertical> {
  @override
  CategoryListVertical build() =>
      ref.watch(initialCategoryListVerticalProvider);

  Future<void> setVertical(CategoryListVertical value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_verticalPrefsKey, value.name);
  }
}

final categoryListVerticalProvider =
    NotifierProvider<CategoryListVerticalNotifier, CategoryListVertical>(
      CategoryListVerticalNotifier.new,
    );

/// ナビチップの縦の揃え（広い画面用、[NavChipAlignment]）を項目一覧の縦の位置へ
/// 変換する（2026-11-23）。広い画面では項目一覧もナビチップと同じ「上/中央/下」の
/// 縦の位置を使うため、専用の設定は持たずここで変換するだけにする。
CategoryListVertical categoryListVerticalFromNavChipAlignment(
  NavChipAlignment alignment,
) => switch (alignment) {
  NavChipAlignment.start => CategoryListVertical.top,
  NavChipAlignment.center => CategoryListVertical.center,
  NavChipAlignment.end => CategoryListVertical.bottom,
};

// ---- 項目一覧の揃え（メニューチップの揃えとは別、2026-12-10） ----
// 以前は、狭い画面の左右の揃えと、広い画面の上下の揃えを、メニューチップの揃えへ同期していた。
// 個別に選べるようにした。選んでいない間（null）は、従来どおり、メニューチップの揃えに従う。
// 端末ごとに保存する。

const _horizontalPrefsKey = 'categoryListHorizontal';
const _verticalWidePrefsKey = 'categoryListVerticalWide';

NavChipAlignment? _alignmentFromName(String? name) => switch (name) {
  'start' => NavChipAlignment.start,
  'center' => NavChipAlignment.center,
  'end' => NavChipAlignment.end,
  _ => null,
};

final initialCategoryListHorizontalProvider = Provider<NavChipAlignment?>(
  (ref) => null,
);
final initialCategoryListVerticalWideProvider = Provider<NavChipAlignment?>(
  (ref) => null,
);

Future<NavChipAlignment?> loadInitialCategoryListHorizontal() async {
  final prefs = await SharedPreferences.getInstance();
  return _alignmentFromName(prefs.getString(_horizontalPrefsKey));
}

Future<NavChipAlignment?> loadInitialCategoryListVerticalWide() async {
  final prefs = await SharedPreferences.getInstance();
  return _alignmentFromName(prefs.getString(_verticalWidePrefsKey));
}

/// 狭い画面の、項目一覧の左右の揃え。nullなら、メニューチップの揃えに従う。
class CategoryListHorizontalNotifier extends Notifier<NavChipAlignment?> {
  @override
  NavChipAlignment? build() => ref.watch(initialCategoryListHorizontalProvider);

  Future<void> set(NavChipAlignment value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_horizontalPrefsKey, value.name);
  }

  /// 「メニューチップの揃えに従う」へ戻す（UIパックの適用が使う、2026-12-10）。
  Future<void> clear() async {
    state = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_horizontalPrefsKey);
  }
}

final categoryListHorizontalProvider =
    NotifierProvider<CategoryListHorizontalNotifier, NavChipAlignment?>(
      CategoryListHorizontalNotifier.new,
    );

/// 広い画面の、項目一覧（サイドバー）の上下の揃え。nullなら、メニューチップの縦の揃えに従う。
class CategoryListVerticalWideNotifier extends Notifier<NavChipAlignment?> {
  @override
  NavChipAlignment? build() =>
      ref.watch(initialCategoryListVerticalWideProvider);

  Future<void> set(NavChipAlignment value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_verticalWidePrefsKey, value.name);
  }

  /// 「メニューチップの縦の揃えに従う」へ戻す（UIパックの適用が使う、2026-12-10）。
  Future<void> clear() async {
    state = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_verticalWidePrefsKey);
  }
}

final categoryListVerticalWideProvider =
    NotifierProvider<CategoryListVerticalWideNotifier, NavChipAlignment?>(
      CategoryListVerticalWideNotifier.new,
    );
