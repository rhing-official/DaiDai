import 'package:flutter/widgets.dart';

import 'animation_preference.dart';

/// アプリのアニメーションの設定（[activeAnimationPreference]）を、全ての`AnimationController`へ
/// 反映するバインディング（2026-12-08。以前は常に動かしていた）。
///
/// `Switch`・暗黙的アニメーション等の`AnimationController`は、`MediaQuery`ではなく
/// `SemanticsBinding.disableAnimations`を直接参照し、真だと所要時間を5%にして一瞬で終わらせる。
/// 画面遷移と選択の動きは、`AnimationBehavior.preserve`を指定して、この値の影響を受けない。
/// OSの設定自体は変えない。
class AppAnimationBinding extends WidgetsFlutterBinding {
  AppAnimationBinding();

  static AppAnimationBinding? _instance;

  /// `WidgetsFlutterBinding.ensureInitialized()`の代わりに`main()`の最初で呼ぶ。
  static WidgetsBinding ensureInitialized() {
    _instance ??= AppAnimationBinding();
    return WidgetsBinding.instance;
  }

  @override
  bool get disableAnimations => resolveDisableAnimations(
    activeAnimationPreference,
    device: super.disableAnimations,
  );
}

/// アニメーションを止めるか。[device]は端末の設定の値。
bool resolveDisableAnimations(
  AnimationPreference preference, {
  required bool device,
}) => switch (preference) {
  AnimationPreference.system => device,
  AnimationPreference.on => false,
  AnimationPreference.off => true,
};
