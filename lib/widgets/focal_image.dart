import '../utils/media_cache.dart';
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/profile_card.dart';

/// [box]いっぱいに[image]を`cover`で敷き、[focal]の拡大率・位置を反映した時の
/// 画像の描画矩形（[box]の座標系）を返す（2026-10-11追加）。
/// 拡大率1・位置(0,0)なら従来の`BoxFit.cover`＋中央と同じ。[ImageFocal.dx]/
/// [ImageFocal.dy]は`Alignment`と同じ意味で、-1で画像の左/上端が、1で右/下端が
/// [box]の端に揃う。
Rect focalImageRect({
  required Size box,
  required Size image,
  required ImageFocal focal,
}) {
  final sx = box.width / image.width;
  final sy = box.height / image.height;
  final cover = (sx > sy ? sx : sy) * focal.scale;
  final w = image.width * cover;
  final h = image.height * cover;
  return Rect.fromLTWH(
    -(w - box.width) / 2 * (1 + focal.dx),
    -(h - box.height) / 2 * (1 + focal.dy),
    w,
    h,
  );
}

/// ドラッグ（[delta]px）とピンチ・ホイール（[scaleFactor]倍）を反映した新しい
/// [ImageFocal]。指で画像をつかんで動かす感覚になるよう、画像が動く量が指の
/// 移動量と一致するように位置を換算する（画像が[box]に対して余っていない軸は
/// 動かせないので位置は変えない）。
ImageFocal focalAfterGesture({
  required ImageFocal focal,
  required Size box,
  required Size image,
  Offset delta = Offset.zero,
  double scaleFactor = 1,
  Offset? anchor,
}) {
  final before = focalImageRect(box: box, image: image, focal: focal);
  var next = focal.copyWith(scale: focal.scale * scaleFactor);
  var rect = focalImageRect(box: box, image: image, focal: next);
  // ピンチの中心[anchor]（[box]の中心からの相対位置）の下にある画像上の点が、
  // 拡大・縮小しても同じ場所に留まるように位置を補正する（2026-10-13）。
  if (anchor != null && scaleFactor != 1) {
    final px = box.width / 2 + anchor.dx;
    final py = box.height / 2 + anchor.dy;
    final u = (px - before.left) / before.width;
    final v = (py - before.top) / before.height;
    final extraW = rect.width - box.width;
    final extraH = rect.height - box.height;
    next = next.copyWith(
      dx: extraW > 0.5
          ? (-2 * (px - u * rect.width) / extraW - 1).clamp(-1.0, 1.0)
          : next.dx,
      dy: extraH > 0.5
          ? (-2 * (py - v * rect.height) / extraH - 1).clamp(-1.0, 1.0)
          : next.dy,
    );
    rect = focalImageRect(box: box, image: image, focal: next);
  }
  final extraW = rect.width - box.width;
  final extraH = rect.height - box.height;
  return next.copyWith(
    dx: extraW > 0.5 ? next.dx - 2 * delta.dx / extraW : next.dx,
    dy: extraH > 0.5 ? next.dy - 2 * delta.dy / extraH : next.dy,
  );
}

final _alphaCache = <String, Future<bool>>{};

/// 画像に透けている画素（アルファが255未満）が1つでもあるか（2026-11-14）。アイコンの
/// 背景色の選択欄を、透過画像の時だけ出す為の判定。形式（PNG・WebP・GIF）に依らず、
/// デコード後の画素で見る。大きい画像は長辺256px程度に縮めて調べる。取得・デコードに
/// 失敗したらfalse。[ImageProvider]が[NetworkImage]なら、URL単位で結果を覚える。
Future<bool> resolveImageHasAlpha(ImageProvider provider) {
  final url = imageProviderUrl(provider);
  if (url != null) {
    return _alphaCache.putIfAbsent(url, () => _computeImageHasAlpha(provider));
  }
  return _computeImageHasAlpha(provider);
}

