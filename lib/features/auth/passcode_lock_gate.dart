import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/call_answer_providers.dart';
import '../../providers/passcode_lock_provider.dart';
import '../../providers/repository_providers.dart';
import '../../providers/ring_launch_provider.dart';
import '../call/active_call_session.dart';
import 'passcode_lock_screen.dart';
import '../../widgets/delayed_spinner.dart';

/// サインイン済み・アカウント状態も正常だが、端末側のパスコードロックが
/// 有効な場合に[child]の代わりに[PasscodeLockScreen]を表示するゲート
/// （2026-09-11追加）。`AuthGate`（`_AuthenticatedUserGateState.build()`）の
/// 最後、`widget.builder`呼び出しをラップする形で挟み込む。招待リンク等の
/// 入り口を含め`AuthGate`を経由する全ての画面に一貫してロックがかかる。
class PasscodeLockGate extends ConsumerStatefulWidget {
  const PasscodeLockGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<PasscodeLockGate> createState() => _PasscodeLockGateState();
}

class _PasscodeLockGateState extends ConsumerState<PasscodeLockGate> {
  // `build()`のたびに新しいFutureを生成すると、そのたびにFutureBuilderが
  // ConnectionState.waitingへ戻ってしまう（`_DmChatPaneState
  // ._messagesController`のdocコメントと同じ理由）ため、`initState`で
  // 一度だけ生成する。
  late final Future<bool> _isPasscodeSetFuture = ref
      .read(passcodeRepositoryProvider)
      .isPasscodeSet();

  @override
  Widget build(BuildContext context) {
    final unlocked = ref.watch(isAppUnlockedProvider);
    // 着信・通話中は、OSの電話アプリがパスコード無しで応答できるのと同じ考え方で、
    // パスコードロックを一時的にスキップしてすぐ通話画面を表示する（2026-12-06、
    // ユーザー決定）。このゲートの内側にある応答処理（`IncomingCallListener`・
    // `GroupIncomingCallListener`）自体がロック中は一切動かず、着信に応答できなかった
    // 不具合（iOS・Android共通、2026-12-06判明）の対応を兼ねる。通話が終わって
    // これらのプロバイダが全て空になれば、ロックされたままの端末は通常通り再度隠れる。
    final hasIncomingOrActiveCall =
        ref.watch(ringLaunchProvider) != null ||
        ref.watch(pendingCallAnswerProvider) != null ||
        ref.watch(activeCallSessionProvider) != null;
    // 常に`FutureBuilder`で包み、判定は中で行う。通話の有無で包み方を変えると木の形が変わり、
    // 通話の開始と終了のたびにホーム以下が丸ごと作り直される。通話の切り替えは、今の通話が
    // 終わった瞬間に呼び出し元が破棄され、切り替え先に入れなかった（2026-12-07）。
    return FutureBuilder<bool>(
      future: _isPasscodeSetFuture,
      builder: (context, snapshot) {
        if (unlocked || hasIncomingOrActiveCall) return widget.child;
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: DelayedSpinner());
        }
        if (snapshot.data == true) return const PasscodeLockScreen();
        return widget.child;
      },
    );
  }
}
