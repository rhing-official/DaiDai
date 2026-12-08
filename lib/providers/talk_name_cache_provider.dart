import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _prefsKey = 'talkNameCache';

/// 語らい一覧に出した一対の相手の名前を、端末に覚える（2026-12-08）。相手の読み込みが済むまで
/// Rhing Seedを出して後で呼び名へ入れ替わる為、読み込み中は前回の名前を出す。端末だけに保存し、
/// アカウントでは同期しない。起動前に読み込んだ値を`main()`が渡す。
final initialTalkNameCacheProvider = Provider<Map<String, String>>(
  (ref) => const {},
);

Future<Map<String, String>> loadInitialTalkNameCache() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_prefsKey);
  if (raw == null) return const {};
  try {
    return {
      for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries)
        if (e.value is String) e.key: e.value as String,
    };
  } catch (_) {
    return const {};
  }
}

/// 画面の組み立て中に書き込むので、通知はしない（読む側は、相手の読み込みで組み直される）。
class TalkNameCache {
  TalkNameCache(Map<String, String> initial) : _names = {...initial};

  final Map<String, String> _names;
  bool _saveScheduled = false;

  static String _key(String viewerId, String conversationId) =>
      '$viewerId/$conversationId';

  String? read(String viewerId, String conversationId) =>
      _names[_key(viewerId, conversationId)];

  void remember(String viewerId, String conversationId, String name) {
    final key = _key(viewerId, conversationId);
    if (_names[key] == name) return;
    _names[key] = name;
    if (_saveScheduled) return;
    _saveScheduled = true;
    scheduleMicrotask(() async {
      _saveScheduled = false;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(_names));
    });
  }
}

final talkNameCacheProvider = Provider<TalkNameCache>(
  (ref) => TalkNameCache(ref.watch(initialTalkNameCacheProvider)),
);
