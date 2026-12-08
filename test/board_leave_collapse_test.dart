import 'package:daidai/features/board/boards_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// 談論から別の項目へ移る時は、看板を収納してから切り替える。カードを開いていなくても同じ
// （2026-12-08）。看板が出ていない時は、待たない。
void main() {
  Future<WidgetRef> pumpRef(WidgetTester tester) async {
    late WidgetRef captured;
    await tester.pumpWidget(
      ProviderScope(
        child: Consumer(
          builder: (context, ref, _) {
            captured = ref;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    return captured;
  }

  testWidgets('広い画面では、カードを開いていなくても、収納してから移る', (tester) async {
    final ref = await pumpRef(tester);
    ref.read(boardPaneWideProvider('b1').notifier).set(true);
    var left = false;
    leaveBoardWithCollapse(ref, 'b1', () => left = true);
    expect(left, isFalse);
    expect(ref.read(boardLeavingProvider('b1')), isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(left, isTrue);
    expect(ref.read(boardLeavingProvider('b1')), isFalse);
  });

  testWidgets('収納を始めると同時に、行き先のメンバーを名前の行へ渡す', (tester) async {
    final ref = await pumpRef(tester);
    ref.read(boardPaneWideProvider('b1').notifier).set(true);
    leaveBoardWithCollapse(ref, 'b1', () {}, nextMemberIds: ['a', 'b']);
    expect(ref.read(boardNextMembersProvider('b1')), ['a', 'b']);
    await tester.pump(const Duration(seconds: 1));
    expect(ref.read(boardNextMembersProvider('b1')), isNull);
  });

  testWidgets('狭い画面・収納済みの時は、すぐに移る', (tester) async {
    final ref = await pumpRef(tester);
    var count = 0;
    leaveBoardWithCollapse(ref, 'b1', () => count++);
    expect(count, 1);
    ref.read(boardPaneWideProvider('b1').notifier).set(true);
    ref.read(boardPanelOpenProvider('b1').notifier).set(false);
    leaveBoardWithCollapse(ref, 'b1', () => count++);
    expect(count, 2);
  });
}
