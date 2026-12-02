import 'package:daidai/features/note/jam_canvas_view.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/app_user.dart';
import 'package:daidai/models/note_object.dart';
import 'package:daidai/models/note_stroke.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/repositories/note_repository.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeNotes implements NoteRepository {
  final added = <NoteStroke>[];

  @override
  Stream<List<NoteStroke>> watchStrokes({
    required bool isDm,
    required String conversationId,
    required String roomId,
    required String noteId,
  }) => Stream.value(const []);

  @override
  Stream<List<NoteObject>> watchObjects({
    required bool isDm,
    required String conversationId,
    required String roomId,
    required String noteId,
  }) => Stream.value(const []);

  @override
  Future<String> addStroke({
    required bool isDm,
    required String conversationId,
    required String roomId,
    required String noteId,
    required NoteStroke stroke,
  }) async {
    added.add(stroke);
    return 'id${added.length}';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_FakeNotes> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final notes = _FakeNotes();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        noteRepositoryProvider.overrideWithValue(notes),
        initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
        initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: JamCanvasView(
            isDm: true,
            conversationId: 'dm1',
            roomId: 'room1',
            noteId: 'note1',
            currentUser: AppUser(userId: 'u1', rhingSeed: 'seed'),
            foreground: Colors.black,
            background: Colors.grey.shade200,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  // 既定は選択ツール（2026-12-02）。ペンで描くテスト用に切り替える。
  await tester.tap(find.byIcon(Icons.edit));
  await tester.pump();
  return notes;
}

/// キャンバス（白い`Container`）の幅。
double _canvasWidth(WidgetTester tester) {
  final container = tester
      .widgetList<Container>(find.byType(Container))
      .firstWhere((c) => c.color == Colors.white);
  return (container.constraints!).maxWidth;
}

void main() {
  group('純粋関数', () {
    test('clampDrawZoom: 極小〜500%に収める', () {
      expect(clampDrawZoom(0.0001), kDrawMinZoom);
      expect(clampDrawZoom(0.1), 0.1);
      expect(clampDrawZoom(10), kDrawMaxZoom);
      expect(clampDrawZoom(2), 2);
    });

    test('zoomedScrollOffset: 焦点の下のコンテンツが動かない', () {
      // コンテンツ上の点 (offset+focal)/zoom が、倍率変更の前後で同じ位置に残る。
      const offset = 120.0, focal = 80.0, oldZoom = 1.0, newZoom = 2.0;
      final next = zoomedScrollOffset(
        offset: offset,
        focal: focal,
        oldZoom: oldZoom,
        newZoom: newZoom,
      );
      expect((offset + focal) / oldZoom, (next + focal) / newZoom);
    });
  });

  testWidgets('ツールバーの＋／−でキャンバスの幅が変わり、倍率表示をタップで100%へ戻る', (tester) async {
    await _pump(tester);
    // キャンバスは基準の領域（論理1000）の外側に余白（各1000）を足した3000幅
    // （画面幅400＝論理1000に合わせた倍率0.4を掛けて1200）。
    expect(_canvasWidth(tester), closeTo(1200, 0.01));
    expect(find.text('100%'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.zoom_in));
    await tester.pumpAndSettle();
    expect(_canvasWidth(tester), closeTo(1200 * kDrawZoomStep, 0.01));

    await tester.tap(find.byIcon(Icons.zoom_out));
    await tester.tap(find.byIcon(Icons.zoom_out));
    await tester.pumpAndSettle();
    expect(_canvasWidth(tester), closeTo(1200 / kDrawZoomStep, 0.01));

    await tester.tap(find.text('${(100 / kDrawZoomStep).round()}%'));
    await tester.pumpAndSettle();
    expect(_canvasWidth(tester), closeTo(1200, 0.01));
  });

  testWidgets('拡大してもペンの座標は論理座標（保存値）に正しく変換される', (tester) async {
    final notes = await _pump(tester);
    Finder canvasFinder() => find.byWidgetPredicate(
      (w) => w is Container && w.color == Colors.white,
    );

    // 画面上の点を描き、キャンバス左上からの相対位置と実効倍率から期待値を計算する。
    Future<void> drawAndCheck(double zoom) async {
      final origin = tester.getTopLeft(canvasFinder());
      // 領域は原点が負の側まで広がっている為、画面内（ビューポートの中央付近）の点を描く。
      final start = tester.getCenter(find.byType(JamCanvasView));
      final gesture = await tester.startGesture(start);
      await gesture.moveBy(const Offset(20, 0));
      await gesture.up();
      await tester.pumpAndSettle();
      final stroke = notes.added.last;
      final scale = 0.4 * zoom; // 400px幅＝論理1000の画面幅フィットに倍率を掛ける
      // 論理座標 = キャンバス内の位置 / 倍率 + 領域の左上（余白の分、-1000）。
      expect(
        stroke.points[0],
        closeTo((start.dx - origin.dx) / scale - 1000, 0.2),
      );
      expect(
        stroke.points[1],
        closeTo((start.dy - origin.dy) / scale - 1000, 0.2),
      );
      expect(stroke.points[2] - stroke.points[0], closeTo(20 / scale, 0.2));
    }

    await drawAndCheck(1.0);
    await tester.tap(find.byIcon(Icons.zoom_in)); // 125%
    await tester.pumpAndSettle();
    await drawAndCheck(kDrawZoomStep);
    await tester.tap(find.byIcon(Icons.zoom_out));
    await tester.tap(find.byIcon(Icons.zoom_out)); // 80%
    await tester.pumpAndSettle();
    await drawAndCheck(1 / kDrawZoomStep);
    expect(notes.added.length, 3);
  });

  testWidgets('ピンチ（拡大率の直接指定）で拡大したフレームで、スクロール位置も同時に決まる', (tester) async {
    // 以前は、倍率だけが変わった1フレームを描いた後にスクロール位置を補正していた為、
    // 拡大のたびに2回描かれてカクついていた（2026-12-02）。
    await _pump(tester);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byIcon(Icons.zoom_in));
      await tester.pumpAndSettle();
    }
    List<double> offsets() => tester
        .stateList<ScrollableState>(find.byType(Scrollable))
        .map((s) => s.position.pixels)
        .toList();
    final at =
        tester.getCenter(find.byType(JamCanvasView)) + const Offset(80, 60);
    // 画面に描かれる時点（そのフレームの終わり）のスクロール位置を控える。
    // 先に登録するので、アプリ側の後処理より前に呼ばれる。
    var afterOneFrame = <double>[];
    tester.binding.addPostFrameCallback((_) => afterOneFrame = offsets());
    await tester.sendEventToBinding(
      PointerScaleEvent(position: at, scale: 1.3),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(offsets(), afterOneFrame);
    expect(afterOneFrame.any((v) => v > 0), isTrue);
  });

  testWidgets('2本指のピンチで倍率が変わり、描画中の線は破棄される', (tester) async {
    final notes = await _pump(tester);
    final center = tester.getCenter(find.byType(JamCanvasView));

    final first = await tester.startGesture(center - const Offset(20, 0));
    await first.moveBy(const Offset(0, 10));
    final second = await tester.startGesture(center + const Offset(20, 0));
    // 2本の距離を広げる（40→120）。
    await first.moveTo(center - const Offset(60, 0));
    await second.moveTo(center + const Offset(60, 0));
    await tester.pump();
    await first.up();
    await second.up();
    await tester.pumpAndSettle();

    expect(notes.added, isEmpty);
    final text = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere((t) => t.endsWith('%'));
    expect(int.parse(text.replaceAll('%', '')), greaterThan(150));
  });
}
