import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _prefsKey = 'backgroundParticlesEnabled';

/// アプリの背景に、粒子と線を敷くか（標準: オン、2026-12-02）。端末ごとに保存し、
/// アカウントでは同期しない（電池・描画の負荷が端末で違う為）。端末に保存されている値は
/// `main()`で起動前に読み込んで渡す（未指定のテストでは標準のオン）。
final initialBackgroundParticlesEnabledProvider = Provider<bool>((ref) => true);

Future<bool> loadInitialBackgroundParticlesEnabled() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(_prefsKey) ?? true;
}

class BackgroundParticlesEnabledNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(initialBackgroundParticlesEnabledProvider);

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, enabled);
  }
}

final backgroundParticlesEnabledProvider =
    NotifierProvider<BackgroundParticlesEnabledNotifier, bool>(
      BackgroundParticlesEnabledNotifier.new,
    );
