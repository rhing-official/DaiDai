import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/group_providers.dart';
import '../../providers/user_providers.dart';
import '../../utils/member_sort.dart';
import '../../widgets/app_dialog.dart';
import '../../models/app_ui_style.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../theme/block/block_theme.dart';
import '../../theme/gekiga/gekiga_colors.dart';
import '../../widgets/gekiga/gekiga_rect_box.dart';
import '../../widgets/gekiga/gekiga_icon_badge.dart';
import '../../widgets/glass/glass_surface.dart';
import '../../widgets/kinari_surface.dart';
import '../call/call_avatar.dart';
import 'chat_screen.dart' show MemberAvatar;

/// 縦画面のメッセージ画面の上に出す、名前の行の中身（2026-12-07）。
/// 名前（人数）と、メンバーのアイコン。メンバーは、呼び名の並び（[compareMemberName]）。
class ChatNameLineData {
  const ChatNameLineData({
    this.name,
    this.nameOfUserId,
    required this.memberIds,
    required this.conversationId,
    this.showCount = true,
    this.ownerFirst = true,
  });

  /// 広場の長（管理者）を、並びの先頭に置くか。一対の会話では偽にする。
  final bool ownerFirst;

  /// 出す名前。nullなら、[nameOfUserId]の呼び名（一対の相手）。
  final String? name;
  final String? nameOfUserId;

  /// 人数・アイコンの対象。
  final List<String> memberIds;

  /// 呼び名・アイコンの解決に使う、一対のdmId、又は広場のgroupId。
  final String conversationId;

  /// 名前の右隣に、括弧で人数を出すか。一対は出さない。
  final bool showCount;
}

class ChatNameLine extends ConsumerWidget {
  const ChatNameLine({
    required this.data,
    required this.color,
    this.showName = true,
    super.key,
  });

  /// 偽なら、名前を出さず、人数とアイコンだけ（広い画面、2026-12-07）。
  final bool showName;

  final ChatNameLineData data;
  final Color color;

  static const _radius = 12.0; // アイコンの半径。直径24。
  static const plateHeight = 28.0;
  static const _gap = 4.0;

