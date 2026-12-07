import 'package:daidai/features/chat/room_member_memory.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const all = ['a', 'b', 'c'];

  test('届いた値、覚えた値の順に使う', () {
    final loaded = nameLineMembers(
      roomsEnabled: true,
      groupMemberIds: all,
      loaded: const ['a'],
      remembered: const ['a', 'b'],
    );
    expect(loaded.memberIds, ['a']);
    expect(loaded.pending, isFalse);

    final remembered = nameLineMembers(
      roomsEnabled: true,
      groupMemberIds: all,
      loaded: null,
      remembered: const ['a', 'b'],
    );
    expect(remembered.memberIds, ['a', 'b']);
    expect(remembered.pending, isFalse);
  });

  test('どちらも無ければ、確定させない。寄合がオフなら広場の全員', () {
    expect(
      nameLineMembers(
        roomsEnabled: true,
        groupMemberIds: all,
        loaded: null,
        remembered: null,
      ).pending,
      isTrue,
    );
    final off = nameLineMembers(
      roomsEnabled: false,
      groupMemberIds: all,
      loaded: null,
      remembered: null,
    );
    expect(off.memberIds, all);
    expect(off.pending, isFalse);
  });

  test('覚えは広場と寄合の組で引く', () {
    final memory = RoomMemberMemory()..remember('g', 'r', const ['a']);
    expect(memory.recall('g', 'r'), ['a']);
    expect(memory.recall('g2', 'r'), isNull);
  });
}
