import 'dart:typed_data';

import 'attachment_upload.dart' show isVideoFileName, looksLikeVideoBytes;
import 'audio_only_mp4.dart';

/// 画像として送る拡張子（2026-12-04）。デコードして表示できるものと、SVGだけ。TIFF・RAW等は、
/// 端末で表示できないのでファイルのまま。
const kImageExtensions = {
  'jpg',
  'jpeg',
  'png',
  'webp',
  'gif',
  'bmp',
  'heic',
  'heif',
  'avif',
  'svg',
};

String _extensionOf(String fileName) {
  final dot = fileName.lastIndexOf('.');
  if (dot == -1 || dot == fileName.length - 1) return '';
  return fileName.substring(dot + 1).toLowerCase();
}

bool isSvgFileName(String fileName) => _extensionOf(fileName) == 'svg';

/// 選んだファイルの送り方（`image` | `video` | `file`）を、名前・MIME・中身から決める。
/// 全ての入口（ファイル選択・写真選択・ドロップ・貼り付け）で同じ規則を使う。音声だけのmp4は、
/// 動画ではなく、ファイル。
String classifyAttachmentKind({
  required String fileName,
  required Uint8List bytes,
  String? mimeType,
}) {
  if (isVideoFileName(fileName, mimeType: mimeType) ||
      looksLikeVideoBytes(bytes)) {
    return isAudioOnlyIsoBmff(bytes) ? 'file' : 'video';
  }
  if (kImageExtensions.contains(_extensionOf(fileName))) return 'image';
  if (mimeType != null && mimeType.startsWith('image/')) {
    // MIMEが画像でも、表示できない形式（TIFF等）はファイルのまま。
    return mimeType == 'image/tiff' || mimeType == 'image/x-adobe-dng'
        ? 'file'
        : 'image';
  }
  return 'file';
}

/// バイト列の先頭が、SVGの書き出し（`<svg`、または`<?xml`の後に`<svg`）か。
bool looksLikeSvgBytes(Uint8List bytes) {
  final head = String.fromCharCodes(
    bytes.length > 512 ? bytes.sublist(0, 512) : bytes,
  ).trimLeft().toLowerCase();
  return head.startsWith('<svg') ||
      (head.startsWith('<?xml') && head.contains('<svg'));
}

/// 拡張子ごとの添付の分類（2026-12-04）。サーバーの`functions/src/attachmentKinds.json`と同じ表。
/// 食い違いは`test/attachment_kind_test.dart`が検出する。キーは分類のid、値は拡張子（小文字・ドット無し）。
const Map<String, Set<String>> kAttachmentKindExtensions = {
  'image': {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
    'bmp',
    'heic',
    'heif',
    'avif',
    'svg',
  },
  'video': {
    'mp4',
    'mov',
    'm4v',
    'webm',
    'mkv',
    'avi',
    '3gp',
    '3g2',
    'mts',
    'm2ts',
    'wmv',
    'flv',
    'ogv',
  },
  'markdown': {'md', 'markdown'},
  'text': {'txt', 'log', 'csv', 'tsv', 'json'},
  'audio': {'mp3', 'wav', 'm4a', 'ogg', 'aac', 'flac', 'opus', 'oga'},
  'pdf': {'pdf'},
  'document': {
    'doc',
    'docx',
    'xls',
    'xlsx',
    'ppt',
    'pptx',
    'odt',
    'ods',
    'odp',
    'rtf',
    'pages',
    'numbers',
    'key',
  },
  'archive': {'zip', 'rar', '7z', 'tar', 'gz', 'tgz', 'bz2', 'xz'},
  'executable': {
    'exe',
    'msi',
    'bat',
    'cmd',
    'com',
    'scr',
    'ps1',
    'vbs',
    'jar',
    'apk',
    'app',
    'dmg',
    'sh',
  },
  'other': {},
};

/// 分類のid（`image`・`video`・`markdown`・`text`・`audio`・`pdf`・`document`・`archive`・`executable`・`other`）。
String attachmentKindIdOf(String fileName) {
  final ext = _extensionOf(fileName);
  for (final entry in kAttachmentKindExtensions.entries) {
    if (entry.value.contains(ext)) return entry.key;
  }
  return 'other';
}
