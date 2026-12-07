import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import 'auto_dismiss_banner.dart';
import 'download_file_name.dart';
import 'media_cache.dart';

/// 保存の結果。[handled]は、ブラウザやOSの画面に任せ、アプリからは知らせないもの。
enum DownloadResult { photos, downloadsFolder, handled, denied, failed }

/// URLのファイルを、端末へ保存し、結果を通知バナーで知らせる。
Future<void> downloadWithBanner(
  BuildContext context,
  Strings strings, {
  required String url,
  required String fileName,
}) async {
  // 保存の間に画面が閉じても知らせられるよう、先に取っておく。
  final overlay = Overlay.maybeOf(context);
  final result = await downloadUrlToDevice(url, fileName: fileName);
  final message = switch (result) {
    DownloadResult.photos => strings.downloadSavedToPhotos,
    DownloadResult.downloadsFolder => strings.downloadSavedToFolder,
    DownloadResult.handled => null,
    DownloadResult.denied => strings.chatScreenshotPhotoPermissionDeniedMessage,
    DownloadResult.failed => strings.downloadFailed,
  };
  if (message == null || overlay == null || !overlay.mounted) return;
  showAutoDismissBannerIn(
    overlay,
    message: message,
    kind:
        result == DownloadResult.photos ||
            result == DownloadResult.downloadsFolder
        ? BannerKind.success
        : BannerKind.failure,
  );
}

/// URLのファイルを、端末へ保存する（2026-11-29、アプリ版は2026-12-07）。
///
/// - Web: 別タブに開くだけだと、画像・動画・PDFは保存されない（ストレージのURLは別オリジンで、
///   `download`属性が効かない）。バイト列を取得して`file_picker`の`saveFile`（Web=ダウンロード）で
///   保存する。取得に失敗したら、別タブで開く。
/// - Android・iOS: 画像・動画は写真へ直接保存する。他のファイルは、保存先を選ぶ画面を出す。
/// - Windows・Linux・macOS: ダウンロードフォルダへ直接保存する。
///
/// アプリ版は、失敗しても外部のブラウザを開かない。
Future<DownloadResult> downloadUrlToDevice(
  String url, {
  required String fileName,
}) async {
  if (kIsWeb) return _downloadOnWeb(url, fileName);
  try {
    final source = await MediaCache.fetchFile(url);
    final name = safeFileName(fileName);
    final mobile =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (!mobile) {
      final directory = await getDownloadsDirectory();
      if (directory == null) return DownloadResult.failed;
      await source.copy(
        uniqueFilePath(directory.path, name, (p) => File(p).existsSync()),
      );
      return DownloadResult.downloadsFolder;
    }
    final media = galleryKindOf(name);
    if (media == null) {
      await FilePicker.saveFile(
        fileName: name,
        bytes: await source.readAsBytes(),
      );
      return DownloadResult.handled;
    }
    return await _saveToPhotos(source, name, media);
  } on GalException catch (e, st) {
    debugPrint('写真への保存に失敗: $e\n$st');
    return e.type == GalExceptionType.accessDenied
        ? DownloadResult.denied
        : DownloadResult.failed;
  } catch (e, st) {
    debugPrint('ダウンロードに失敗: $e\n$st');
    return DownloadResult.failed;
  }
}

Future<DownloadResult> _saveToPhotos(
  File source,
  String name,
  GalleryKind media,
) async {
  if (!await Gal.hasAccess() && !await Gal.requestAccess()) {
    return DownloadResult.denied;
  }
  // キャッシュのファイルは拡張子が無いことが有るので、元の名前の一時ファイルを渡す。
  final temp = await (await getTemporaryDirectory()).createTemp('daidai_dl');
  try {
    final copy = await source.copy('${temp.path}/$name');
    if (media == GalleryKind.video) {
      await Gal.putVideo(copy.path);
    } else {
      await Gal.putImage(copy.path);
    }
    return DownloadResult.photos;
  } finally {
    await temp.delete(recursive: true);
  }
}

Future<DownloadResult> _downloadOnWeb(String url, String fileName) async {
  try {
    final response = await http.get(Uri.parse(url));
    if (response.statusCode == 200) {
      await FilePicker.saveFile(
        fileName: fileName,
        bytes: response.bodyBytes,
        mimeType:
            response.headers['content-type'] ?? 'application/octet-stream',
      );
      return DownloadResult.handled;
    }
  } catch (e, st) {
    debugPrint('ダウンロードの取得に失敗: $e\n$st');
  }
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  return DownloadResult.handled;
}
