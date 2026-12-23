import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 相手の`users`文書の購読（`watchUser`）の失敗を、端末内に直近[_maxEntries]件だけ残す診断の記録
/// （2026-12-22）。Androidで、名前がRhing Seedのまま、アイコンが出ないまま戻らなくなる件で、
/// 失敗の引き金（権限・回線の切り替え・停止・節電）を、実際の端末で見分ける為。
///
/// 残すのは、時刻・出来事の種類・Firestoreのエラーコード・ログイン済みか・アプリの前面か背面か、
/// だけ。住人のid・名前・メッセージは残さない。端末の外へは送らない。
class UserWatchLog {
  UserWatchLog._();

  static final UserWatchLog instance = UserWatchLog._();

  static const _prefsKey = 'userWatchLog';
  static const _maxEntries = 50;

  final List<String> _entries = [];
  bool _loaded = false;
  bool _saveScheduled = false;
  String _lifecycle = 'unknown';
  _LifecycleProbe? _probe;

  List<String> get entries => List.unmodifiable(_entries);

  /// 前面・背面の変化も、出来事として残す。最初の記録の時に、1度だけ監視を始める。
  void _ensureProbe() {
    if (_probe != null) return;
    // 診断が本体を壊さない。バインディングの無い環境（素の単体テストなど）では、
    // `WidgetsBinding.instance`が例外を投げ、購読の作成ごと失敗するため、監視を諦める。
    try {
      final binding = WidgetsBinding.instance;
      _lifecycle = binding.lifecycleState?.name ?? 'unknown';
      _probe = _LifecycleProbe((state) {
        _lifecycle = state.name;
        record('lifecycle', detail: state.name);
      });
      binding.addObserver(_probe!);
    } catch (_) {
      _probe = null;
    }
  }

  /// [event]は短い種類名（`error`・`stall`・`value`など）。[detail]は、エラーコードなど。
  /// [signedIn]は、購読した時にログイン済みだったか。
  void record(String event, {String? detail, bool? signedIn}) {
    _ensureProbe();
    final parts = <String>[
      DateTime.now().toIso8601String(),
      event,
      ?detail,
      if (signedIn != null) 'signedIn=$signedIn',
      'app=$_lifecycle',
    ];
    final line = parts.join(' ');
    debugPrint('[userWatch] $line');
    _entries.add(line);
    while (_entries.length > _maxEntries) {
      _entries.removeAt(0);
    }
    _scheduleSave();
  }

  /// 起動時に、前回までの記録を読み込む。記録の前に、1度だけ呼ぶ。
  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return;
    try {
      final saved = (jsonDecode(raw) as List).whereType<String>().toList();
      _entries.insertAll(0, saved);
      while (_entries.length > _maxEntries) {
        _entries.removeAt(0);
      }
    } catch (_) {}
  }

  void _scheduleSave() {
    if (_saveScheduled) return;
    _saveScheduled = true;
    scheduleMicrotask(() async {
      _saveScheduled = false;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefsKey, jsonEncode(_entries));
      } catch (_) {
        // 保存の失敗で、アプリを落とさない。
      }
    });
  }
}

class _LifecycleProbe with WidgetsBindingObserver {
  _LifecycleProbe(this._onChange);
  final void Function(AppLifecycleState) _onChange;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _onChange(state);
}
