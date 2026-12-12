import 'package:flutter/material.dart';
import '../../widgets/slide_drilldown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../l10n/tutorial_content.dart';
import '../guide/tutorial/tutorial_target.dart';
import '../../l10n/strings.dart';
import '../../models/app_user.dart';
import '../../models/user_invite_preview.dart';
import '../../models/app_ui_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/repository_providers.dart';
import '../../theme/gekiga/gekiga_colors.dart';
import '../../theme/kinari/kinari_theme.dart';
import '../../utils/web_link.dart';
import '../../widgets/kinari_surface.dart';
import '../../widgets/copy_link_row.dart';
import '../../widgets/gekiga/gekiga_panel_box.dart';
import '../../widgets/gekiga/gekiga_section_header.dart';
import '../../widgets/interactive_swipe_back.dart';
import '../../widgets/qr_scan_screen.dart';
import '../../theme/slant/slant_theme.dart';

/// 招待リンク。末尾の版識別子（[UserInvitePreview.version]）はカードを変えると
/// 変わり、DiscordやLINEの古いプレビューのキャッシュを避ける（2026-10-13）。
String _inviteLinkFor(AppUser user) => buildWebLink(
  '/invite/${user.rhingSeed}/${UserInvitePreview.fromUser(user).version}',
);

/// QRコードや招待リンクとして共有された文字列から、招待元のRhing Seedを
/// 取り出す。`https://.../invite/<rhingSeed>`の形式であれば platform/host を
/// 問わず解決出来る。
String? parseInviteRhingSeed(String data) {
  final uri = Uri.tryParse(data.trim());
  if (uri == null) return null;
  final segments = uri.pathSegments;
  final index = segments.indexOf('invite');
  if (index == -1 || index + 1 >= segments.length) return null;
  final rhingSeed = segments[index + 1];
  return rhingSeed.isEmpty ? null : rhingSeed;
}

/// 縁結びページ: 自分の招待リンク・QRコードの表示と、相手のQRコードを
/// 読み取って友達申請を送る導線。
class EnmusubiPage extends ConsumerStatefulWidget {
  const EnmusubiPage({required this.currentUser, super.key});

  final AppUser currentUser;

  @override
  ConsumerState<EnmusubiPage> createState() => _EnmusubiPageState();
}

class _EnmusubiPageState extends ConsumerState<EnmusubiPage> {
  AppUser get currentUser => widget.currentUser;

  @override
  void initState() {
    super.initState();
    // この画面を開くたびに公開プレビュー（userInvites）を最新化する。
    // 蔵の更新時にも自動同期されるが、この機能追加より前から使っている
    // ユーザーはまだ一度も同期が走っていない為、ここでバックフィルする。
    ref.read(userRepositoryProvider).syncInvitePreview(currentUser.userId);
  }

