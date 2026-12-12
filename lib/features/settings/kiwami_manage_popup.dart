import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/strings.dart';
import '../../models/kiwami_subscription_status.dart';
import '../../providers/repository_providers.dart';
import '../../services/app_functions.dart';
import '../../utils/auto_dismiss_banner.dart';
import '../../widgets/app_dialog.dart';

/// 契約の管理の、確認のポップアップ（2026-12-11、ユーザー指示）。以前は、「契約の管理」を
/// 押すと、すぐ決済サービス（Stripe）の管理画面へ移っていた。移る前に、何が起きるかを
/// 伝える。形は、所持ぺったんの管理（`owned_sticker_packs_popup.dart`）と同じ
/// 「見出し＋閉じる＋区切り線＋中身」のダイアログ。
class KiwamiManagePopup extends ConsumerStatefulWidget {
  const KiwamiManagePopup({super.key});

  @override
  ConsumerState<KiwamiManagePopup> createState() => _KiwamiManagePopupState();
}

class _KiwamiManagePopupState extends ConsumerState<KiwamiManagePopup> {
  bool _opening = false;
  KiwamiSubscriptionStatus? _status;
  bool _statusFailed = false;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    try {
      final status = await ref
          .read(userRepositoryProvider)
          .getMyKiwamiSubscriptionStatus();
      if (mounted) setState(() => _status = status);
    } catch (_) {
      if (mounted) setState(() => _statusFailed = true);
    }
  }

  String _statusLabel(Strings strings) {
    if (_statusFailed) return strings.kiwamiStatusUnavailable;
    final status = _status;
    if (status == null) return strings.kiwamiStatusChecking;
    final end = status.periodEnd;
    final date = end == null ? '' : '${end.year}/${end.month}/${end.day}';
    return switch (status.state) {
      KiwamiSubscriptionState.granted => strings.kiwamiStatusGranted,
      KiwamiSubscriptionState.none => strings.kiwamiStatusNone,
      KiwamiSubscriptionState.active => strings.kiwamiStatusActive(date),
      KiwamiSubscriptionState.cancelScheduled =>
        strings.kiwamiStatusCancelScheduled(date),
      KiwamiSubscriptionState.pastDue => strings.kiwamiStatusPastDue,
      KiwamiSubscriptionState.ended => strings.kiwamiStatusEnded,
    };
  }

  Future<void> _cancel(Strings strings) async {
    if (_opening) return;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.kiwamiCancelConfirmTitle),
        content: Text(strings.kiwamiCancelConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          // 後戻りしにくい選択の確定ボタンは、鮮やかな赤に統一する。
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.kiwamiCancelConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _opening = true);
    try {
      final status = await ref
          .read(userRepositoryProvider)
          .cancelMyKiwamiSubscription();
      if (!mounted) return;
      setState(() => _status = status);
      showAutoDismissBanner(context, message: strings.kiwamiCancelDone);
    } catch (_) {
      if (!mounted) return;
      showAutoDismissBanner(context, message: strings.kiwamiCancelFailed);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _open(Strings strings) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final uri = await ref
          .read(userRepositoryProvider)
          .createKiwamiPortalUrl();
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (error) {
      if (!mounted) return;
      // 契約が無い（手動付与など）時だけ「見つからない」と案内し、それ以外（Stripe側の
      // 設定・鍵の不備等）は別の文言にする。
      final notFound =
          error is AppFunctionsException && error.code == 'not-found';
      showAutoDismissBanner(
        context,
        message: notFound
            ? strings.kiwamiManageFailed
            : strings.kiwamiManageUnavailable,
      );
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  strings.kiwamiManageTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 自分の契約状態。決済サービスの管理画面を開く前に、契約中か、解約済みか、
                // いつまで使えるかが分かる。
                Text(
                  _statusLabel(strings),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                // 運営が付与した契約と、Stripeの契約が無い場合は、決済サービスの管理画面が無いので、
                // 説明とボタンを出さない。
                if (_status != null &&
                    _status!.state != KiwamiSubscriptionState.none &&
                    _status!.state != KiwamiSubscriptionState.granted) ...[
                  const SizedBox(height: 12),
                  Text(strings.kiwamiManageExplain),
                  const SizedBox(height: 16),
                  // 解約は、継続中と支払い遅延の時だけ。解約済み・終了済みでは出さない。
                  if (_status?.state == KiwamiSubscriptionState.active ||
                      _status?.state == KiwamiSubscriptionState.pastDue) ...[
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _opening ? null : () => _cancel(strings),
                        child: Text(strings.kiwamiCancelButton),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: Text(strings.kiwamiManageOpenButton),
                      onPressed: _opening ? null : () => _open(strings),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
