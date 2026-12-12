import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/theme/slant/slant_surface.dart';
import 'package:daidai/theme/style_shape_theme.dart';
import 'package:daidai/theme/style_shapes.dart';

/// 劇画・版画・チョーク・紙肌の、独特の形（2026-12-12）。
void main() {
  test('形の種類は、4つのスタイルだけが持つ', () {
    expect(styleShapeKindOf(AppUiStyle.gekiga), StyleShapeKind.jagged);
    // 版画・チョーク・紙肌は、多角形をやめて、各スタイル既存のデザインを使う（2026-12-12）。
    expect(styleShapeKindOf(AppUiStyle.block), isNull);
    expect(styleShapeKindOf(AppUiStyle.chalk), isNull);
    expect(styleShapeKindOf(AppUiStyle.kinari), isNull);
    expect(styleShapeKindOf(AppUiStyle.flat), isNull);
    expect(styleShapeKindOf(AppUiStyle.glass), isNull);
    expect(styleShapeKindOf(AppUiStyle.slant), isNull);
  });

  for (final kind in StyleShapeKind.values) {
    for (final (name, rect, circle, radius) in [
      ('箱', const Rect.fromLTWH(0, 0, 120, 40), false, 8.0),
      ('丸薬', const Rect.fromLTWH(0, 0, 52, 30), false, 15.0),
      ('円', const Rect.fromLTWH(0, 0, 22, 22), true, 11.0),
    ]) {
      test('${kind.name}の$nameは、同じ寸法なら同じ形で、枠の近くに収まる', () {
        final a = styleShapeVertices(
          kind,
          rect,
          circle: circle,
          radius: radius,
        );
        final b = styleShapeVertices(
          kind,
          rect,
          circle: circle,
          radius: radius,
        );
        expect(a, b);
        expect(a.length, greaterThanOrEqualTo(4));
        final bounds = rect.inflate(3);
        for (final p in a) {
          expect(bounds.contains(p), isTrue, reason: '$p');
        }
      });
    }
  }

  test('紙肌の円は八角形、版画の円は菱形', () {
    const r = Rect.fromLTWH(0, 0, 22, 22);
    expect(
      styleShapeVertices(
        StyleShapeKind.kinari,
        r,
        circle: true,
        radius: 11,
      ).length,
      8,
    );
    expect(
      styleShapeVertices(
        StyleShapeKind.block,
        r,
        circle: true,
        radius: 11,
      ).length,
      4,
    );
  });

  test('テーマの形は、4つのスタイルで多角形になり、フラットでは変わらない', () {
    final base = ThemeData();
    final flat = applyStyleShapes(base, null);
    expect(identical(flat, base), isTrue);
    for (final kind in StyleShapeKind.values) {
      final t = applyStyleShapes(base, kind);
      expect(t.cardTheme.shape, isA<PolygonBorder>());
      expect(t.dialogTheme.shape, isA<PolygonBorder>());
      expect(t.chipTheme.shape, isA<PolygonBorder>());
      final filled = t.filledButtonTheme.style!.shape!.resolve({});
      expect(filled, isA<PolygonBorder>());
    }
  });

  testWidgets('共有の入口は、形の範囲の中で多角形を返し、止め口の中では丸のまま', (tester) async {
    late ShapeBorder inside;
    late ShapeBorder opted;
    late InputBorder input;
    await tester.pumpWidget(
      MaterialApp(
        home: StyleShapeScope(
          kind: StyleShapeKind.kinari,
          child: Builder(
            builder: (context) {
              inside = appRoundShape(context, BorderRadius.circular(8));
              input = appOutlineInputBorder(context);
              return ShapeOptOut(
                child: Builder(
                  builder: (c) {
                    opted = appRoundShape(c, BorderRadius.circular(8));
                    return const SizedBox();
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
    expect(inside, isA<PolygonBorder>());
    expect(input, isA<PolygonInputBorder>());
    expect(opted, isA<RoundedRectangleBorder>());
  });
}
