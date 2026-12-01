import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/group_emoji.dart';
import '../models/standard_emoji.dart';
import 'repository_providers.dart';

/// 広場のカスタム絵文字の一覧（2026-12-01、作成順）。
final groupEmojisProvider = StreamProvider.family<List<GroupEmoji>, String>((
  ref,
  groupId,
) {
  return ref.watch(groupEmojiRepositoryProvider).watchEmojis(groupId);
});

/// 広場の絵文字だけを、名前→Storageのパスにしたもの（ピッカーの「この広場」の一覧）。
final groupOwnEmojiPathsProvider = Provider.family<Map<String, String>, String>(
  (ref, groupId) {
    final emojis = ref.watch(groupEmojisProvider(groupId)).value ?? const [];
    return {for (final e in emojis) e.name: e.storagePath};
  },
);

/// 本文の`:名前:`を引く、名前→パス。標準の絵文字に、広場の絵文字を重ねる（同じ名前は
/// 広場が優先。2026-12-01）。
final groupEmojiPathsProvider = Provider.family<Map<String, String>, String>((
  ref,
  groupId,
) {
  return {
    ...kStandardEmojiPaths,
    ...ref.watch(groupOwnEmojiPathsProvider(groupId)),
  };
});

/// 絵文字の画像のURL（パスから引く。結果はリポジトリが覚える）。
final emojiUrlProvider = FutureProvider.family<String, String>((ref, path) {
  return ref.watch(groupEmojiRepositoryProvider).resolveUrl(path);
});
