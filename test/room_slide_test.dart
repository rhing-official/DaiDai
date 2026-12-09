import 'package:daidai/features/chat/room_slide.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 2026-12-09: 寄合一覧の出入りの間、メッセージ画面を毎コマ並べ直して重かった。
const _list = 240.0;
const _handle = 14.0;
const _total = 1000.0;
const _chatKey = ValueKey('chat');

class _Probe extends StatefulWidget {
  const _Probe(this.widths, this.onInit);
  final List<double> widths;
  final VoidCallback onInit;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    key: _chatKey,
    builder: (context, constraints) {
      widget.widths.add(constraints.maxWidth);
      return const SizedBox.expand();
    },
  );
}

Widget _host(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: Align(
    alignment: Alignment.topLeft,
    child: SizedBox(width: _total, height: 400, child: child),
  ),
);

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.physicalSize = const Size(_total, 600);
    view.devicePixelRatio = 1;
    addTearDown(view.reset);
  });

  testWidgets('出現の間、メッセージ画面の幅は変わらず、左端は一覧と区切り線の端に付く', (tester) async {
    final controller = AnimationController(
      vsync: const TestVSync(),
      duration: const Duration(milliseconds: 280),
    );
    addTearDown(controller.dispose);
    final widths = <double>[];
    var inits = 0;
    Widget build(Animation<double>? animation) => _host(
      Row(
        children: [
          RoomPaneEntry(
            animation: animation,
            child: const SizedBox(key: ValueKey('list'), width: _list),
          ),
          RoomEntryShift(
            animation: animation,
            shift: _list,
            child: const SizedBox(key: ValueKey('handle'), width: _handle),
          ),
          Expanded(
            child: RoomEntryChat(
              animation: animation,
              shift: _list,
              child: _Probe(widths, () => inits++),
            ),
          ),
        ],
      ),
    );

    await tester.pumpWidget(build(controller));
    controller.forward();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      final t = roomEntryProgress(controller.value);
      final listRight = tester.getTopRight(find.byKey(const ValueKey('list')));
      final handleLeft = tester.getTopLeft(
        find.byKey(const ValueKey('handle')),
      );
      expect(listRight.dx, closeTo(_list * t, 0.01));
      expect(handleLeft.dx, closeTo(_list * t, 0.01));
      expect(
        tester.getTopLeft(find.byKey(_chatKey)).dx,
        closeTo(_list * t + _handle, 0.01),
      );
    }
    // 動きの間は、広い幅で1回だけ並べる。
    expect(widths, [_total - _handle]);

    await tester.pumpWidget(build(null));
    expect(widths, [_total - _handle, _total - _list - _handle]);
    expect(tester.getTopLeft(find.byKey(_chatKey)).dx, _list + _handle);
    expect(inits, 1);
  });

  testWidgets('収納の間、メッセージ画面は並べ直さず、位置だけが動く', (tester) async {
    final controller = AnimationController(
      vsync: const TestVSync(),
      duration: const Duration(milliseconds: 280),
    );
    addTearDown(controller.dispose);
    final widths = <double>[];
    var inits = 0;
    final probe = _Probe(widths, () => inits++);
    Widget build(Animation<double>? animation) => _host(
      RoomPaneFollow(
        animation: animation,
        slotWidth: _list + _handle,
        child: probe,
      ),
    );

    await tester.pumpWidget(build(controller));
    controller.forward();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      expect(
        tester.getTopLeft(find.byKey(_chatKey)).dx,
        closeTo(
          (_list + _handle) * (1 - roomExitProgress(controller.value)),
          .01,
        ),
      );
    }
    await tester.pumpWidget(build(null));
    expect(widths, [_total]);
    expect(inits, 1);
  });

  testWidgets('検索欄は、寄合一覧と同じ進み具合で伸び縮みする', (tester) async {
    final controller = AnimationController(
      vsync: const TestVSync(),
      duration: const Duration(milliseconds: 280),
    );
    addTearDown(controller.dispose);
    Widget build({
      required Animation<double>? animation,
      required bool wide,
      required bool entering,
    }) => _host(
      Align(
        alignment: Alignment.topLeft,
        child: RoomSlideSearchBox(
          animation: animation,
          narrowWidth: 200,
          wideWidth: 500,
          wide: wide,
          entering: entering,
          child: const SizedBox(key: ValueKey('search'), height: 40),
        ),
      ),
    );
    double width() =>
        tester.getSize(find.byKey(const ValueKey('search'))).width;

    for (final entering in [true, false]) {
      controller.value = 0;
      await tester.pumpWidget(
        build(animation: controller, wide: entering, entering: entering),
      );
      expect(width(), entering ? 200 : 500);
      controller.forward();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 40));
        final progress = entering
            ? roomEntryProgress(controller.value)
            : 1 - roomExitProgress(controller.value);
        expect(width(), closeTo(200 + 300 * progress, 0.01));
      }
      await tester.pumpWidget(
        build(animation: null, wide: entering, entering: entering),
      );
      expect(width(), entering ? 500 : 200);
    }
  });
}
