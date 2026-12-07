import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../l10n/strings.dart';
import '../../router/back_stack.dart';

/// 緊急の発信（通話ボタンの長押し、2026-11-25）の確認。受け手の端末のおやすみモードを貫通して
/// 鳴るため、乱用しないよう、毎回確認する。
/// 発信してよければ`true`。
Future<bool> confirmUrgentCall(BuildContext context, Strings strings) async {
  if (!context.mounted) return false;
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(strings.urgentCallConfirmTitle),
      content: Text(strings.urgentCallConfirmBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(strings.urgentCallConfirmAction),
        ),
      ],
    ),
  );
  return ok == true;
}

/// 通話中に、別の通話へ入る前の確認（2026-12-06）。同時に入れる通話は1つだけで、入ると今の
/// 通話が終わる為、黙って切らずに確認する。入ってよければ`true`。
///
/// 表示は[CallSwitchPromptOverlay]が行う。`showDialog`は、PC・Webの通話画面（`CallOverlay`、
/// Navigatorより上の層）の背面に出て気付けない（2026-12-07）。
Future<bool> confirmSwitchCall(BuildContext context, Strings strings) async {
  if (!context.mounted) return false;
  return ProviderScope.containerOf(
    context,
    listen: false,
  ).read(callSwitchPromptProvider.notifier).ask(strings);
}

/// 表示中の、通話の切り替えの確認。
class CallSwitchPrompt {
  CallSwitchPrompt(this.strings);

  final Strings strings;
  final Completer<bool> result = Completer<bool>();
}

class CallSwitchPromptNotifier extends Notifier<CallSwitchPrompt?> {
  @override
  CallSwitchPrompt? build() => null;

  Future<bool> ask(Strings strings) {
    answer(false); // 前の確認が残っていれば、やめた扱いにする。
    final prompt = CallSwitchPrompt(strings);
    state = prompt;
    return prompt.result.future;
  }

  void answer(bool ok) {
    final prompt = state;
    if (prompt == null) return;
    state = null;
    prompt.result.complete(ok);
  }
}

final callSwitchPromptProvider =
    NotifierProvider<CallSwitchPromptNotifier, CallSwitchPrompt?>(
      CallSwitchPromptNotifier.new,
    );

/// 通話の切り替えの確認を描く層。`main.dart`で、通話画面・バナーより上に置く。
class CallSwitchPromptOverlay extends ConsumerWidget {
  const CallSwitchPromptOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prompt = ref.watch(callSwitchPromptProvider);
    if (prompt == null) return const SizedBox.shrink();
    void answer(bool ok) =>
        ref.read(callSwitchPromptProvider.notifier).answer(ok);
    return Positioned.fill(
      child: PointerInterceptor(
        child: BackEntry(
          active: true,
          layer: true,
          onBack: () => answer(false),
          child: _EscapeToCancel(
            onCancel: () => answer(false),
            child: Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => answer(false),
                  child: const ColoredBox(color: Colors.black54),
                ),
                SafeArea(
                  child: AlertDialog(
                    title: Text(prompt.strings.switchCallConfirmTitle),
                    content: Text(prompt.strings.switchCallConfirmBody),
                    actions: [
                      TextButton(
                        onPressed: () => answer(false),
                        child: Text(prompt.strings.cancel),
                      ),
                      FilledButton(
                        onPressed: () => answer(true),
                        child: Text(prompt.strings.switchCallConfirmAction),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 表示した時にフォーカスを取り（通話画面から移す）、Escでキャンセルする。
class _EscapeToCancel extends StatefulWidget {
  const _EscapeToCancel({required this.onCancel, required this.child});

  final VoidCallback onCancel;
  final Widget child;

  @override
  State<_EscapeToCancel> createState() => _EscapeToCancelState();
}

class _EscapeToCancelState extends State<_EscapeToCancel> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'call-switch-prompt');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _focusNode,
    onKeyEvent: (node, event) {
      if (event is KeyDownEvent &&
          event.logicalKey == LogicalKeyboardKey.escape) {
        widget.onCancel();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    },
    child: widget.child,
  );
}
