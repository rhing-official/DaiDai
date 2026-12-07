import 'package:daidai/features/chat/chat_name_line.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // アイコン1つ分は28、「+n」は16とする。
  ({int shown, int extra}) fit(double room, int members) => nameLineAvatarFit(
    room: room,
    members: members,
    cell: 28,
    plusWidth: (_) => 16,
  );

  test('全員が入れば、全員を出し、+nは出さない', () {
    expect(fit(84, 3), (shown: 3, extra: 0));
    expect(fit(500, 3), (shown: 3, extra: 0));
  });

  test('入らなければ、入る数と+nを出す', () {
    expect(fit(80, 5), (shown: 2, extra: 3));
  });

  test('アイコン1つと+nがちょうど入れば出し、足りなければ何も出さない', () {
    expect(fit(44, 5), (shown: 1, extra: 4));
    expect(fit(43, 5), (shown: 0, extra: 0));
    // アイコン1つ分だけの空き。
    expect(fit(28, 2), (shown: 0, extra: 0));
  });

  test('空きが無ければ、何も出さない', () {
    expect(fit(0, 5), (shown: 0, extra: 0));
    expect(fit(-8, 5), (shown: 0, extra: 0));
  });

  test('1人だけなら、1つ分の空きで出す', () {
    expect(fit(28, 1), (shown: 1, extra: 0));
    expect(fit(27, 1), (shown: 0, extra: 0));
  });
}
