import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/features/auth/passcode_lock_gate.dart';
import 'package:daidai/features/auth/passcode_lock_screen.dart';
import 'package:daidai/features/call/active_call_session.dart';
import 'package:daidai/features/call/urgent_call.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/l10n/strings.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/call_answer_providers.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/repositories/passcode_repository.dart';

class _Passcode implements PasscodeRepository {
  _Passcode(this.set);
  final bool set;

  @override
  Future<bool> isPasscodeSet() async => set;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<bool>.value(false);
}

class _NoCall extends ActiveCallSessionNotifier {
  @override
  ActiveCallSession? build() => null;
}

class _Child extends StatefulWidget {
  const _Child();

  static int created = 0;

  @override
  State<_Child> createState() => _ChildState();
}

class _ChildState extends State<_Child> {
  @override
  void initState() {
    super.initState();
    _Child.created++;
  }

  @override
  Widget build(BuildContext context) => const Text('home');
}

void main() {
  testWidgets('通話の印が付いて消えても、中の画面は作り直されない', (tester) async {
    _Child.created = 0;
    final container = ProviderContainer(
      overrides: [
        passcodeRepositoryProvider.overrideWithValue(_Passcode(false)),
        activeCallSessionProvider.overrideWith(_NoCall.new),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: PasscodeLockGate(child: _Child())),
      ),
    );
    await tester.pumpAndSettle();
    final pending = container.read(pendingCallAnswerProvider.notifier);
    pending.set(const PendingCallAnswer(kind: 'dm', callId: 'a'));
    await tester.pumpAndSettle();
    pending.clear();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(_Child.created, 1);
  });

  testWidgets('パスコードが有れば、ロック画面を出す', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          passcodeRepositoryProvider.overrideWithValue(_Passcode(true)),
          initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
          activeCallSessionProvider.overrideWith(_NoCall.new),
        ],
        child: const MaterialApp(home: PasscodeLockGate(child: _Child())),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(PasscodeLockScreen), findsOneWidget);
    expect(find.text('home'), findsNothing);
  });

  testWidgets('切り替えの確認は、全面を覆う層より前に出て、押した結果が返る', (tester) async {
    late BuildContext inside;
    var coveredTaps = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          builder: (context, child) => Stack(
            children: [
              Positioned.fill(child: child!),
              // 通話画面の代わりの、全面を覆う層。
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => coveredTaps++,
                  child: const ColoredBox(color: Colors.grey),
                ),
              ),
              const CallSwitchPromptOverlay(),
            ],
          ),
          home: Builder(
            builder: (context) {
              inside = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    final strings = Strings.ja;
    for (final (label, expected) in [
      (strings.switchCallConfirmAction, true),
      (strings.cancel, false),
    ]) {
      final result = confirmSwitchCall(inside, strings);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(await result, expected);
    }
    expect(coveredTaps, 0);
  });
}
