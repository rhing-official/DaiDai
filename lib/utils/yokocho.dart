import 'package:flutter/foundation.dart';

import 'kiwami.dart';

/// daidai横丁（ぺったんのWebストア、HomePage-Rhingリポジトリ）のトップ。
const kYokochoUrl = 'https://rhing.jp/daidai-yokocho';

/// アプリ内からdaidai横丁へのリンクを出してよいか（2026-11-13）。
///
/// iOS App Store・Google Playのストア版は、外部サイトへの購入誘導にストアの
/// プログラム登録・課金（IAP/Play課金）の併設が要るため、登録するまでは出さない。
/// Web・デスクトップ・APKの直接配布（[PurchaseChannel.standard]）では出す。
/// 詳細は`文書/手数料対策.md`。
bool yokochoLinksAllowed() =>
    currentPurchaseChannel() == PurchaseChannel.standard;

/// 横丁のURL。[packId]があればそのぺったんのページ、無ければトップ。
/// [platform]は横丁側が手数料込みの価格表示を出し分けるための値。
Uri yokochoUri({String? packId, String? platform}) {
  final base = packId == null ? kYokochoUrl : '$kYokochoUrl/$packId';
  final uri = Uri.parse(base);
  return platform == null
      ? uri
      : uri.replace(queryParameters: {'platform': platform});
}

/// アプリ内の横丁タブ（メニューチップ）を出すか（2026-11-28）。Android・iOSのアプリだけ。
/// 横丁のWebをWebViewで開くので、WebViewの使えないWeb版のアプリには出さない
/// （2026-11-29、Dart版の画面を削除。ブラウザからは横丁のサイトを直接開く）。
/// デスクトップも、ブラウザの横丁で足りるので出さない。
bool yokochoTabAvailable() =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// 横丁のトップの一覧か（2026-11-29）。道筋が横丁のトップと一致し、検索語などの絞り込みが
/// 無い時だけ真。アプリが付ける`embed`・`platform`・`theme`と、ぺったん・意匠の切り替え`kind`は、絞り込みに数えない。
/// 横丁のタブの横スワイプは、ここが真の時だけタブの移動になり、それ以外は戻る・進む。
/// 差し込みのJS（`yokocho_webview_tab.dart`）の判定と、同じ内容にする。
bool isYokochoTopUri(Uri uri) {
  final path = uri.path.replaceAll(RegExp(r'/+$'), '');
  if (path != Uri.parse(kYokochoUrl).path) return false;
  const appParams = {'embed', 'platform', 'theme', 'kind'};
  return uri.queryParameters.keys.every(appParams.contains);
}
