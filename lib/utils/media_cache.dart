import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:video_player/video_player.dart';

/// 添付・アイコン・ぺったんなどのダウンロード済みデータをディスクに残し、
/// ネット接続が無い時にもメッセージ画面で表示できるようにする（2026-12-05）。
///
/// 対象はアプリ版（Android・iOS・Windows・Linux・macOS）だけで、Web（`kIsWeb`）は
/// ブラウザのHTTPキャッシュに任せ、何もしない。取得は、表示した時にキャッシュする方式で、
/// 先読みはしない。一度も開いていないファイルは、オフラインでは出ない。
class MediaCache {
  MediaCache._();

  /// 画像・アイコン・ぺったん・動画サムネ。小さいので件数で制限する。
  static final CacheManager images = CacheManager(
    Config(
      'daidai_image_cache',
      stalePeriod: const Duration(days: 180),
      maxNrOfCacheObjects: 3000,
    ),
  );

  /// 動画本体・PDF・テキストなどのファイル。大きいので画像とは別に持つ。
  static final CacheManager files = CacheManager(
    Config(
      'daidai_file_cache',
      stalePeriod: const Duration(days: 180),
      maxNrOfCacheObjects: 300,
    ),
  );

  /// ディスクキャッシュを使うか。
  static bool get enabled => !kIsWeb;

  /// キャッシュ済みのファイルを返す。無ければnull。ネットワークには出ない。
  static Future<File?> cachedFile(String url) async {
    if (!enabled) return null;
    try {
      final info = await files.getFileFromCache(url);
      return info?.file;
    } catch (_) {
      return null;
    }
  }

  /// URLのファイルを取得して返す。キャッシュに有れば、それを返す。無く、取得も
  /// 失敗した時は例外を投げる。Webでは使えない。
  static Future<File> fetchFile(String url) => files.getSingleFile(url);

  /// URLのバイト列を返す。キャッシュに有れば、ネットワークに出ない。
  static Future<Uint8List> fetchBytes(String url) async =>
      (await fetchFile(url)).readAsBytes();

  /// PDFの参照。キャッシュ済みならファイルから開き、未取得ならネットワークから開いて、
  /// 裏でキャッシュへ保存する。Webは常にネットワークから。
  static Future<PdfDocumentRef> pdfRef(String url) async {
    final cached = await cachedFile(url);
    if (cached != null) return PdfDocumentRefFile(cached.path);
    if (enabled) {
      unawaited(files.downloadFile(url).then((_) {}, onError: (_) {}));
    }
    return PdfDocumentRefUri(Uri.parse(url));
  }

  /// 動画の再生用コントローラー。キャッシュ済みならファイルから、未取得ならネットワークから
  /// 再生し、裏でキャッシュへ保存する（[download]がfalseなら保存しない）。Webは常にネットワークから。
  static Future<VideoPlayerController> videoController(
    String url, {
    bool download = true,
  }) async {
    final cached = await cachedFile(url);
    if (cached != null) return VideoPlayerController.file(cached);
    if (enabled && download) {
      unawaited(files.downloadFile(url).then((_) {}, onError: (_) {}));
    }
    return VideoPlayerController.networkUrl(Uri.parse(url));
  }
}

/// `Image.network`・`NetworkImage`の代わりに使う。アプリ版はディスクキャッシュを通し、
/// Webは`NetworkImage`のまま。
ImageProvider cachedNetworkImage(String url) =>
    MediaCache.enabled ? CachedNetworkImageProvider(url) : NetworkImage(url);

/// 画像を、論理ピクセルの枠[box]を覆える大きさまで縮めて読み込む（2026-12-08）。添付の写真を
/// 小さな枠に原寸のまま読み込むと、GPUのメモリが1GBを超え、描画が重くなって、端末に強制終了された。
/// 比率は変えず、拡大もしない。[box]の片方が0なら、もう片方だけで大きさを決める。
/// 拡大表示のように原寸が要る所では使わない。
class CoverResizeImage extends ImageProvider<CoverResizeImageKey> {
  const CoverResizeImage(
    this.inner, {
    required this.width,
    required this.height,
  });

