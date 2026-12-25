import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_ui_style.dart';
import '../../models/direct_message.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../theme/gekiga/gekiga_theme.dart';
import '../../widgets/skeletonized.dart';

const _placeholderDmIdPrefix = 'talks-skeleton-';
const _placeholderFriendId = 'talks-skeleton-friend';

/// 呼び名の幅を決める、全角1文字。画面には出ず、棒になる。
const _placeholderGlyph = '\u3042';

/// 語らい一覧のデータを待つ間の、代わりの一対かどうか。行の部品は、これが真の時、
/// 住人を読みに行かず、覚え書きも書き換えない。
bool isTalksPlaceholder(DirectMessage dm) =>
    dm.dmId.startsWith(_placeholderDmIdPrefix);

/// 代わりの一対。呼び名は、相手のRhing Seedの欄に、覚えた文字数の仮の字を入れる。
List<DirectMessage> talksPlaceholderDms(
  String currentUserId,
  List<int> nameLengths,
) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return [
    for (final (i, length) in nameLengths.indexed)
      DirectMessage(
        dmId: '$_placeholderDmIdPrefix$i',
        participants: [currentUserId, '$_placeholderFriendId$i'],
        participantRhingSeeds: {
          '$_placeholderFriendId$i': _placeholderGlyph * length,
        },
        lastMessageAt: Timestamp.fromMillisecondsSinceEpoch(now - i),
        lastMessageSenderId: '$_placeholderFriendId$i',
        lastMessageContentType: 'text',
        lastMessagePreview: _placeholderGlyph * 8,
      ),
  ];
}

/// 語らい一覧のデータを待つ間の骨組み（2026-12-25）。[child]には、代わりの一対を
/// 本物の一覧と同じ組み立てで描いた物を渡し、[Skeletonized]で写す。
class TalksListSkeleton extends ConsumerWidget {
  const TalksListSkeleton({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Skeletonized(
      color:
          gekigaBackgroundInk(context) ??
          Theme.of(context).colorScheme.onSurface,
      squareShapes: ref.watch(appUiStyleProvider) == AppUiStyle.gekiga,
      child: child,
    );
  }
}
