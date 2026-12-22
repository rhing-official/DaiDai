import 'package:flutter/material.dart';

import 'call_hand_raise.dart';
import 'call_tile_layout.dart';

/// タイルの角に出す、手を挙げている印。
class CallHandBadge extends StatelessWidget {
  const CallHandBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return const CallLabelSheet(
      child: Text('✋', style: TextStyle(fontSize: 16)),
    );
  }
}

/// タイルの下から上へ、ゆっくり薄れながら浮かぶ絵文字。[kCallReactionDuration]で消える。
/// 同じタイルへ続けて送った時は、親が`ValueKey`を変えて、動きを最初からやり直す。
class CallReactionFloat extends StatelessWidget {
  const CallReactionFloat({required this.emoji, super.key});

  final String emoji;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final rise = constraints.maxHeight * 0.6;
          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: kCallReactionDuration,
            curve: Curves.easeOut,
            builder: (context, t, child) => Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: 24 + rise * t),
                child: Opacity(opacity: (1 - t).clamp(0.0, 1.0), child: child),
              ),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 40)),
          );
        },
      ),
    );
  }
}
