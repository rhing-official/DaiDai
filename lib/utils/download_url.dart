import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

/// URLのファイルを、端末へ保存する（2026-11-29）。
///
/// Webでは、`launchUrl`で別タブに開くだけだと、画像・動画・PDFは保存されず、タブに表示される
/// （ストレージのURLは別オリジンで、`download`属性が効かない。Vivaldiで報告）。バイト列を
/// 取得して、`file_picker`の`saveFile`（Web=ダウンロード）で保存する。取得に失敗したら、従来どおり
/// 別タブで開く。Web以外は、従来どおり外部のアプリ・ブラウザで開く。
Future<void> downloadUrlToDevice(String url, {required String fileName}) async {
  if (kIsWeb) {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        await FilePicker.saveFile(
          fileName: fileName,
          bytes: response.bodyBytes,
          mimeType:
              response.headers['content-type'] ?? 'application/octet-stream',
        );
        return;
      }
    } catch (e, st) {
      debugPrint('ダウンロードの取得に失敗: $e\n$st');
    }
  }
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}
