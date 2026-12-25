import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// 描いた画面の文字・アイコンごとに、色と、その周りの下地の色を調べる。
class InkSample {
  InkSample(this.text, this.color, this.ground, this.rect);
  final String text;
  final Color? color;

  /// 文字の箱のすぐ外で、一番多い色。
  final Color ground;
  final Rect rect;

  @override
  String toString() =>
      '"$text" 色=${color?.toARGB32().toRadixString(16)} '
      '下地=${ground.toARGB32().toRadixString(16)} ${rect.topLeft}';
}

Future<List<InkSample>> probeInk(WidgetTester tester, GlobalKey key) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  late ByteData data;
  late int width, height;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    width = image.width;
    height = image.height;
    data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  });
  final samples = <InkSample>[];
  void visit(RenderObject o) {
    if (o is RenderParagraph && o.hasSize && !o.size.isEmpty) {
      final rect = MatrixUtils.transformRect(
        o.getTransformTo(boundary),
        Offset.zero & o.size,
      );
      final counts = <int, int>{};
      void add(double x, double y) {
        final px = x.round(), py = y.round();
        if (px < 0 || py < 0 || px >= width || py >= height) return;
        final i = (py * width + px) * 4;
        final v =
            0xFF000000 |
            (data.getUint8(i) << 16) |
            (data.getUint8(i + 1) << 8) |
            data.getUint8(i + 2);
        counts[v] = (counts[v] ?? 0) + 1;
      }

      for (var x = rect.left; x <= rect.right; x += 2) {
        add(x, rect.top - 2);
        add(x, rect.bottom + 2);
      }
      for (var y = rect.top; y <= rect.bottom; y += 2) {
        add(rect.left - 2, y);
        add(rect.right + 2, y);
      }
      final text = o.text.toPlainText();
      if (counts.isNotEmpty && text.trim().isNotEmpty) {
        final ground = counts.entries.reduce(
          (a, b) => a.value >= b.value ? a : b,
        );
        samples.add(
          InkSample(text, o.text.style?.color, Color(ground.key), rect),
        );
      }
    }
    o.visitChildrenForSemantics(visit);
  }

  visit(boundary);
  return samples;
}
