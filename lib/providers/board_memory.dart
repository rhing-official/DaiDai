import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 談論の一覧・カード・返信の、最後に届いた値の覚え（端末のメモリだけ、2026-12-08）。
/// 談論は開くたびに画面を作り直して購読し直すので、届くまでの間はこの値を出し、毎回の
/// 読み込み表示を無くす。購読は残さない。キーには、住人のidを含める。
class BoardMemory {
  final Map<String, Object> _values = {};

  T? recall<T extends Object>(String key) => _values[key] as T?;

  /// [source]に届いた値を覚えながら、そのまま流す。
  Stream<T> remember<T extends Object>(String key, Stream<T> source) =>
      source.map((value) {
        _values[key] = value;
        return value;
      });
}

final boardMemoryProvider = Provider((ref) => BoardMemory());
