import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Size;

import 'kiwami.dart';

/// daidai横丁（ぺったんのWebストア、HomePage-Rhingリポジトリ）のトップ。
const kYokochoUrl = 'https://rhing.jp/daidai-yokocho';

/// 横丁の「購入済み」のページ。ぺったんと意匠の管理は、ここに任せる（2026-12-25）。
const kYokochoOwnedUrl = '$kYokochoUrl/owned';

/// 設定の「ぺったんと意匠を管理」を押した時の行き先。
enum OwnedManageAction {
  /// 横丁タブへ移って開く。
  tab,

  /// ブラウザで開く。
  browser,

  /// 横丁のメニューチップを表示するよう案内する。
  showChipNotice,
}

/// 横丁タブが使えればタブ、使えなければブラウザ。ストア版は外部へのリンクを
/// 出せないので、チップを消している時は案内だけする。
OwnedManageAction ownedManageAction({
  required bool tabAvailable,
  required bool chipEnabled,
  required bool linksAllowed,
}) {
  if (tabAvailable && chipEnabled) return OwnedManageAction.tab;
  return linksAllowed
      ? OwnedManageAction.browser
      : OwnedManageAction.showChipNotice;
}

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

/// Web版で横丁のタブを出す、画面の幅の上限（dp、2026-12-02）。ブラウザの端末表示や狭い窓で、
/// スマホ・タブレットの解像度にした時だけ出す（横向きのタブレットの1024まで。ノートPCの幅は含めない）。
const kYokochoWebMaxWidth = 1024.0;

/// Web版で横丁のタブを出す画面か。画面の幅（短辺）だけで決める。
@visibleForTesting
bool yokochoTabAvailableOnWeb(Size size) => size.width <= kYokochoWebMaxWidth;

/// アプリ内の横丁タブ（メニューチップ）を出すか（2026-11-28）。Android・iOSのアプリは常に出し、
/// 横丁のWebをWebViewで開く。Web版は、画面の幅が[kYokochoWebMaxWidth]以下の時だけ出し、
/// iframeで開く（2026-12-02、仮想環境での確認用）。デスクトップのアプリは、ブラウザの横丁で
/// 足りるので出さない。
bool yokochoTabAvailable(Size size) {
  if (kIsWeb) return yokochoTabAvailableOnWeb(size);
  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
}

/// アプリが横丁のURLへ付ける、絞り込みではないクエリのキー（2026-12-06）。`embed`・`platform`・
/// `theme`・`bg`・`accent`・`onaccent`はアプリが最初のURLへ付け、`kind`はぺったん・意匠の切り替え。
/// アプリが新しいキーをURLへ足す時は、ここにも足す（足し忘れると、トップと判定されず、横スワイプが
/// 働かなくなる。`bg`・`accent`を足した時に漏れて、実際に動かなくなった）。差し込みのJS
/// （`yokocho_webview_tab.dart`）も、この集合を使う。
const kYokochoAppQueryKeys = {
  'embed',
  'platform',
  'theme',
  'bg',
  'accent',
  'onaccent',
  'kind',
};

/// 横丁のトップの一覧か（2026-11-29）。道筋が横丁のトップと一致し、検索語などの絞り込みが
/// 無い時だけ真。[kYokochoAppQueryKeys]のキーは、絞り込みに数えない。
/// 横丁のタブの横スワイプは、ここが真の時だけタブの移動になり、それ以外は戻る・進む。
/// 差し込みのJS（`yokocho_webview_tab.dart`）の判定と、同じ内容にする。
bool isYokochoTopUri(Uri uri) {
  final path = uri.path.replaceAll(RegExp(r'/+$'), '');
  if (path != Uri.parse(kYokochoUrl).path) return false;
  return uri.queryParameters.keys.every(kYokochoAppQueryKeys.contains);
}
