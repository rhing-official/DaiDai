/// ブラウザの`compositionstart`・`compositionend`から、「今のキー入力はIMEの変換の操作か」を
/// 判定する（2026-12-07）。確定のEnterと`compositionend`の順はブラウザで違い、Chromeはキー入力が
/// 先、Safariは確定が先に来る。後者の為に、確定の直後も[commitGrace]の間は変換の操作とみなす。
class ImeCompositionTracker {
  ImeCompositionTracker({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  static const commitGrace = Duration(milliseconds: 100);

  final DateTime Function() _now;
  bool _composing = false;
  DateTime? _committedAt;

  void start() => _composing = true;

  void end() {
    _composing = false;
    _committedAt = _now();
  }

  /// 入力欄がフォーカスを失った。`compositionend`が届かなくても、変換中のまま残さない。
  void reset() => _composing = false;

  bool get isActive {
    if (_composing) return true;
    final committedAt = _committedAt;
    return committedAt != null && _now().difference(committedAt) < commitGrace;
  }
}
