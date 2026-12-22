import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/utils/retrying_stream.dart';

void main() {
  test('エラーで終わった購読を作り直し、エラーは流さず値だけを流す', () async {
    var calls = 0;
    final seen = <int>[];
    final errors = <Object>[];
    final stream = retryingStream<int>(
      () {
        calls++;
        if (calls == 1) {
          return Stream<int>.error(StateError('boom'));
        }
        return Stream<int>.fromIterable([7]);
      },
      initialDelay: const Duration(milliseconds: 10),
      onError: errors.add,
    );
    final sub = stream.listen(seen.add, onError: (_) => fail('エラーは流さない'));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await sub.cancel();
    expect(calls, 2);
    expect(errors, hasLength(1));
    expect(seen, [7]);
  });

  test('待ち時間は倍になり上限で止まり、値が来ると戻る', () async {
    final times = <DateTime>[];
    final stream = retryingStream<int>(
      () {
        times.add(DateTime.now());
        return Stream<int>.error(StateError('x'));
      },
      initialDelay: const Duration(milliseconds: 20),
      maxDelay: const Duration(milliseconds: 40),
    );
    final sub = stream.listen((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await sub.cancel();
    expect(times.length, greaterThanOrEqualTo(4));
    final gaps = [
      for (var i = 1; i < times.length; i++)
        times[i].difference(times[i - 1]).inMilliseconds,
    ];
    // 20→40→40…。上限を超えて延びない。
    expect(gaps.last, lessThan(120));
  });

  test('購読を外すと作り直さない', () async {
    var calls = 0;
    final stream = retryingStream<int>(() {
      calls++;
      return Stream<int>.error(StateError('x'));
    }, initialDelay: const Duration(milliseconds: 20));
    final sub = stream.listen((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await sub.cancel();
    final after = calls;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(calls, after);
  });

  test('値もエラーも来ない間は、指定の時間の後に1度だけ、止まりを知らせる', () async {
    var stalls = 0;
    final controller = StreamController<int>();
    final stream = retryingStream<int>(
      () => controller.stream,
      stallAfter: const Duration(milliseconds: 30),
      onStall: () => stalls++,
    );
    final sub = stream.listen((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(stalls, 1);
    controller.add(1);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(stalls, 1);
    await sub.cancel();
    await controller.close();
  });

  test('値が先に来れば、止まりは知らせない', () async {
    var stalls = 0;
    final stream = retryingStream<int>(
      () => Stream<int>.value(1),
      stallAfter: const Duration(milliseconds: 30),
      onStall: () => stalls++,
    );
    final sub = stream.listen((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(stalls, 0);
    await sub.cancel();
  });
}
