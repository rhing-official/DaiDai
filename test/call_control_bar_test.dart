import 'package:daidai/features/call/call_control_bar.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _bar({
  required bool isVideo,
  bool handRaised = false,
  VoidCallback? onToggleHand,
  void Function(String)? onReaction,
}) => ProviderScope(
  overrides: [initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat)],
  child: MaterialApp(
    home: Scaffold(
      body: SizedBox(
        width: 600,
        child: CallControlBar(
          isGekiga: false,
          isGlass: false,
          enabled: true,
          muted: false,
          onToggleMute: () {},
          speakerOn: false,
          onToggleSpeaker: () {},
          showSpeakerToggle: false,
          switchingCallType: false,
          onToggleVideoType: () {},
          isVideo: isVideo,
          hasMultipleCameras: true,
          switchingCamera: false,
          onSwitchCamera: () {},
          onHangUp: () {},
          handRaised: handRaised,
          onToggleHand: onToggleHand,
          onReaction: onReaction,
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('ビデオがオフの間は、カメラ前後切り替えのボタンを枠ごと詰める', (t) async {
    await t.pumpWidget(_bar(isVideo: false));
    expect(find.byIcon(Icons.cameraswitch), findsNothing);
    final off = t.widgetList(find.byType(Expanded)).length;

    await t.pumpWidget(_bar(isVideo: true));
    expect(find.byIcon(Icons.cameraswitch), findsOneWidget);
    expect(t.widgetList(find.byType(Expanded)).length, off + 1);
  });

  testWidgets('手とリアクションのボタンは、渡された時だけ出る', (t) async {
    await t.pumpWidget(_bar(isVideo: false));
    expect(find.byIcon(Icons.back_hand_outlined), findsNothing);
    expect(find.byIcon(Icons.add_reaction_outlined), findsNothing);

    await t.pumpWidget(
      _bar(isVideo: false, onToggleHand: () {}, onReaction: (_) {}),
    );
    expect(find.byIcon(Icons.back_hand_outlined), findsOneWidget);
    expect(find.byIcon(Icons.add_reaction_outlined), findsOneWidget);
  });

  testWidgets('手を挙げている間は、塗りの手のアイコンになり、押すと切り替えを呼ぶ', (t) async {
    var toggled = 0;
    await t.pumpWidget(
      _bar(isVideo: false, handRaised: true, onToggleHand: () => toggled++),
    );
    expect(find.byIcon(Icons.back_hand), findsOneWidget);
    await t.tap(find.byIcon(Icons.back_hand));
    expect(toggled, 1);
  });

  testWidgets('リアクションの絵文字を選ぶと、送る処理を呼んでポップアップが閉じる', (t) async {
    final sent = <String>[];
    await t.pumpWidget(_bar(isVideo: false, onReaction: sent.add));
    await t.tap(find.byIcon(Icons.add_reaction_outlined));
    await t.pumpAndSettle();
    expect(find.text('🎉'), findsOneWidget);
    await t.tap(find.text('🎉'));
    await t.pumpAndSettle();
    expect(sent, ['🎉']);
    expect(find.text('🎉'), findsNothing);
  });
}
