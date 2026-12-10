import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daidai/models/app_user_preferences.dart';
import 'package:daidai/providers/background_particles_provider.dart';

void main() {
  test('ログイン時の同期で、端末側の粒子の設定が更新される', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(backgroundParticlesEnabledProvider), isTrue);
    await container
        .read(backgroundParticlesEnabledProvider.notifier)
        .syncFromRemote(false);
    expect(container.read(backgroundParticlesEnabledProvider), isFalse);
    expect(await loadInitialBackgroundParticlesEnabled(), isFalse);
  });

  test('preferencesの保存と復元（未設定はnullのまま）', () {
    expect(
      const AppUserPreferences().toJson().containsKey(
        'backgroundParticlesEnabled',
      ),
      isFalse,
    );
    final json = const AppUserPreferences(
      backgroundParticlesEnabled: false,
    ).toJson();
    expect(
      AppUserPreferences.fromJson(json).backgroundParticlesEnabled,
      isFalse,
    );
  });
}
