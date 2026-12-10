import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/color_hex.dart';
import '../utils/color_presets.dart';
import 'accent_color_provider.dart';
import 'custom_accent_colors_provider.dart';
import 'repository_providers.dart';

const _prefsKey = 'backgroundParticlesEnabled';

/// アプリの背景に、粒子と線を敷くか（標準: オン、2026-12-02）。端末にも保存し、アカウントへも
/// 同期する（2026-12-10、ユーザー指示。以前は、電池・描画の負荷が端末で違う為、端末ごとだけだった。
/// 同期後は、一つの端末で切ると、他の端末でも切れる。端末ごとに変えたい場合は、変えられない）。
/// 端末に保存されている値は`main()`で起動前に読み込んで渡す（未指定のテストでは標準のオン）。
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
    final userId = ref.read(authStateProvider).value?.uid;
    if (userId == null) return;
    await ref
        .read(userRepositoryProvider)
        .updateUserPreference(userId, 'backgroundParticlesEnabled', enabled);
  }

  /// ログイン時、Firestoreに保存されている値で端末側を上書きする（書き戻しは行わない）。
  Future<void> syncFromRemote(bool enabled) async {
    state = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, enabled);
  }
}

final backgroundParticlesEnabledProvider =
    NotifierProvider<BackgroundParticlesEnabledNotifier, bool>(
      BackgroundParticlesEnabledNotifier.new,
    );

/// 粒子の点の色（2026-12-10）。標準のプリセット（[kDefaultColorPresets]）、そのアカウントが登録した
/// 色、今のアクセントカラーを、重複なく並べる。粒子は装飾なので、見えにくい登録色も補正しない。
final particlePaletteProvider = Provider<List<Color>>((ref) {
  final colors = <Color>[
    for (final hex in kDefaultColorPresets) ?tryParseHexColor(hex),
    ...ref.watch(customAccentColorsProvider),
    ref.watch(accentColorProvider),
  ];
  final seen = <int>{};
  return [
    for (final c in colors)
      if (seen.add(c.toARGB32() | 0xFF000000)) c.withValues(alpha: 1),
  ];
});
