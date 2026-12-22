import 'dart:async';
import 'dart:convert';

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/profile_card.dart';
import '../utils/media_cache.dart';
import '../widgets/focal_image.dart';

const _prefsKey = 'talkIconCache';

/// 覚えておく件数の上限。古いものから捨てる。
const _maxEntries = 300;

/// 語らい一覧に出した相手のアイコンの、端末に覚える分（2026-12-22）。
///
/// 名前は[TalkNameCache]で覚えて、最初のフレームから出していたが、アイコンは、一覧の通知、相手の
/// 文書の最初の通知、画像の読み込み、画像の大きさの判明、の4つを直列に待ってから描いていた為、
/// 起動直後に、行より遅れて出ていた。URL・焦点・画像の大きさを覚え、起動の直後に画像を先に
/// 読み込む（[warmUpTalkIcons]）ことで、行ができた最初のフレームから描く。
/// 端末だけに保存し、アカウントでは同期しない。
class TalkIconEntry {
  const TalkIconEntry({required this.url, this.focal, this.width, this.height});

  final String url;
  final ImageFocal? focal;
  final double? width;
  final double? height;

  Size? get size =>
      (width != null && height != null && width! > 0 && height! > 0)
      ? Size(width!, height!)
      : null;

  Map<String, dynamic> toJson() => {
    'u': url,
    if (focal != null) 'f': focal!.toJson(),
    if (width != null) 'w': width,
    if (height != null) 'h': height,
  };

  static TalkIconEntry? fromJson(Object? json) {
    if (json is! Map) return null;
    final url = json['u'];
    if (url is! String || url.isEmpty) return null;
    final w = json['w'];
    final h = json['h'];
    return TalkIconEntry(
      url: url,
      focal: ImageFocal.fromJson(json['f']),
      width: w is num && w.isFinite ? w.toDouble() : null,
      height: h is num && h.isFinite ? h.toDouble() : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TalkIconEntry &&
      other.url == url &&
      other.focal == focal &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(url, focal, width, height);
}

final initialTalkIconCacheProvider = Provider<Map<String, TalkIconEntry>>(
  (ref) => const {},
);

Future<Map<String, TalkIconEntry>> loadInitialTalkIconCache() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_prefsKey);
  if (raw == null) return const {};
  try {
    final result = <String, TalkIconEntry>{};
    for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries) {
      final entry = TalkIconEntry.fromJson(e.value);
      if (entry != null) result[e.key] = entry;
    }
    return result;
  } catch (_) {
    return const {};
  }
}

/// 起動の直後に、覚えた画像を先に読み込む（2026-12-22）。一覧の通知（約250ms）を待つ間に、
/// ディスクキャッシュからの読み込みとデコードを済ませ、行ができた最初のフレームで、画像が
/// 同期的に描かれるようにする。画像の大きさも、焦点付きのアイコンが待たないように先に入れる。
/// 待たずに呼ぶ。失敗しても何も起きない。
void warmUpTalkIcons(Map<String, TalkIconEntry> entries) {
  seedTalkIconSizes(entries);
  final seen = <String>{};
  for (final entry in entries.values) {
    if (!seen.add(entry.url)) continue;
    try {
      final stream = cachedNetworkImage(
        entry.url,
      ).resolve(ImageConfiguration.empty);
      late final ImageStreamListener listener;
      listener = ImageStreamListener((info, _) {
        rememberFocalImageSize(
          entry.url,
          Size(info.image.width.toDouble(), info.image.height.toDouble()),
        );
        stream.removeListener(listener);
      }, onError: (_, _) => stream.removeListener(listener));
      stream.addListener(listener);
    } catch (_) {}
  }
}

/// 覚えた画像の大きさを、[FocalImage]の覚えへ入れる。読み込みを待たずに済む（同期）。
void seedTalkIconSizes(Map<String, TalkIconEntry> entries) {
  for (final entry in entries.values) {
    final size = entry.size;
    if (size != null) rememberFocalImageSize(entry.url, size);
  }
}

/// 画面の組み立て中に書き込むので、通知はしない（読む側は、相手の読み込みで組み直される）。
class TalkIconCache {
  TalkIconCache(Map<String, TalkIconEntry> initial) : _entries = {...initial};

  final Map<String, TalkIconEntry> _entries;
  bool _saveScheduled = false;

  static String _key(String viewerId, String conversationId) =>
      '$viewerId/$conversationId';

  TalkIconEntry? read(String viewerId, String conversationId) =>
      _entries[_key(viewerId, conversationId)];

  /// 相手の文書が届いて、アイコンが決まった時に呼ぶ。画像の大きさが分かっていれば一緒に覚える。
  void remember(
    String viewerId,
    String conversationId,
    String url,
    ImageFocal? focal,
  ) {
    final size = focalImageSizeOf(url);
    final next = TalkIconEntry(
      url: url,
      focal: focal,
      width: size?.width,
      height: size?.height,
    );
    final key = _key(viewerId, conversationId);
    final current = _entries[key];
    if (current == next) return;
    // 大きさがまだ分からない間は、同じ画像の覚えた大きさを残す。
    final merged = (next.size == null && current != null && current.url == url)
        ? TalkIconEntry(
            url: url,
            focal: focal,
            width: current.width,
            height: current.height,
          )
        : next;
    if (current == merged) return;
    _entries.remove(key);
    _entries[key] = merged;
    while (_entries.length > _maxEntries) {
      _entries.remove(_entries.keys.first);
    }
    _scheduleSave();
  }

  /// 相手の文書が確定して、アイコンが無いと分かった時に呼ぶ。覚えた分を捨てる。
  void forget(String viewerId, String conversationId) {
    if (_entries.remove(_key(viewerId, conversationId)) != null) {
      _scheduleSave();
    }
  }

  void _scheduleSave() {
    if (_saveScheduled) return;
    _saveScheduled = true;
    scheduleMicrotask(() async {
      _saveScheduled = false;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode({for (final e in _entries.entries) e.key: e.value.toJson()}),
      );
    });
  }
}

final talkIconCacheProvider = Provider<TalkIconCache>(
  (ref) => TalkIconCache(ref.watch(initialTalkIconCacheProvider)),
);
