import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../../providers/repository_providers.dart';
import '../../utils/kiwami.dart';

/// Play Consoleの定期購入の商品ID。サーバーの`PLAY_KIWAMI_PRODUCT_ID`と同じ値にする。
const kPlayKiwamiProductId = 'kiwami_monthly';

/// Google Playの課金を使う購入経路か（2026-12-05）。`--dart-define=DAIDAI_DISTRIBUTION=google_play`の
/// Androidだけ。Web・デスクトップ・APKの直接配布・iOSは、従来どおり（Stripeなど）で、ここは動かない。
bool playBillingActive() =>
    currentPurchaseChannel() == PurchaseChannel.googlePlay;

/// 購入の開始結果。
enum PlayPurchaseStart {
  /// Playの購入画面を出した。結果は[PlayBillingService]の購入の監視が受け取る。
  started,

  /// 商品が見つからない、またはPlayの課金が使えない。
  unavailable,
}

/// Google Playの課金。購入の結果を監視し、購入トークンをサーバーで検証して極みを付与する。
/// 購入の承認（`completePurchase`）は、サーバーの検証が成功した後に行う。
class PlayBillingService {
  PlayBillingService({
    required this.userId,
    required this.verify,
    InAppPurchase? iap,
  }) : _iap = iap ?? InAppPurchase.instance;

  final String userId;

  /// 購入トークンをサーバーで検証し、極みを付与する。失敗したら例外を投げる。
  final Future<void> Function(String productId, String purchaseToken) verify;
  final InAppPurchase _iap;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  /// 購入の監視を始める。アプリが購入の途中で終了した場合の、未処理の購入も、ここで届く。
  void start() {
    _subscription ??= _iap.purchaseStream.listen(
      (purchases) => unawaited(_handle(purchases)),
      onError: (Object error) => debugPrint('Play課金の購入の監視でエラー: $error'),
    );
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }

  /// 極みの購入画面を開く。購入者のuidを、Playの注文へ付ける（サーバーが、別の住人への
  /// 付け替えを防ぐ為に照合する）。
  Future<PlayPurchaseStart> buyKiwami() async {
    if (!await _iap.isAvailable()) return PlayPurchaseStart.unavailable;
    final response = await _iap.queryProductDetails({kPlayKiwamiProductId});
    if (response.productDetails.isEmpty) return PlayPurchaseStart.unavailable;
    final started = await _iap.buyNonConsumable(
      purchaseParam: GooglePlayPurchaseParam(
        productDetails: response.productDetails.first,
        applicationUserName: userId,
      ),
    );
    return started ? PlayPurchaseStart.started : PlayPurchaseStart.unavailable;
  }

  Future<void> _handle(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.productID != kPlayKiwamiProductId) continue;
      switch (purchase.status) {
        case PurchaseStatus.pending:
        case PurchaseStatus.canceled:
          break;
        case PurchaseStatus.error:
          debugPrint('Play課金の購入に失敗: ${purchase.error}');
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          try {
            await verify(
              purchase.productID,
              purchase.verificationData.serverVerificationData,
            );
            if (purchase.pendingCompletePurchase) {
              await _iap.completePurchase(purchase);
            }
          } catch (error) {
            // 検証に失敗した購入は、承認しない。次の起動で、もう一度届く。
            debugPrint('Play課金の購入の検証に失敗: $error');
          }
      }
    }
  }
}

/// ログイン中の住人の[PlayBillingService]。Google Play経路でなければ、nullを返す。
final playBillingServiceProvider = Provider.family<PlayBillingService?, String>(
  (ref, userId) {
    if (!playBillingActive()) return null;
    final service = PlayBillingService(
      userId: userId,
      verify: (productId, purchaseToken) => ref
          .read(userRepositoryProvider)
          .verifyPlayPurchase(
            productId: productId,
            purchaseToken: purchaseToken,
          ),
    );
    ref.onDispose(service.dispose);
    service.start();
    return service;
  },
);

/// ログイン後に、Google Playの購入の監視を始める。`AppGate`でホームの上位をラップして使う。
/// Google Play経路でなければ、何もしない。
class PlayBillingBootstrap extends ConsumerWidget {
  const PlayBillingBootstrap({
    required this.currentUserId,
    required this.child,
    super.key,
  });

  final String currentUserId;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(playBillingServiceProvider(currentUserId));
    return child;
  }
}

/// Playの定期購入の管理ページ（解約・支払い方法の変更）。Google Play経路の購入者は、
/// Stripeのポータルではなく、ここで管理する。
final kPlaySubscriptionManageUri = Uri.parse(
  'https://play.google.com/store/account/subscriptions'
  '?sku=$kPlayKiwamiProductId&package=jp.rhing.daidai',
);

/// Playの購入画面を開く。開けなければfalse。
Future<bool> startPlayKiwamiPurchase(
  ProviderContainer container,
  String userId,
) async {
  final service = container.read(playBillingServiceProvider(userId));
  if (service == null) return false;
  try {
    return await service.buyKiwami() == PlayPurchaseStart.started;
  } catch (error) {
    debugPrint('Play課金の購入を始められません: $error');
    return false;
  }
}
