import 'dart:math' as math;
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

  // 2026-12-09: 幅が動く検索欄は、影の画像を1枚だけ作って中央を引き伸ばす。
  Future<List<int>> pixels(Size size, {required bool stretchX}) async {
    final recorder = ui.PictureRecorder();
    paintKinariInset(
      Canvas(recorder),
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24)),
      const Color(0xFFE6DFD0),
      const Offset(1.5, 2),
      stretchX: stretchX,
    );
    final image = await recorder.endRecording().toImage(
      size.width.toInt(),
      size.height.toInt(),
    );
    return (await image.toByteData())!.buffer.asUint8List();
  }

  testWidgets('引き伸ばした影は、幅ごとに作った影と同じ見た目になる', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      for (final width in const [220.0, 517.0]) {
        final size = Size(width, 48);
        final plain = await pixels(size, stretchX: false);
        final stretched = await pixels(size, stretchX: true);
        var worst = 0;
        for (var i = 0; i < plain.length; i++) {
          worst = math.max(worst, (plain[i] - stretched[i]).abs());
        }
        expect(worst, lessThanOrEqualTo(3), reason: '幅$width');
      }
    });
  });

  testWidgets('引き伸ばす指定なら、幅が変わっても影の画像は増えない', (tester) async {
    final canvas = Canvas(ui.PictureRecorder());
    void paint(double width) => paintKinariInset(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, width, 51),
        const Radius.circular(24),
      ),
      const Color(0xFFE6DFD0),
      const Offset(1.5, 2),
      stretchX: true,
    );
    paint(200);
    final length = kinariShadowCacheLength;
    for (var w = 201.0; w < 600; w += 13.7) {
      paint(w);
    }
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
