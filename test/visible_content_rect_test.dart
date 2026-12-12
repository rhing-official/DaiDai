import 'package:daidai/features/chat/message_entrance.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/slide_transition_style.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/theme/motion.dart';
import 'package:daidai/widgets/pane_modal_popup.dart';
import 'package:daidai/widgets/scribble_paint.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:daidai/widgets/sweep_reveal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// 「走り」「描き」が、箱の範囲だけに掛かる（2026-12-12、ユーザー報告:
/// 小さな要素でも画面全体に掛かる箇所が有る）。見える箱を探す関数と、新着メッセージの入場の確認。
void main() {
  const screen = Size(800, 600);

  // [child]を、画面いっぱいの層に入れて、見える箱の範囲を返す。
  Future<Rect> rectOf(WidgetTester tester, Widget child) async {
    final key = GlobalKey();
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SweepLayerReveal(key: key, progress: 0.5, child: child),
      ),
    );
    final layer = tester.renderObject<RenderProxyBox>(find.byKey(key));
    return visibleContentRect(layer);
  }

  const box = DecoratedBox(
    decoration: BoxDecoration(color: Color(0xFF3366FF)),
    child: SizedBox(width: 200, height: 100),
  );

  testWidgets('Stack: 全面の幕と、位置を決めた箱が並ぶ作り。箱だけ', (tester) async {
    final r = await rectOf(
      tester,
      Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              child: Container(color: const Color(0x01000000)),
            ),
          ),
          Positioned(left: 100, top: 50, width: 200, height: 100, child: box),
        ],
      ),
    );
    expect(r, const Rect.fromLTWH(100, 50, 200, 100));
  });

  testWidgets('LayoutBuilder → Center → SizedBox → 箱: 箱だけ', (tester) async {
    final r = await rectOf(
      tester,
      LayoutBuilder(builder: (context, c) => const Center(child: box)),
    );
    expect(r.size, const Size(200, 100));
    expect(r.center, const Offset(400, 300));
  });

  testWidgets('Stack → Positioned の箱: 箱だけ', (tester) async {
    final r = await rectOf(
      tester,
      const Stack(children: [Positioned(right: 20, bottom: 30, child: box)]),
    );
    expect(r, const Rect.fromLTWH(580, 470, 200, 100));
  });

  testWidgets('スクロールの面の中の箱: 面を箱として止まる', (tester) async {
    final r = await rectOf(
      tester,
      const Center(
        child: SizedBox(
          width: 300,
          height: 200,
          child: SingleChildScrollView(child: SizedBox(height: 900)),
        ),
      ),
    );
    expect(r.size, const Size(300, 200));
  });

  testWidgets('全面の箱が1つだけ: 全面のまま。全画面のビューア', (tester) async {
    final r = await rectOf(
      tester,
      const SizedBox.expand(
        child: DecoratedBox(decoration: BoxDecoration(color: Colors.black)),
      ),
    );
    expect(r, Offset.zero & screen);
  });

  testWidgets('箱が無い: 層の全体', (tester) async {
    final r = await rectOf(tester, const Center(child: Text('あ')));
    expect(r, Offset.zero & screen);
  });

  testWidgets('離れた箱が2つ: 両方を含む外接の矩形', (tester) async {
    final r = await rectOf(
      tester,
      const Stack(
        children: [
          Positioned(left: 10, top: 10, width: 50, height: 50, child: box),
          Positioned(left: 300, top: 200, width: 50, height: 50, child: box),
        ],
      ),
    );
    expect(r, const Rect.fromLTRB(10, 10, 350, 250));
  });

  realPopupTest();

  for (final fromRight in [false, true]) {
    testWidgets('新着メッセージの入場（走り）: 行の全幅ではなく、吹き出しの範囲だけ。'
        '${fromRight ? '右寄せ' : '左寄せ'}', (tester) async {
      final key = GlobalKey();
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            key: key,
            child: ColoredBox(
              color: Colors.white,
              child: entranceFrame(
                style: SlideTransitionStyle.sweep,
                t: 0.5,
                fromRight: fromRight,
                child: Align(
                  alignment: fromRight ? Alignment.topRight : Alignment.topLeft,
                  child: const SizedBox(
                    width: 200,
                    height: 60,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: Color(0xFF3366FF)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final layer = tester.renderObject<RenderProxyBox>(
        find.byType(SweepLayerReveal),
      );
      final r = visibleContentRect(layer);
      expect(r.width, 200);
      expect(r.height, 60);
      expect(r.left, fromRight ? 600 : 0);
    });
  }
}

/// 本物のポップアップ（`showAlbumDetailPopup`）で、箱の範囲が、画面全体にならないこと。
void realPopupTest() {
  testWidgets('詳細ポップアップ（LayoutBuilder入り）: 動きの層の範囲が、画面全体ではない', (tester) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final saved = activeSlideTransitionStyle;
    activeSlideTransitionStyle = SlideTransitionStyle.sweep;
    addTearDown(() => activeSlideTransitionStyle = saved);
    late BuildContext ctx;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialAppUiStyleProvider.overrideWithValue(AppUiStyle.flat),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              ctx = context;
              return const Scaffold();
            },
          ),
        ),
      ),
    );
    showAlbumDetailPopup<void>(
      ctx,
      builder: (_) => const SizedBox(width: 300, height: 200),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final layers = tester
        .renderObjectList<RenderProxyBox>(find.byType(SweepLayerReveal))
        .toList();
    expect(layers, isNotEmpty);
    final r = visibleContentRect(layers.last);
    expect(r.width, lessThan(1000 * 0.9));
    expect(r.height, lessThan(800 * 0.9));
  });
}
