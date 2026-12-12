import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/theme/block/block_theme.dart';
import 'package:daidai/theme/popup_surface_colors.dart';
import 'package:daidai/theme/slant/slant_theme.dart';
import 'package:daidai/widgets/ring_list_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(
  theme: SlantTheme.build(const Color(0xFFD80000), null),
  home: Scaffold(body: Center(child: child)),
);

/// 描かれた形の左上の隅（0,0）は削れ、右上の隅は残る。
void _expectSlanted(Path path, Size size) {
  expect(path.contains(const Offset(1, 1)), isFalse, reason: '左上の隅が削れていない');
  expect(
    path.contains(Offset(size.width - 2, 2)),
    isTrue,
    reason: '右上の隅が残っていない',
  );
}

void main() {
  testWidgets('斜陽: カードの装飾は、斜めの平行四辺形で子を切り抜く', (tester) async {
    late Decoration d;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) {
            d = framedCardDecoration(
              context,
              borderRadius: BorderRadius.circular(16),
              color: Colors.red,
            );
            return const SizedBox();
          },
        ),
      ),
    );
    expect(d, isA<ShapeDecoration>());
    final shape = (d as ShapeDecoration).shape;
    expect(shape, isA<SlantBorder>());
    _expectSlanted(
      shape.getOuterPath(const Rect.fromLTWH(0, 0, 200, 80)),
      const Size(200, 80),
    );
  });

  testWidgets('斜陽: ポップアップの箱も、斜めの平行四辺形', (tester) async {
    late Decoration d;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) {
            d = popupCardDecoration(context, Brightness.dark, AppUiStyle.slant);
            return const SizedBox();
          },
        ),
      ),
    );
    expect((d as ShapeDecoration).shape, isA<SlantBorder>());
  });

  testWidgets('斜陽: 角丸の形の代わりの appShape も、斜めの平行四辺形', (tester) async {
    late OutlinedBorder b;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) {
            b = appShape(context, 12);
            return const SizedBox();
          },
        ),
      ),
    );
    // 寸法を見て、円は円のまま、それ以外は平行四辺形になる形。長方形なら、左上の隅が削れる。
    expect(b, isA<SlantAwareBorder>());
    _expectSlanted(
      b.getOuterPath(const Rect.fromLTWH(0, 0, 200, 80)),
      const Size(200, 80),
    );
  });

  testWidgets('斜陽: 大きなブロックの背景と、選択の塗りと、選択の枠が、斜めの形', (tester) async {
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: 300,
          height: 200,
          child: Stack(
            children: [
              Builder(builder: (c) => ringBlockBackground(c, AppUiStyle.slant)),
              const RingFill(style: AppUiStyle.slant),
              const RingOutline(style: AppUiStyle.slant),
            ],
          ),
        ),
      ),
    );
    final boxes = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .where((b) => b.decoration is ShapeDecoration)
        .toList();
    expect(boxes.length, greaterThanOrEqualTo(3));
    for (final b in boxes) {
      expect((b.decoration as ShapeDecoration).shape, isA<SlantBorder>());
    }
  });

  testWidgets('斜陽: 入力欄の枠は、斜めの平行四辺形で、描いても例外が出ない', (tester) async {
    await tester.pumpWidget(
      _app(
        const SizedBox(
          width: 300,
          child: TextField(decoration: InputDecoration(labelText: '名前')),
        ),
      ),
    );
    await tester.pump();
    final dec = tester.widget<InputDecorator>(find.byType(InputDecorator));
    expect(dec, isNotNull);
    expect(tester.takeException(), isNull);
    const border = SlantInputBorder();
    final p = border.getOuterPath(const Rect.fromLTWH(0, 0, 200, 56));
    _expectSlanted(p, const Size(200, 56));
  });

  testWidgets('斜陽: 狭い箱でも、文字（横の余白16px）が斜めの辺に掛からない', (tester) async {
    // 幅 120 の箱。上の左端は10px削れるが、文字は16px内側から始まる。
    const rect = Rect.fromLTWH(0, 0, 120, 40);
    final path = const SlantBorder().getOuterPath(rect);
    const textLeftTop = Offset(kSlantMinInset, 4);
    const textRightBottom = Offset(120 - kSlantMinInset, 36);
    expect(path.contains(textLeftTop), isTrue);
    expect(path.contains(textRightBottom), isTrue);
  });
}
