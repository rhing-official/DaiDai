import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/strings.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/custom_emoji_image.dart';

/// メッセージ内の広場のカスタム絵文字をタップした時のポップアップ（2026-12-03）。大きな絵文字と
/// 名前を出す。[onInsert]が有る時だけ「入力欄に入れる」ボタンを出す（入力欄が使えない語らい・
/// 絵文字がこの広場に無い時は`null`）。標準の絵文字では開かない。入力欄へ勝手には入れない
/// （誤タップで下書きが変わる為）。
Future<void> showCustomEmojiPopup(
  BuildContext context, {
  required String name,
  required String path,
  VoidCallback? onInsert,
}) {
  final container = ProviderScope.containerOf(context);
  return showAppDialog<void>(
    context: context,
    builder: (dialogContext) => UncontrolledProviderScope(
      container: container,
      child: CustomEmojiPopup(
        name: name,
        path: path,
        onInsert: onInsert == null
            ? null
            : () {
                Navigator.of(dialogContext).pop();
                onInsert();
              },
      ),
    ),
  );
}

class CustomEmojiPopup extends ConsumerWidget {
  const CustomEmojiPopup({
    required this.name,
    required this.path,
    this.onInsert,
    super.key,
  });

  final String name;
  final String path;
  final VoidCallback? onInsert;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    return AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomEmojiImage(path: path, size: 96),
          const SizedBox(height: 12),
          Text(':$name:', style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
      actions: [
        if (onInsert != null)
          FilledButton(
            onPressed: onInsert,
            child: Text(strings.customEmojiInsertButton),
          ),
      ],
    );
  }
}
