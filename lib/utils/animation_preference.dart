/// アニメーションを動かすか（2026-12-08）。選択の動き・画面遷移・読み込み中の表示などは対象外。
enum AnimationPreference {
  /// 端末の「動きを減らす」「アニメーションを削除」の設定に従う。既定。
  system,

  /// 端末の設定に関わらず動かす。
  on,

  /// 端末の設定に関わらず止める。
  off;

  static AnimationPreference parse(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return system;
  }
}

/// 今の設定。`AppAnimationBinding`は`ref`を持たない為、`animationPreferenceProvider`が
/// 起動時の読み込み・変更・同期のたびに更新する。
AnimationPreference activeAnimationPreference = AnimationPreference.system;
