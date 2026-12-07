import 'package:flutter/material.dart';

/// 帯の高さの目安。下の「最新へジャンプ」ボタンを、この分だけ上へずらす。
const double kNewMessagePeekHeight = 48;

/// 過去を読んでいる間に届いた新着を、入力欄の上に1行で知らせる帯（2026-12-07）。
/// 押すと最新へ移動し、下へ払うと消える。面は[surface]がUIスタイルに合わせて描く。
class NewMessagePeek extends StatelessWidget {
  const NewMessagePeek({
    required this.messageId,
    required this.avatar,
    required this.name,
    required this.body,
    required this.surface,
    required this.onTap,
    required this.onDismiss,
    super.key,
  });

  /// 次の新着に置き換わった時に、払った状態を引き継がない為の鍵。
  final String messageId;
  final Widget avatar;
  final String name;
  final String body;
  final Widget Function(Widget child) surface;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey('new-message-peek-$messageId'),
      direction: DismissDirection.down,
      onDismissed: (_) => onDismiss(),
      child: surface(
        InkWell(
          onTap: onTap,
          child: SizedBox(
            height: kNewMessagePeekHeight - 8,
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  avatar,
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '$name：',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(text: body.replaceAll('\n', ' ')),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
}