  List<({String userId, String name, String seed})> _sorted(WidgetRef ref) {
    final entries = [
      for (final id in data.memberIds.toSet())
        (
          userId: id,
          seed: ref.watch(watchedUserProvider(id)).value?.rhingSeed ?? '',
        ),
    ];
    final named = [
      for (final e in entries)
        (
          userId: e.userId,
          seed: e.seed,
          name: callParticipantDisplayName(
            ref,
            userId: e.userId,
            rhingSeed: e.seed,
            conversationId: data.conversationId,
          ),
        ),
    ];
    final ownerId = data.ownerFirst
        ? ref.watch(watchedGroupProvider(data.conversationId)).value?.ownerId
        : null;
    named.sort((a, b) {
      if (ownerId != null) {
        if (a.userId == ownerId) return b.userId == ownerId ? 0 : -1;
        if (b.userId == ownerId) return 1;
      }
      return compareMemberName(a.name, b.name);
    });
    return named;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = _sorted(ref);
    final title =
        data.name ??
        (data.nameOfUserId == null
            ? ''
            : callParticipantDisplayName(
                ref,
                userId: data.nameOfUserId!,
                rhingSeed:
                    ref
                        .watch(watchedUserProvider(data.nameOfUserId!))
                        .value
                        ?.rhingSeed ??
                    '',
                conversationId: data.conversationId,
              ));
    final label = !showName
        ? (data.showCount ? '(${members.length})' : '')
        : (data.showCount ? '$title (${members.length})' : title);
    final style = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.bold,
      color: color,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // 名前は、幅の6割まで。残りにアイコンを並べる。
        // 名前の札の実際の幅（文字＋左右の余白）。長い名前は、幅の6割で止める。残りの全てに、
        // アイコンを並べる（2026-12-07）。
        final padX = _padX(ref.read(appUiStyleProvider));
        double nameMax = 0;
        if (label.isNotEmpty) {
          final painter = TextPainter(
            text: TextSpan(text: label, style: style),
            textDirection: TextDirection.ltr,
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout();
          nameMax = math.min(painter.width + padX * 2 + 4, width * 0.6);
        }
        final room = width - nameMax - (label.isEmpty ? 0 : 8);
        const cell = _radius * 2 + _gap;
        var fit = ((room + _gap) / cell).floor();
        var shown = members.length;
        var extra = 0;
        if (members.length > fit) {
          // 「+N」の分（約32px）を空けて、収まる数だけ出す。
          fit = ((room - 32 + _gap) / cell).floor();
          shown = fit < 0 ? 0 : fit;
          extra = members.length - shown;
        }
        return Row(
          children: [
            if (label.isNotEmpty) ...[
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: nameMax),
                child: _plate(
                  context,
                  ref.watch(appUiStyleProvider),
                  (textColor) => Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style.copyWith(color: textColor),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            for (var i = 0; i < shown; i++)
              Padding(
                padding: const EdgeInsets.only(right: _gap),
                child: MemberAvatar(
                  userId: members[i].userId,
                  rhingSeed: members[i].seed,
                  conversationId: data.conversationId,
                  size: _radius * 2,
                ),
              ),
            if (extra > 0)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _showAll(context, members),
                child: Text(
                  '+$extra',
                  style: TextStyle(color: color, fontSize: 12),
                ),
              ),
          ],
        );
      },
    );
  }

  /// 札の左右の余白。劇画は、枠が太いので、文字に重ならないよう広く取る。
  static double _padX(AppUiStyle style) => style == AppUiStyle.gekiga ? 22 : 12;

  /// 名前の札。上部の機能ボタン（丸い札）と同じく、デザインごとの作りにする。
  Widget _plate(
    BuildContext context,
    AppUiStyle uiStyle,
    Widget Function(Color textColor) text,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final pad = EdgeInsets.symmetric(horizontal: _padX(uiStyle));
    Widget sized(Widget child) => SizedBox(
      height: plateHeight,
      child: Center(
        widthFactor: 1,
        child: Padding(padding: pad, child: child),
      ),
    );
    switch (uiStyle) {
      case AppUiStyle.gekiga:
        // 文字の長さに合わせた、長方形の黒い箱。
        return GekigaRectBox(
          seed: gekigaToolbarIconSeed,
          child: SizedBox(
            height: plateHeight,
            child: Center(
              widthFactor: 1,
              child: Padding(padding: pad, child: text(GekigaColors.onPanel)),
            ),
          ),
        );
      case AppUiStyle.glass:
        return SizedBox(
          height: plateHeight,
          child: GlassSurface(
            variant: GlassVariant.card,
            borderRadius: BorderRadius.circular(plateHeight / 2),
            opaque: true,
            child: sized(text(scheme.onSurface)),
          ),
        );
      case AppUiStyle.block:
      case AppUiStyle.chalk:
        return blockMaterialBox(
          context,
          color: Theme.of(context).brightness == Brightness.light
              ? Colors.white
              : scheme.surface,
          shadowOffset: const Offset(2, 2),
          radius: plateHeight / 2,
          child: sized(text(scheme.onSurface)),
        );
      case AppUiStyle.kinari:
        return KinariInset(
          color: scheme.surface,
          radius: plateHeight / 2,
          child: sized(text(scheme.onSurface)),
        );
      case AppUiStyle.flat:
        return Container(
          height: plateHeight,
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(plateHeight / 2),
            border: Border.all(color: scheme.primary),
          ),
          child: sized(text(scheme.onSurface)),
        );
    }
  }

  void _showAll(
    BuildContext context,
    List<({String userId, String name, String seed})> members,
  ) {
    showAppDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360, maxHeight: 480),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: 12),
            children: [
              for (final m in members)
                ListTile(
                  dense: true,
                  leading: MemberAvatar(
                    userId: m.userId,
                    rhingSeed: m.seed,
                    conversationId: data.conversationId,
                    size: 28,
                  ),
                  title: Text(
                    m.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
