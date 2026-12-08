import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/animation_preference.dart';
import 'repository_providers.dart';

export '../utils/animation_preference.dart';

const _prefsKey = 'animationPreference';

/// 端末に保存されている初期値。保存が無い時は、端末の設定に従う。
final initialAnimationPreferenceProvider = Provider<AnimationPreference>(
  (ref) => AnimationPreference.system,
);

Future<AnimationPreference> loadInitialAnimationPreference() async {
  final prefs = await SharedPreferences.getInstance();
  final preference = AnimationPreference.parse(prefs.getString(_prefsKey));
  activeAnimationPreference = preference;
  return preference;
}

class AnimationPreferenceNotifier extends Notifier<AnimationPreference> {
  @override
  AnimationPreference build() {
    final preference = ref.watch(initialAnimationPreferenceProvider);
    activeAnimationPreference = preference;
    return preference;
  }

  Future<void> setPreference(AnimationPreference preference) async {
    await syncFromRemote(preference);
    final userId = ref.read(authStateProvider).value?.uid;
    if (userId == null) return;
    await ref
        .read(userRepositoryProvider)
        .updateUserPreference(userId, 'animationPreference', preference.name);
  }

  /// ログイン時、Firestoreに保存されている値で端末側を上書きする。
  Future<void> syncFromRemote(AnimationPreference preference) async {
    // バインディングは`state`を見ないので、先に反映する。
    activeAnimationPreference = preference;
    state = preference;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, preference.name);
  }
}

final animationPreferenceProvider =
    NotifierProvider<AnimationPreferenceNotifier, AnimationPreference>(
      AnimationPreferenceNotifier.new,
    );
