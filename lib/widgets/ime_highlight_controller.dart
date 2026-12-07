import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/group_emoji.dart';
import 'custom_emoji_image.dart';

/// 変換中の文字の、キーボードが付けた背景色（2026-11-26）。Androidのキーボード（Gboard）は、
/// 変換中の文字の中のカーソルを内部に持ち、アプリへは「末尾にある」と伝える。代わりに、
/// カーソルより前の範囲を濃い背景色にして見せる（標準の入力欄はこれを描く）。Flutterの
/// エンジンはこの装飾を`TextField`へ渡さないため、Android側で読み取って（`ImeSpanBridge`）
/// このコントローラーへ送り、同じ背景色を描く。
@immutable
class ImeHighlight {
  const ImeHighlight(this.start, this.end, this.color);

  final int start;
  final int end;
  final Color color;

  @override
  bool operator ==(Object other) =>
      other is ImeHighlight &&
      other.start == start &&
      other.end == end &&
      other.color == color;

  @override
  int get hashCode => Object.hash(start, end, color);
}

class ImeHighlightController extends TextEditingController {
  List<ImeHighlight> _highlights = const [];

  List<ImeHighlight> get highlights => _highlights;

  /// この広場の絵文字（名前→パス）。本文の`:名前:`は、入力欄でも絵文字の画像で表示する
  /// （2026-12-01）。文字列は変えない（送信・下書きはそのまま`:名前:`）。
  Map<String, String> _customEmojis = const {};

  Map<String, String> get customEmojis => _customEmojis;

  set customEmojis(Map<String, String> value) {
    if (mapEquals(value, _customEmojis)) return;
    _customEmojis = value;
    notifyListeners();
  }

  /// 削除が、画像で表示している`:名前:`の一部に掛かったら、絵文字全体を消す（2026-12-07）。
  /// 1文字だけ消すと画像の条件から外れ、名前の文字が現れるため。
  @override
  set value(TextEditingValue newValue) {
    super.value = _deleteWholeEmojis(value, newValue);
  }

  TextEditingValue _deleteWholeEmojis(
    TextEditingValue before,
    TextEditingValue after,
  ) {
    final old = before.text;
    final text = after.text;
    final removed = old.length - text.length;
    if (_customEmojis.isEmpty || removed <= 0) return after;
    // 消えた範囲の先頭。同じ文字が続くと文字列だけでは決まらないため、カーソルを優先する。
    bool deletedAt(int i) =>
        i >= 0 &&
        i <= text.length &&
        old.substring(0, i) + old.substring(i + removed) == text;
    var start = after.selection.isCollapsed ? after.selection.baseOffset : -1;
    if (!deletedAt(start)) {
      start = 0;
      while (start < text.length && old[start] == text[start]) {
        start++;
      }
      // 連続した1範囲の削除でなければ（置き換えなど）、そのままにする。
      if (!deletedAt(start)) return after;
    }
    var from = start;
    var to = start + removed;
    for (final m in kEmojiTokenPattern.allMatches(old)) {
      if (_customEmojis[m.group(1)] == null) continue;
      if (m.start >= start + removed || m.end <= start) continue;
      if (m.start < from) from = m.start;
      if (m.end > to) to = m.end;
    }
    if (to - from == removed) return after;
    return TextEditingValue(
      text: old.replaceRange(from, to, ''),
      selection: TextSelection.collapsed(offset: from),
    );
  }

  /// [span]の各文字列の中の、登録済みの`:名前:`を、画像に置き換える。画像は文字1つ分
  /// （`:`の位置）に置き、残りの文字は幅の無い文字にして、文字数と位置を本文と揃える
  /// （カーソル・選択の位置がずれない）。
  TextSpan _withEmojis(TextSpan span, TextStyle? base) {
    if (_customEmojis.isEmpty) return span;
    final children = <InlineSpan>[];
    var changed = false;
    void visit(TextSpan s, TextStyle? inherited) {
      final style = inherited?.merge(s.style) ?? s.style;
      final text = s.text;
      if (text != null && text.isNotEmpty) {
        var last = 0;
        for (final m in kEmojiTokenPattern.allMatches(text)) {
          final path = _customEmojis[m.group(1)];
          if (path == null) continue;
          changed = true;
          if (m.start > last) {
            children.add(
              TextSpan(text: text.substring(last, m.start), style: style),
            );
          }
          final size = (style?.fontSize ?? 16) * 1.5;
          children
            ..add(
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: CustomEmojiImage(path: path, size: size),
              ),
            )
            ..add(
              TextSpan(
                text: text.substring(m.start + 1, m.end),
                style: (style ?? const TextStyle()).copyWith(
                  fontSize: 0.01,
                  letterSpacing: 0,
                  wordSpacing: 0,
                  decoration: TextDecoration.none,
                  backgroundColor: Colors.transparent,
                ),
              ),
            );
          last = m.end;
        }
        if (last < text.length) {
          children.add(TextSpan(text: text.substring(last), style: style));
        }
      }
      for (final c in s.children ?? const <InlineSpan>[]) {
        if (c is TextSpan) {
          visit(c, style);
        } else {
          children.add(c);
        }
      }
    }

