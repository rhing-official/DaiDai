import 'package:daidai/utils/ime_composition_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime now;
  late ImeCompositionTracker tracker;

  setUp(() {
    now = DateTime(2026, 12, 7);
    tracker = ImeCompositionTracker(now: () => now);
  });

  test('変換していなければ、偽', () {
    expect(tracker.isActive, isFalse);
  });

  test('変換中は、時間が経っても真（Chromeは確定のEnterがこの間に来る）', () {
    tracker.start();
    now = now.add(const Duration(minutes: 1));
    expect(tracker.isActive, isTrue);
  });

  test('確定の直後は真で、少し経つと偽（Safariは確定が先に来る）', () {
    tracker.start();
    tracker.end();
    now = now.add(const Duration(milliseconds: 20));
    expect(tracker.isActive, isTrue);
    now = now.add(ImeCompositionTracker.commitGrace);
    expect(tracker.isActive, isFalse);
  });

  test('フォーカスを失うと、変換中のまま残らない', () {
    tracker.start();
    tracker.reset();
    expect(tracker.isActive, isFalse);
  });
}
