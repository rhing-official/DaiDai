import 'dart:ui' as ui;

import 'package:daidai/widgets/kinari_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 紙肌のへこみ: 上と左の内側は面より暗く、下と右はそれより明るい（膨らんで見えない）。
Future<List<double>> _luma(Color base, Size size, {double depth = 1}) async {
  final recorder = ui.PictureRecorder();
  paintKinariInset(
    Canvas(recorder),
    RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
    base,
    const Offset(1.5, 2),
    depth: depth,
  );
  final w = size.width.toInt(), h = size.height.toInt();
  final image = await recorder.endRecording().toImage(w, h);
  final data = (await image.toByteData())!;
  double at(int x, int y) {
    final i = (y * w + x) * 4;
    return 0.2126 * data.getUint8(i) +
        0.7152 * data.getUint8(i + 1) +
        0.0722 * data.getUint8(i + 2);
  }

  // 上・左・中央・下・右
  return [
    at(w ~/ 2, 1),
    at(1, h ~/ 2),
    at(w ~/ 2, h ~/ 2),
    at(w ~/ 2, h - 2),
    at(w - 2, h ~/ 2),
  ];
}

void main() {
  testWidgets('同じ形のへこみは、位置が違っても、覚えた影の画像を使い回す', (tester) async {
    final canvas = Canvas(ui.PictureRecorder());
    RRect at(double x) => RRect.fromRectAndRadius(
      Rect.fromLTWH(x, x, 77, 33),
      const Radius.circular(9),
    );
    paintKinariInset(canvas, at(0), Colors.black, const Offset(1.5, 2));
    final length = kinariShadowCacheLength;
    paintKinariInset(canvas, at(40), Colors.black, const Offset(1.5, 2));
    expect(kinariShadowCacheLength, length);
  });

  const colors = {
    '紙色': Color(0xFFE6DFD0),
    'アクセント': Color(0xFFEE7800),
    '濃紺': Color(0xFF1F2A5A),
    '暗い面': Color(0xFF1E1E1E),
  };
  for (final entry in colors.entries) {
    for (final size in const [Size(120, 48), Size(18, 18)]) {
      for (final depth in const [1.0, 2.2]) {
        testWidgets('${entry.key} $size 深さ$depth', (tester) async {
          await tester.runAsync(() async {
            final [top, left, center, bottom, right] = await _luma(
              entry.value,
              size,
              depth: depth,
            );
            expect(top, lessThan(center - 3));
            expect(left, lessThan(center - 1));
            expect(bottom, greaterThan(top + 3));
            expect(bottom, greaterThan(center - 8));
            expect(right, greaterThan(left + 1));
            expect(right, greaterThan(center - 8));
          });
        });
      }
    }
  }
}
