import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/group_emoji.dart';
import 'repository_providers.dart';

/// 広場のカスタム絵文字の一覧（2026-12-01、作成順）。
final groupEmojisProvider = StreamProvider.family<List<GroupEmoji>, String>((
  ref,
  groupId,
) {
  return ref.watch(groupEmojiRepositoryProvider).watchEmojis(groupId);
});

/// 広場の絵文字を、名前→Storageのパスにしたもの（本文の`:名前:`を引く・送信時に写しを作る）。
final groupEmojiPathsProvider = Provider.family<Map<String, String>, String>((
  ref,
  groupId,
) {
  final emojis = ref.watch(groupEmojisProvider(groupId)).value ?? const [];
  return {for (final e in emojis) e.name: e.storagePath};
});

/// 絵文字の画像のURL（パスから引く。結果はリポジトリが覚える）。
final emojiUrlProvider = FutureProvider.family<String, String>((ref, path) {
  return ref.watch(groupEmojiRepositoryProvider).resolveUrl(path);
});
