import 'package:daidai/models/nav_chip_layout.dart';
import 'package:daidai/providers/category_list_alignment_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 項目一覧の揃えは、メニューチップの揃えとは別に保存する（2026-12-10）。
void main() {
  test('選ぶまではnull（メニューチップに従う）。選ぶと保存され、次の起動でも残る', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(categoryListHorizontalProvider), isNull);
    expect(container.read(categoryListVerticalWideProvider), isNull);

    await container
        .read(categoryListHorizontalProvider.notifier)
        .set(NavChipAlignment.center);
    await container
        .read(categoryListVerticalWideProvider.notifier)
        .set(NavChipAlignment.end);
    expect(
      container.read(categoryListHorizontalProvider),
      NavChipAlignment.center,
    );

    expect(await loadInitialCategoryListHorizontal(), NavChipAlignment.center);
    expect(await loadInitialCategoryListVerticalWide(), NavChipAlignment.end);
  });
}
