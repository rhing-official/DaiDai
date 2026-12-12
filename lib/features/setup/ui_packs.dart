import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../providers/repository_providers.dart';
import '../../widgets/apply_skeleton.dart';
import 'taste_snapshot.dart';

/// UIパックの枠の数。
const kUiPackSlots = 3;

const _prefsKey = 'uiPacks';

/// UIパック1つ分（2026-12-10）。名前と、その時の設定の控え（[TasteSnapshot]）。
/// 控えは、好みの質問が触る範囲だけ。音・言語・パスコードなどは入れない。
class UiPack {
  const UiPack({required this.name, required this.snapshot});

  final String name;
  final TasteSnapshot snapshot;

  Map<String, Object?> toJson() => {'name': name, 'data': snapshot.toJson()};

  static UiPack? fromJson(Object? json) {
    if (json is! Map) return null;
    final data = json['data'];
    if (data is! Map) return null;
    final snapshot = TasteSnapshot.fromJson(data.cast<String, Object?>());
    if (snapshot == null) return null;
    return UiPack(name: (json['name'] as String?) ?? '', snapshot: snapshot);
  }

  UiPack copyWith({String? name, TasteSnapshot? snapshot}) =>
      UiPack(name: name ?? this.name, snapshot: snapshot ?? this.snapshot);
}

/// 3枠のUIパック。空の枠は`null`。アカウントに保存し（`preferences.uiPacks`）、端末にも持つ。
class UiPacksNotifier extends Notifier<List<UiPack?>> {
  @override
  List<UiPack?> build() {
    _loadLocal();
    return List<UiPack?>.filled(kUiPackSlots, null);
  }

  Future<void> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return;
    try {
      state = _parse(jsonDecode(raw) as List<dynamic>);
    } catch (_) {
      // 壊れた保存値は無視する。
    }
  }

  static List<UiPack?> _parse(List<dynamic> raw) => [
    for (var i = 0; i < kUiPackSlots; i++)
      i < raw.length ? UiPack.fromJson(raw[i]) : null,
  ];

  /// [index]の枠へ、[pack]を書く。`null`なら空にする。
  Future<void> setSlot(int index, UiPack? pack) async {
    final next = [...state];
    next[index] = pack;
    await _persist(next);
  }

  /// [index]の枠を消し、後ろの枠を前へ詰める（2026-12-12、ユーザー指示）。
  Future<void> removeSlot(int index) async {
    final next = [...state]..removeAt(index);
    while (next.length < kUiPackSlots) {
      next.add(null);
    }
    await _persist(next);
  }

  Future<void> _persist(List<UiPack?> next) async {
    state = next;
    final json = [for (final p in next) p?.toJson()];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(json));
    final userId = ref.read(authStateProvider).value?.uid;
    if (userId == null) return;
    await ref
        .read(userRepositoryProvider)
        .updateUserPreference(userId, 'uiPacks', json);
  }

  Future<void> rename(int index, String name) async {
    final pack = state[index];
    if (pack == null) return;
    await setSlot(index, pack.copyWith(name: name));
  }

  /// ログイン時、アカウントに保存されている値で端末側を上書きする。
  Future<void> syncFromRemote(List<dynamic> raw) async {
    state = _parse(raw);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode([for (final p in state) p?.toJson()]),
    );
  }
}

final uiPacksProvider = NotifierProvider<UiPacksNotifier, List<UiPack?>>(
  UiPacksNotifier.new,
);

/// 幕を掛けて、[work]を行う。UIスタイルの切り替えで、一瞬、下地が透けて白く光った不具合を
/// 避ける為、設定を書き換える間は、画面全体を不透明な幕で覆う（質問の画面の`_withCover`と同じ）。
Future<void> runWithCurtain(
  BuildContext context,
  String message,
  Future<void> Function() work,
) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final color = Theme.of(context).colorScheme.surface;
  unawaited(
    navigator.push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: false,
        transitionDuration: const Duration(milliseconds: 160),
        reverseTransitionDuration: const Duration(milliseconds: 160),
        pageBuilder: (_, _, _) => PopScope(
          canPop: false,
          // 文字ではなく、スケルトン（type reveal）で覆う（2026-12-10、ユーザー指示）。
          child: ApplySkeleton(background: color, semanticsLabel: message),
        ),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    ),
  );
  // 幕が不透明になるのを待ってから、設定を書く。
  await Future<void>.delayed(const Duration(milliseconds: 200));
  try {
    await work();
  } catch (e, st) {
    debugPrint('UIパックの適用に失敗: $e\n$st');
  }
  navigator.pop();
}
