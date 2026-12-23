import '../utils/media_cache.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../theme/block/block_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/link_preview.dart';
import '../providers/link_preview_provider.dart';
import '../utils/web_link.dart';
import '../theme/gekiga/gekiga_colors.dart';
import 'group_profile_card_view.dart';
import 'invite_link_dialog.dart';
import 'profile_card_view.dart'
    show kProfileCardDesignHeight, kProfileCardDesignWidth;
import 'media_preview_frame.dart';
import 'user_profile_card_view.dart';
import '../theme/slant/slant_theme.dart';
import '../theme/gekiga/gekiga_theme.dart';

/// 動画リンクと判定するホスト名（サムネイルに再生アイコンを重ねる対象）。
/// OGPからは`og:type`等を取得していない為、簡易的にホスト名で判定する。
const _videoHosts = ['youtube.com', 'youtu.be', 'vimeo.com'];

/// DaiDai自身のホスト名（本番・Pagesの既定ドメイン・Webの現在のオリジン）。
/// 汎用プレビューのドメイン表記を省くために使う。
Set<String> _ownHosts() => {
  Uri.parse(kProductionWebOrigin).host,
  'daidai-7sp.pages.dev',
  if (kIsWeb) Uri.base.host,
};

/// メッセージ本文に含まれるURLの下に表示する、タイトル・説明文・
/// サムネイル画像のプレビューカード。取得中は何も表示しないが、取得に失敗
/// した場合やタイトル等が何も取れなかった場合もURLだけのカードを出す
/// （2026-10-13、全てのURLにプレビューを付ける）。
///
/// Discordの埋め込みカード（サイト名→タイトル→説明文→画像、動画には
/// 再生アイコン）を参考にした構成に統一しつつ、外枠・配色はUIスタイル毎に
/// 分けている（2026-08-10追加）。フラットUIはアクセントカラーの縦バー・
/// 色付きタイトルでDiscordに近い配色、劇画UIはアクセントカラーを使わず
/// （劇画UI選択中はアクセントカラー自体変更不可という既存方針との整合）、
/// 他の劇画UI要素と同じ「モノクロボックス」意匠にする。
class LinkPreviewCard extends ConsumerWidget {
  const LinkPreviewCard({
    required this.url,
    required this.isGekiga,
    required this.isMe,
    super.key,
  });

  final String url;
  final bool isGekiga;
  final bool isMe;