    visit(span, null);
    if (!changed) return span;
    return TextSpan(style: base, children: children);
  }

  void setHighlights(List<ImeHighlight> next) {
    if (listEquals(next, _highlights)) return;
    _highlights = next;
    notifyListeners();
  }

  /// 背景色の範囲がキーボードから届かない環境（Web・PC・iOS、またはAndroidで届く前）の、全環境で
  /// 揃えるためのラベルの範囲（2026-11-26）。変換中の文字全体を薄く、先頭からカーソルまでを濃くする。
  /// Androidのキーボードが付ける背景色と同じ見た目（変換中の文字の入力中は、全体が濃い）。
  static List<ImeHighlight> _derivedHighlights(
    TextRange composing,
    TextSelection selection,
    int length,
  ) {
    final start = composing.start.clamp(0, length);
    final end = composing.end.clamp(0, length);
    final caret = selection.isValid && selection.isCollapsed
        ? selection.baseOffset.clamp(start, end)
        : end;
    return [
      ImeHighlight(start, end, const Color(0x194DB6AC)),
      if (caret > start) ImeHighlight(start, caret, const Color(0x664DB6AC)),
    ];
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final composing = value.composing;
    if (!withComposing || !composing.isValid || composing.isCollapsed) {
      final plain = super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
      return _withEmojis(plain, style);
    }
    final accent = Theme.of(context).colorScheme.primary;
    final text = value.text;
    final length = text.length;
    final highlights = _highlights.isNotEmpty
        ? _highlights
        : _derivedHighlights(composing, value.selection, length);
    final cuts = <int>{0, length};
    int clamp(int v) => v.clamp(0, length);
    cuts
      ..add(clamp(composing.start))
      ..add(clamp(composing.end));
    for (final h in highlights) {
      cuts
        ..add(clamp(h.start))
        ..add(clamp(h.end));
    }
    final sorted = cuts.toList()..sort();
    final underline = style?.merge(
      const TextStyle(decoration: TextDecoration.underline),
    );
    final children = <TextSpan>[];
    for (var i = 0; i + 1 < sorted.length; i++) {
      final a = sorted[i];
      final b = sorted[i + 1];
      if (a == b) continue;
      var segmentStyle = (a >= composing.start && b <= composing.end)
          ? underline
          : style;
      for (final h in highlights) {
        if (a >= h.start && b <= h.end) {
          // ラベルの色はアクセントカラー。濃さは、キーボードが付けた背景色の濃さ（カーソルより前が濃い）に合わせる。
          segmentStyle = (segmentStyle ?? const TextStyle()).copyWith(
            backgroundColor: accent.withValues(alpha: h.color.a),
          );
        }
      }
      children.add(TextSpan(text: text.substring(a, b), style: segmentStyle));
    }
    return _withEmojis(TextSpan(style: style, children: children), style);
  }
}

/// Android側（`ImeSpanBridge`）からの背景色の範囲を、入力中のコントローラーへ流す。
/// Android以外では何もしない（Web・PC・iOSは、そもそもこの装飾が無い、または描ける）。
class ImeSpanSync {
  ImeSpanSync._();

  static const _channel = MethodChannel('jp.rhing.daidai/ime_spans');
  static ImeHighlightController? _target;
  static bool _handlerSet = false;

  static bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static void activate(ImeHighlightController controller) {
    if (!_supported) return;
    _target = controller;
    if (!_handlerSet) {
      _handlerSet = true;
      _channel.setMethodCallHandler((call) async {
        if (call.method != 'spans') return;
        final raw = call.arguments as List<Object?>? ?? const [];
        _target?.setHighlights([
          for (final item in raw)
            if (item is List && item.length == 3)
              ImeHighlight(
                (item[0] as num).toInt(),
                (item[1] as num).toInt(),
                Color((item[2] as num).toInt()),
              ),
        ]);
      });
    }
    _channel.invokeMethod<void>('start').catchError((_) {});
  }

  static void deactivate(ImeHighlightController controller) {
    if (!_supported || _target != controller) return;
    _target = null;
    controller.setHighlights(const []);
    _channel.invokeMethod<void>('stop').catchError((_) {});
  }
}
