import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/group_emoji_providers.dart';
import 'sticker_image.dart';

/// カスタム絵文字の画像（2026-12-01）。Storageの[path]からURLを引いて表示する。読み込み中・
/// 失敗した時は、同じ大きさの空きだけを置く（文字の並びが動かないように）。
class CustomEmojiImage extends ConsumerWidget {
  const CustomEmojiImage({required this.path, required this.size, super.key});

  final String path;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(emojiUrlProvider(path));
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return SizedBox(
      width: size,
      height: size,
      child: url.maybeWhen(
        data: (value) => StickerImage(
          value,
          width: size,
          height: size,
          fit: BoxFit.contain,
          cacheWidth: (size * dpr).round(),
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
        orElse: () => const SizedBox.shrink(),
      ),
    );
  }
}