  final ImageProvider inner;

  /// 覆う枠の大きさ（物理ピクセル）。
  final int width;
  final int height;

  /// 原寸[intrinsicWidth]×[intrinsicHeight]の画像を、読み込む大きさ。
  @visibleForTesting
  ui.TargetImageSize targetSize(int intrinsicWidth, int intrinsicHeight) {
    final scale = math.max(width / intrinsicWidth, height / intrinsicHeight);
    if (scale <= 0 || scale >= 1) {
      return ui.TargetImageSize(width: intrinsicWidth, height: intrinsicHeight);
    }
    return ui.TargetImageSize(
      width: math.max(1, (intrinsicWidth * scale - 1e-6).ceil()),
      height: math.max(1, (intrinsicHeight * scale - 1e-6).ceil()),
    );
  }

  @override
  Future<CoverResizeImageKey> obtainKey(ImageConfiguration configuration) {
    Completer<CoverResizeImageKey>? completer;
    SynchronousFuture<CoverResizeImageKey>? sync;
    inner.obtainKey(configuration).then((key) {
      final result = CoverResizeImageKey(key, width, height);
      if (completer == null) {
        sync = SynchronousFuture<CoverResizeImageKey>(result);
      } else {
        completer.complete(result);
      }
    });
    if (sync != null) return sync!;
    completer = Completer<CoverResizeImageKey>();
    return completer.future;
  }

  @override
  ImageStreamCompleter loadImage(
    CoverResizeImageKey key,
    ImageDecoderCallback decode,
  ) => inner.loadImage(
    key.innerKey,
    (buffer, {getTargetSize}) => decode(buffer, getTargetSize: targetSize),
  );

  @override
  bool operator ==(Object other) =>
      other is CoverResizeImage &&
      other.inner == inner &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(inner, width, height);
}

@immutable
class CoverResizeImageKey {
  const CoverResizeImageKey(this.innerKey, this.width, this.height);

  final Object innerKey;
  final int width;
  final int height;

  @override
  bool operator ==(Object other) =>
      other is CoverResizeImageKey &&
      other.innerKey == innerKey &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(innerKey, width, height);
}

/// [cachedNetworkImage]を、枠[box]の大きさで読み込む。
ImageProvider sizedNetworkImage(
  String url, {
  required Size box,
  required double devicePixelRatio,
}) => CoverResizeImage(
  cachedNetworkImage(url),
  width: (box.width * devicePixelRatio).ceil(),
  height: (box.height * devicePixelRatio).ceil(),
);

/// URLを持つ画像プロバイダーから、そのURLを返す。持たなければnull。
String? imageProviderUrl(ImageProvider provider) {
  if (provider is NetworkImage) return provider.url;
  if (provider is CachedNetworkImageProvider) return provider.url;
  return null;
}

/// ディスクキャッシュ経由で画像を読む[ImageProvider]。
class CachedNetworkImageProvider
    extends ImageProvider<CachedNetworkImageProvider> {
  const CachedNetworkImageProvider(this.url);

  final String url;

  @override
  Future<CachedNetworkImageProvider> obtainKey(
    ImageConfiguration configuration,
  ) => SynchronousFuture<CachedNetworkImageProvider>(this);

  @override
  ImageStreamCompleter loadImage(
    CachedNetworkImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _load(decode),
      scale: 1.0,
      debugLabel: url,
    );
  }

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final bytes = await MediaCache.images
        .getSingleFile(url)
        .then((f) => f.readAsBytes());
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    return decode(buffer);
  }

  @override
  bool operator ==(Object other) =>
      other is CachedNetworkImageProvider && other.url == url;

  @override
  int get hashCode => url.hashCode;

  @override
  String toString() => 'CachedNetworkImageProvider("$url")';
}
