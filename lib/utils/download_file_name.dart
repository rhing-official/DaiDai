/// 端末の写真へ入れる種類。
enum GalleryKind { image, video }

const _imageExtensions = {
  'jpg', 'jpeg', 'png', 'gif', 'webp', 'heic', 'heif', 'bmp', //
};
const _videoExtensions = {'mp4', 'mov', 'm4v', 'webm', '3gp', 'mkv'};

/// ファイル名の拡張子から、写真へ入れる種類を返す。画像・動画でなければnull。
GalleryKind? galleryKindOf(String fileName) {
  final dot = fileName.lastIndexOf('.');
  if (dot < 0) return null;
  final extension = fileName.substring(dot + 1).toLowerCase();
  if (_imageExtensions.contains(extension)) return GalleryKind.image;
  if (_videoExtensions.contains(extension)) return GalleryKind.video;
  return null;
}

/// 保存先に使えない文字を除いた名前。空なら`file`。
String safeFileName(String fileName) {
  final cleaned = fileName
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_')
      .replaceFirst(RegExp(r'^\.+'), '')
      .trim();
  return cleaned.isEmpty ? 'file' : cleaned;
}

/// [directory]の中で、まだ無いパス。同じ名前が有れば`名前 (1).拡張子`にする。
String uniqueFilePath(
  String directory,
  String fileName,
  bool Function(String path) exists,
) {
  final dot = fileName.lastIndexOf('.');
  final base = dot > 0 ? fileName.substring(0, dot) : fileName;
  final extension = dot > 0 ? fileName.substring(dot) : '';
  var path = '$directory/$fileName';
  for (var i = 1; exists(path); i++) {
    path = '$directory/$base ($i)$extension';
  }
  return path;
}