  Future<void> _open(BuildContext context) async {
    // DaiDai自身の招待リンクは、画面を切り替えずにポップアップで開く（2026-11-09）。
    if (await openInviteLinkDialog(context, url)) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// サイト名の代わりに表示するホスト名（`www.`は除去）。OGPの
  /// `og:site_name`はサーバー側で取得していない為、クライアント側で
  /// URLから算出する。
  String? _hostLabel() {
    final host = Uri.tryParse(url)?.host;
    if (host == null || host.isEmpty) return null;
    // DaiDai自身のドメインは表記しない（2026-10-17、招待リンクの汎用プレビュー等）。
    if (_ownHosts().contains(host)) return null;
    return host.startsWith('www.') ? host.substring(4) : host;
  }

  /// タイトルが取れなかった時に代わりに見せるURL（スキームと末尾の`/`を除く）。
  String _plainUrl() {
    final stripped = url.replaceFirst(RegExp(r'^https?://'), '');
    return stripped.endsWith('/')
        ? stripped.substring(0, stripped.length - 1)
        : stripped;
  }

  bool _looksLikeVideo() {
    final host = Uri.tryParse(url)?.host.toLowerCase() ?? '';
    return _videoHosts.any(host.contains);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preview = ref.watch(linkPreviewProvider(url));

    return preview.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (data) {
        // 何も取れなかったURLもカードは出す（タイトルはURLで代用）。
        final shown = data == null || data.title != null
            ? (data ?? LinkPreview(url: url))
            : LinkPreview(
                url: data.url,
                // 招待リンクのカードは、プロフィールカードそのものを出すので、URLの題名は付けない。
                title: data.inviteUser != null || data.inviteGroup != null
                    ? null
                    : _plainUrl(),
                description: data.description,
                image: data.image,
                inviteUser: data.inviteUser,
                inviteGroup: data.inviteGroup,
              );
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: isGekiga
              ? _buildGekigaCard(context, shown)
              : _buildFlatCard(context, shown),
        );
      },
    );
  }

  /// DaiDai自身の招待リンクのカード（2026-11-09）。サーバーが作るOGP画像は静止画の為、
  /// GIFのアイコン・背景が止まっていた。ここでは、プロフィールカードそのもの
  /// （[UserProfileCardView]／[GroupProfileCardView]、4:5）をアプリ内で描き、
  /// 背景・アイコンのGIFも再生する。大きさは従来のOGP画像と同じ（最大高さ460）。
  Widget _inviteCard(BuildContext context, LinkPreview data) {
    // `LayoutBuilder`は、カードを`IntrinsicHeight`で包むフラットUIで使えない為、
    // 4:5の枠（幅は最大368）の中に、プロフィールカードを基準の大きさで描いて縮小する。
    final user = data.inviteUser;
    final group = data.inviteGroup;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 368),
      child: AspectRatio(
        aspectRatio: 4 / 5,
        child: appClipRRect(
          context,
          borderRadius: BorderRadius.circular(8),
          child: FittedBox(
            fit: BoxFit.contain,
            child: user != null
                ? UserProfileCardView(
                    user: user,
                    width: kProfileCardDesignWidth,
                    height: kProfileCardDesignHeight,
                  )
                : SizedBox(
                    width: GroupProfileCardView.size.width,
                    height: GroupProfileCardView.size.height,
                    child: GroupProfileCardView(card: group!),
                  ),
          ),
        ),
      ),
    );
  }

  /// リンクプレビューのサムネイル画像。フラット/劇画共通で
  /// `mediaPreviewFrame`（吹き出し内の添付画像/動画と共通、2026-08-12
  /// 切り出し）を使い外枠を揃える。以前はフラット/劇画それぞれが独自に
  /// 角丸のロジックを持っており値がずれていた（フラット6px・劇画は
  /// `_GekigaPhotoMat`を使わない別実装）。再生アイコンの配色・枠線は
  /// 各UIスタイルの既存デザインのまま維持する。[showFrame]が`false`の場合
  /// （劇画UIのカード内に置く場合）は`mediaPreviewFrame`自体の枠線を出さず
  /// 角丸のクリップのみにする。カード自体が既に`GekigaStraightMonochromeBox`
  /// の枠を持っており、二重表示になるため（2026-09-04追加）。
  Widget _thumbnail(
    BuildContext context,
    String imageUrl, {
    required bool isVideo,
    required bool isGekiga,
    bool showFrame = true,
  }) {
    final content = Stack(
      alignment: Alignment.center,
      children: [
        ConstrainedBox(
          // 縦長のOGP画像（DaiDaiの招待リンクは4:5）も、カード幅いっぱいまで
          // 大きく出して文字（SNSのURL等）を読めるようにする（2026-10-13、
          // 以前は高さ200で頭打ちになり、縦長は幅160ほどに縮んで文字が潰れていた）。
          constraints: const BoxConstraints(maxHeight: 460),
          child: Image(
            image: cachedNetworkImage(imageUrl),
            // クロップせず元画像のアスペクト比のまま表示する（2026-09-24
            // 変更、以前はcoverで縦長/横長どちらの画像も切られていた）。
            // widthは指定しない（2026-09-24修正）。widthを与えると
            // Flutterがそれをtight制約として扱い、画像を描画する箱自体が
            // 常にカード全幅×maxHeight(200)の横長になってしまい、縦長画像は
            // その中でcontainにより左右へレターボックス（無駄な余白）が
            // 入った状態で描画されていた。widthを省略すればmaxHeightと
            // 親から伝わるmaxWidthの範囲内でアスペクト比を保った最小限の
            // 箱サイズになり、縦長画像は自然に横幅の狭い箱に収まる。
            fit: BoxFit.contain,
            // デコード時のメモリ使用量を抑える（表示上の最大高さは200なので
            // Retina等を考慮してもこの幅で十分。アスペクト比はFlutterが
            // 自動で保持する）。
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
        if (isVideo)
          Container(
            width: 44,
            height: 44,
            decoration: appBoxDecoration(
              context,
              color: isGekiga
                  ? GekigaColors.panel.withValues(alpha: 0.6)
                  : Colors.black.withValues(alpha: 0.6),
              shape: BoxShape.circle,
              border: isGekiga
                  ? Border.all(color: GekigaColors.onPanel, width: 2)
                  : null,
            ),
            child: Icon(
              Icons.play_arrow,
              color: isGekiga ? gekigaTextColor(context) : Colors.white,
              size: isGekiga ? 26 : 28,
            ),
          ),
      ],
    );

    if (!showFrame) {
      return appClipRRect(
        context,
        borderRadius: BorderRadius.circular(mediaPreviewContentRadius),
        child: content,
      );
    }
    return mediaPreviewFrame(
      context: context,
      isGekiga: isGekiga,
      isMe: isMe,
      child: content,
    );
  }

  Widget _buildFlatCard(BuildContext context, LinkPreview data) {
    final colorScheme = Theme.of(context).colorScheme;
    final host = _hostLabel();
    final isVideo = _looksLikeVideo();

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: blockCardWrap(
        context,
        borderRadius: BorderRadius.circular(8),
        child: Material(
          color: colorScheme.surfaceContainerHighest,
          shape: appRoundShape(context, BorderRadius.circular(8)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _open(context),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 4, color: colorScheme.primary),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (host != null)
                            Text(
                              host,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          if (data.title != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              data.title!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                          if (data.description != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              data.description!,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          if (data.inviteUser != null ||
                              data.inviteGroup != null) ...[
                            const SizedBox(height: 8),
                            _inviteCard(context, data),
                          ] else if (data.image != null) ...[
                            const SizedBox(height: 8),
                            _thumbnail(
                              context,
                              data.image!,
                              isVideo: isVideo,
                              isGekiga: false,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGekigaCard(BuildContext context, LinkPreview data) {
    final host = _hostLabel();
    final isVideo = _looksLikeVideo();
    final fg = isMe ? GekigaColors.panel : gekigaTextColor(context);
    final subFg = fg.withValues(alpha: 0.75);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: GekigaStraightMonochromeBox(
        isMe: isMe,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _open(context),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (host != null)
                    Text(
                      host,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: subFg),
                    ),
                  if (data.title != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      data.title!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.bold, color: fg),
                    ),
                  ],
                  if (data.description != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      data.description!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: subFg),
                    ),
                  ],
                  if (data.inviteUser != null || data.inviteGroup != null) ...[
                    const SizedBox(height: 8),
                    _inviteCard(context, data),
                  ] else if (data.image != null) ...[
                    const SizedBox(height: 8),
                    _thumbnail(
                      context,
                      data.image!,
                      isVideo: isVideo,
                      isGekiga: true,
                      showFrame: false,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
