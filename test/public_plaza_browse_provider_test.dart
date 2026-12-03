import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daidai/providers/public_plaza_browse_provider.dart';

void main() {
  test('既定はオン。オフにすると保存され、読み込み直してもオフ', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await loadInitialPublicPlazaBrowseEnabled(), isTrue);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(publicPlazaBrowseEnabledProvider), isTrue);
    await container
        .read(publicPlazaBrowseEnabledProvider.notifier)
        .setEnabled(false);
    expect(container.read(publicPlazaBrowseEnabledProvider), isFalse);
    expect(await loadInitialPublicPlazaBrowseEnabled(), isFalse);
  });
}
