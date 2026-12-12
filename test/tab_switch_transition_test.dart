import 'package:daidai/models/app_user_preferences.dart';
import 'package:daidai/providers/tab_switch_transition_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 「メニューチップの切り替えにも使う」の保存（2026-12-12）。標準はオフ。
void main() {
  test('標準はオフで、保存した値を次の起動で読み込む', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await loadInitialTabSwitchUsesTransition(), isFalse);
    SharedPreferences.setMockInitialValues({'tabSwitchUsesTransition': true});
    expect(await loadInitialTabSwitchUsesTransition(), isTrue);
  });

  test('サーバーの値で端末側を上書きできる', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(tabSwitchUsesTransitionProvider), isFalse);
    await container
        .read(tabSwitchUsesTransitionProvider.notifier)
        .syncFromRemote(true);
    expect(container.read(tabSwitchUsesTransitionProvider), isTrue);
    expect(await loadInitialTabSwitchUsesTransition(), isTrue);
  });

  test('住人の設定のJSONへ出し入れできる', () {
    final json = const AppUserPreferences(
      tabSwitchUsesTransition: true,
    ).toJson();
    expect(json['tabSwitchUsesTransition'], isTrue);
    expect(AppUserPreferences.fromJson(json).tabSwitchUsesTransition, isTrue);
    expect(AppUserPreferences.fromJson({}).tabSwitchUsesTransition, isNull);
  });
}