  Future<void> _openScanner(BuildContext context) async {
    final title = ref.read(appStringsProvider).enmusubiScanScreenTitle;
    final scanned = await Navigator.of(context).push<String>(
      slideBackRoute(builder: (context) => QrScanScreen(title: title)),
    );
    if (scanned == null || !context.mounted) return;
    final rhingSeed = parseInviteRhingSeed(scanned);
    if (rhingSeed == null) return;
    context.push('/invite/$rhingSeed');
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final link = _inviteLinkFor(currentUser);
    final colorScheme = Theme.of(context).colorScheme;
    final isGekiga = ref.watch(appUiStyleProvider) == AppUiStyle.gekiga;
    final kinari = isKinariTheme(context);

    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: ListView(
          padding: withTopInset(context, const EdgeInsets.all(16)),
          children: [
            GekigaSectionHeader(strings.enmusubiInviteLinkTitle),
            const SizedBox(height: 4),
            Text(strings.enmusubiInviteLinkDescription),
            const SizedBox(height: 12),
            isGekiga
                ? GekigaJointedTileList(
                    seeds: [link.hashCode],
                    selectedFlags: const [true],
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: CopyLinkRow(
                          link: link,
                          gekiga: true,
                          textStyle: const TextStyle(color: GekigaColors.panel),
                          wrapButton: (button) => TutorialTarget(
                            id: TutorialTargetIds.enmusubiCopy,
                            child: button,
                          ),
                        ),
                      ),
                    ],
                  )
                : _boxed(
                    context: context,
                    kinari: kinari,
                    accent:
                        ref.watch(appUiStyleProvider) == AppUiStyle.flat ||
                        ref.watch(appUiStyleProvider) == AppUiStyle.glass,
                    colorScheme: colorScheme,
                    child: CopyLinkRow(
                      link: link,
                      wrapButton: (button) => TutorialTarget(
                        id: TutorialTargetIds.enmusubiCopy,
                        child: button,
                      ),
                    ),
                  ),
            const SizedBox(height: 32),
            GekigaSectionHeader(strings.enmusubiQrTitle),
            const SizedBox(height: 4),
            Text(strings.enmusubiQrDescription),
            const SizedBox(height: 16),
            // 招待リンクボックスと左端を揃える為、中央寄せの`Center`ではなく
            // `Align(centerLeft)`で左揃えにする（2026-09-14変更。招待リンク
            // ボックスは横幅いっぱいに広がるため左端が`ListView`のpadding分に
            // 揃うが、`Center`だと中身のサイズだけで中央寄せされ左端がずれて
            // 見えていた）。
            Align(
              alignment: Alignment.centerLeft,
              child: TutorialTarget(
                id: TutorialTargetIds.enmusubiQr,
                child: isGekiga
                    ? GekigaJointedTileList(
                        seeds: [link.hashCode + 1],
                        selectedFlags: const [true],
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: QrImageView(data: link, size: 200),
                          ),
                        ],
                      )
                    : kinari
                    // 紙肌: QRは紙色の、へこんだ面に置く（読み取りの為、QR自体は白地のまま）。
                    ? KinariInset(
                        color: colorScheme.surface,
                        radius: 16,
                        padding: const EdgeInsets.all(14),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: appBoxDecoration(
                            context,
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: QrImageView(data: link, size: 200),
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.all(16),
                        decoration: appBoxDecoration(
                          context,
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colorScheme.outlineVariant),
                        ),
                        child: QrImageView(data: link, size: 200),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: TutorialTarget(
                id: TutorialTargetIds.enmusubiScan,
                child: isGekiga
                    ? GekigaJointedTileList(
                        seeds: [strings.enmusubiScanButton.hashCode],
                        selectedFlags: const [true],
                        children: [
                          GekigaButton(
                            label: strings.enmusubiScanButton,
                            icon: Icons.qr_code_scanner,
                            onPressed: () => _openScanner(context),
                          ),
                        ],
                      )
                    : kinari
                    ? KinariInset(
                        color: colorScheme.surface,
                        radius: 20,
                        child: TextButton.icon(
                          icon: const Icon(Icons.qr_code_scanner),
                          label: Text(strings.enmusubiScanButton),
                          onPressed: () => _openScanner(context),
                        ),
                      )
                    : OutlinedButton.icon(
                        icon: const Icon(Icons.qr_code_scanner),
                        label: Text(strings.enmusubiScanButton),
                        onPressed: () => _openScanner(context),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 招待リンクの箱。紙肌はへこんだ面、他は細い枠。
  Widget _boxed({
    required BuildContext context,
    required bool kinari,
    required bool accent,
    required ColorScheme colorScheme,
    required Widget child,
  }) {
    const padding = EdgeInsets.symmetric(horizontal: 12, vertical: 8);
    if (kinari) {
      return KinariInset(
        color: colorScheme.surface,
        radius: 14,
        padding: padding,
        child: child,
      );
    }
    return Container(
      padding: padding,
      decoration: appBoxDecoration(
        context,
        border: Border.all(
          color: accent ? colorScheme.primary : colorScheme.outlineVariant,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: child,
    );
  }
}
