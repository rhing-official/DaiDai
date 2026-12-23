import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _prefsKey = 'talkShapeCache';

/// 名前が分からない行の、仮の文字数。
const kSkeletonNameLength = 6;

/// 語らい一覧の一対の行の形を、端末に覚える（2026-12-23）。ログイン中の骨組みを、前回と同じ
/// 件数と名前の幅で出す為。覚えるのは行ごとの名前の文字数だけで、名前や本文は保存しない。
/// アカウントに紐づく設定なので、アカウントの切り替えで入れ替わる（`account_local_state.dart`）。
/// nullは記録が無いことを、空の並びは一対が無いことを表す。
final initialTalkShapeCacheProvider = Provider<List<int>?>((ref) => null);

Future<List<int>?> loadInitialTalkShapeCache() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getStringList(_prefsKey);
  if (raw == null) return null;
  return [for (final v in raw) ?int.tryParse(v)];
}

/// 画面の組み立て中に書き込むので、通知はしない。
class TalkShapeCache {
  TalkShapeCache(this._lengths);

  List<int>? _lengths;
  bool _saveScheduled = false;

  List<int>? read() => _lengths;

  void remember(List<int> nameLengths) {
    if (listEquals(_lengths, nameLengths)) return;
    _lengths = nameLengths;
    if (_saveScheduled) return;
    _saveScheduled = true;
    scheduleMicrotask(() async {
      _saveScheduled = false;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, [for (final n in _lengths!) '$n']);
    });
  }
}

final talkShapeCacheProvider = Provider<TalkShapeCache>(
  (ref) => TalkShapeCache(ref.watch(initialTalkShapeCacheProvider)),
);
