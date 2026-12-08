import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../utils/media_cache.dart';

/// ぺったん画像のURLがSVGか（2026-11-17）。Storageのダウンロード用URLは
/// `?alt=media&token=...`が付くため、クエリを除いたパスの拡張子で判定する。
bool isSvgUrl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  return uri.path.toLowerCase().endsWith('.svg');
}

/// ぺったん画像（Storageの画像URL）を表示する。SVGは`Image.network`で表示できないため
/// `SvgPicture.network`に、それ以外は従来の`Image.network`に振り分ける。
/// [cacheWidth]はラスタ画像の縮小読み込み用で、SVGには効かない。
class StickerImage extends StatelessWidget {
  const StickerImage(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.cacheWidth,
    this.coverBox,
    this.errorBuilder,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final int? cacheWidth;

  /// 指定すると、この枠（論理ピクセル）を覆える大きさまで縮めて読み込む。SVGには効かない。
  final Size? coverBox;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) {
    if (isSvgUrl(url)) {
      if (MediaCache.enabled) {
        return _CachedSvg(
          url: url,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: errorBuilder,
        );
      }
      return SvgPicture.network(
        url,
        width: width,
        height: height,
        fit: fit,
        placeholderBuilder: (_) => SizedBox(width: width, height: height),
        errorBuilder: errorBuilder == null
            ? null
            : (context, error, stackTrace) =>
                  errorBuilder!(context, error, stackTrace),
      );
    }
    return Image(
      image: coverBox != null
          ? sizedNetworkImage(
              url,
              box: coverBox!,
              devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
            )
          : ResizeImage.resizeIfNeeded(
              cacheWidth,
              null,
              cachedNetworkImage(url),
            ),
      width: width,
      height: height,
      fit: fit,
      errorBuilder: errorBuilder,
    );
  }
}

/// アプリ版のSVG表示。ディスクキャッシュから読むので、オフラインでも出る。
class _CachedSvg extends StatefulWidget {
  const _CachedSvg({
    required this.url,
    this.width,
    this.height,
    required this.fit,
    this.errorBuilder,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  State<_CachedSvg> createState() => _CachedSvgState();
}

class _CachedSvgState extends State<_CachedSvg> {
  late Future<Uint8List> _bytes = MediaCache.fetchBytes(widget.url);

  @override
  void didUpdateWidget(_CachedSvg old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _bytes = MediaCache.fetchBytes(widget.url);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snap) {
        if (snap.hasError) {
          return widget.errorBuilder?.call(
                context,
                snap.error!,
                snap.stackTrace,
              ) ??
              SizedBox(width: widget.width, height: widget.height);
        }
        final data = snap.data;
        if (data == null) {
          return SizedBox(width: widget.width, height: widget.height);
        }
        return SvgPicture.memory(
          data,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
        );
      },
    );
  }
}
