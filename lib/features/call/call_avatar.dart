import '../../utils/media_cache.dart';
import '../../utils/avatar_backdrop.dart';
import '../../utils/contact_alias.dart';
import '../../providers/contact_alias_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_ui_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/user_providers.dart';
import '../../widgets/glass/glass_avatar.dart';

/// 通話UI（全画面・PC埋め込み・ピン留めミニ表示）で使う、参加者の中央
/// アバター。[chat_screen.dart]の`_SenderAvatar`と同じく、[userId]の
/// `AppUser.effectiveIconFor(conversationId)`（蔵/工房で設定した会話毎の
/// アイコン）があればそれを表示し、無ければRhing Seedの頭文字イニシャルに
/// フォールバックする。通話UIは従来`rhingSeed`文字列のみを持ち回っており
/// アイコン解決を一切行っていなかった（2026-08-18修正）。
class CallParticipantAvatar extends ConsumerWidget {
  const CallParticipantAvatar({
    required this.userId,
    required this.rhingSeed,
    required this.conversationId,
    required this.radius,
    this.fontSize,
    super.key,
  });

  final String userId;
  final String rhingSeed;

  /// 一対のdmId、又は広場のgroupId。
  final String? conversationId;

  final double radius;
  final double? fontSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(watchedUserProvider(userId)).value;
    final iconUrl = user?.effectiveIconFor(conversationId)?.url;
    final iconFocal = user?.effectiveIconFocalFor(conversationId);
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final initial = rhingSeed.isNotEmpty ? rhingSeed[0].toUpperCase() : '?';
    final resolvedFontSize = fontSize ?? radius * 0.7;
    if (isGlass) {
      return GlassAvatar(
        size: radius * 2,
        focal: iconFocal,
        image: iconUrl != null ? cachedNetworkImage(iconUrl) : null,
        fallback: iconUrl != null
            ? null
            : Text(
                initial,
                style: TextStyle(
                  fontSize: resolvedFontSize,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
      );
    }
    if (iconUrl != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: avatarBackdropColor(context, iconFocal),
        backgroundImage: cachedNetworkImage(iconUrl),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: Theme.of(context).colorScheme.primary,
      child: Text(
        initial,
        style: TextStyle(fontSize: resolvedFontSize, color: Colors.white),
      ),
    );
  }
}

/// 通話UIのタイル等に表示する参加者の呼び名。[chat_screen.dart]の
/// `_SenderName`と同じく、[userId]の`AppUser.effectiveNicknameFor`
/// （会話毎のプロフィールカードで設定した呼び名）があればそれを、無ければ
/// `@rhingSeed`にフォールバックする。通話UIは従来`rhingSeed`をそのまま
/// 「@rhingSeed」の形で表示しており呼び名を反映していなかった
/// （2026-08-31修正）。
/// [CallParticipantNameLabel]と同じ規則で解決した呼び名の文字列（2026-11-17、通話中の標・
/// バナーで複数人の呼び名を1つの文にまとめるため）。
String callParticipantDisplayName(
  WidgetRef ref, {
  required String userId,
  required String rhingSeed,
  required String? conversationId,
}) {
  final user = ref.watch(watchedUserProvider(userId)).value;
  return resolveDisplayName(
    alias: aliasOf(ref.watch(myContactAliasesProvider).value, userId),
    nickname: user?.effectiveNicknameFor(conversationId)?.text,
    rhingSeed: rhingSeed,
  );
}

class CallParticipantNameLabel extends ConsumerWidget {
  const CallParticipantNameLabel({
    required this.userId,
    required this.rhingSeed,
    required this.conversationId,
    this.style,
    super.key,
  });

  final String userId;
  final String rhingSeed;

  /// 一対のdmId、又は広場のgroupId。
  final String? conversationId;

  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(watchedUserProvider(userId)).value;
    final nickname = user?.effectiveNicknameFor(conversationId)?.text;
    // 自分が指定した呼び名があれば優先する（2026-11-06）。
    final label = resolveDisplayName(
      alias: aliasOf(ref.watch(myContactAliasesProvider).value, userId),
      nickname: nickname,
      rhingSeed: rhingSeed,
    );
    return Text(label, style: style);
  }
}