Future<bool> _computeImageHasAlpha(ImageProvider provider) async {
  final completer = Completer<ui.Image?>();
  final stream = ResizeImage(
    provider,
    width: 256,
    allowUpscaling: false,
  ).resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      if (!completer.isCompleted) completer.complete(info.image);
      stream.removeListener(listener);
    },
    onError: (_, _) {
      if (!completer.isCompleted) completer.complete(null);
      stream.removeListener(listener);
    },
  );
  stream.addListener(listener);
  try {
    final image = await completer.future;
    if (image == null) return false;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) return false;
    for (var i = 3; i < data.lengthInBytes; i += 4) {
      if (data.getUint8(i) < 255) return true;
    }
    return false;
  } catch (_) {
    return false;
  }
}

/// 画像のピクセルサイズを取得する（フォーカル計算用）。取得に失敗したらnull。
Future<Size?> resolveImageSize(ImageProvider provider) {
  final completer = Completer<Size?>();
  final stream = provider.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      if (!completer.isCompleted) {
        completer.complete(
          Size(info.image.width.toDouble(), info.image.height.toDouble()),
        );
      }
      stream.removeListener(listener);
    },
    onError: (_, _) {
      if (!completer.isCompleted) completer.complete(null);
      stream.removeListener(listener);
    },
  );
  stream.addListener(listener);
  return completer.future;
}

/// 画像のピクセルサイズを、URL単位で覚えておく（2026-12-02）。一覧の行は、選択を変えるたびに
/// 作り直される為、作り直しのたびにサイズを調べ直すと、その間だけ`cover`の中央で出て、サイズが
/// 分かった時に焦点の位置へ跳ぶ（焦点を調整した広場のアイコンだけが跳ねた不具合）。
final _sizeCache = <String, Size>{};

/// 画像の大きさを、起動の前に覚えておいた値で埋める（2026-12-22）。焦点付きのアイコンは、
/// 大きさが分かるまで何も描かない為、起動直後の語らい一覧で、行より遅れて出ていた。
void rememberFocalImageSize(String url, Size size) {
  _sizeCache.putIfAbsent(url, () => size);
}

/// [rememberFocalImageSize]・実際の読み込みで分かった、画像の大きさ。まだ分からなければnull。
Size? focalImageSizeOf(String url) => _sizeCache[url];

/// テスト用: 画像の大きさが既に分かっている状態にする（作り直した直後のフレームの確認）。
@visibleForTesting
void debugSeedFocalImageSize(String url, Size size) => _sizeCache[url] = size;

/// テスト用: 覚えた大きさを消す。
@visibleForTesting
void debugClearFocalImageSizes() => _sizeCache.clear();

/// カードの背景・円形アイコンとして画像を表示する。[focal]がnull（又は既定）
/// なら従来の`BoxFit.cover`＋中央と同じ。位置が指定されている場合、画像の
/// サイズが分かるまでは何も描かない（仮の位置で描くと、分かった時に跳ぶ為）。
class FocalImage extends StatefulWidget {
  const FocalImage({required this.url, this.focal, super.key});

  final String url;
  final ImageFocal? focal;

  @override
  State<FocalImage> createState() => _FocalImageState();
}

class _FocalImageState extends State<FocalImage> {
  late Size? _imageSize = _sizeCache[widget.url];
  bool _resolving = false;
  late ImageProvider _provider = cachedNetworkImage(widget.url);

  bool get _hasFocal => widget.focal != null && !widget.focal!.isDefault;

  @override
  void didUpdateWidget(FocalImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _provider = cachedNetworkImage(widget.url);
      _imageSize = _sizeCache[widget.url];
    }
  }

  void _resolveSize() {
    if (_resolving) return;
    _resolving = true;
    final url = widget.url;
    resolveImageSize(_provider).then((size) {
      _resolving = false;
      if (size != null) _sizeCache[url] = size;
      if (mounted && size != null) setState(() => _imageSize = size);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasFocal) {
      return Image(
        image: _provider,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    }
    final size = _imageSize;
    if (size == null) {
      _resolveSize();
      return const SizedBox.expand();
    }
    final focal = widget.focal!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final rect = focalImageRect(
          box: constraints.biggest,
          image: size,
          focal: focal,
        );
        return ClipRect(
          child: Stack(
            children: [
              Positioned.fromRect(
                rect: rect,
                child: Image(
                  image: _provider,
                  fit: BoxFit.fill,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
