import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/utils/media_cache.dart';
import 'package:daidai/theme/style_shapes.dart';
import 'package:daidai/widgets/focal_circle_avatar.dart';

/// 劇画のアイコンは、ギザギザの枠の内側を画像が埋め、下地の色の隙間が出ない（2026-12-25）。
///
/// 赤の画像・緑の枠・青の背景で描くので、黒の画素は下地の隙間だけ。
/// `GEKIGA_DUMP_DIR`を指定すると、PNGも書き出す。
void main() {
  const dumpDir = String.fromEnvironment('GEKIGA_DUMP_DIR');
  const red = Color(0xFFFF0000);
  const green = Color(0xFF00FF00);

  for (final radius in [16.0, 20.0, 28.0]) {
    testWidgets('枠の内側に下地の隙間が無い（半径$radius）', (tester) async {
      const url = 'https://example.invalid/red.png';
      // ネットワークの代わりに、同じキーへ赤の画像を入れておく。
      final image = await tester.runAsync(() {
        final recorder = ui.PictureRecorder();
        Canvas(recorder).drawColor(red, BlendMode.src);
        return recorder.endRecording().toImage(8, 8);
      });
      PaintingBinding.instance.imageCache.putIfAbsent(
        cachedNetworkImage(url),
        () => OneFrameImageStreamCompleter(
          SynchronousFuture(ImageInfo(image: image!)),
        ),
      );

      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: StyleShapeScope(
            kind: StyleShapeKind.jagged,
            child: Center(
              child: RepaintBoundary(
                key: key,
                child: ColoredBox(
                  color: Colors.blue,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: FocalCircleAvatar(
                      url: url,
                      fallback: const Icon(Icons.person),
                      foregroundColor: Colors.white,
                      gekigaFrameColor: green,
                      radius: radius,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final shot = await boundary.toImage(pixelRatio: 4);
        if (dumpDir.isNotEmpty) {
          final png = await shot.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '$dumpDir/avatar_${radius.round()}.png',
          ).writeAsBytes(png!.buffer.asUint8List());
        }
        final raw = (await shot.toByteData())!;
        var black = 0;
        var redCount = 0;
        for (var i = 0; i < raw.lengthInBytes; i += 4) {
          final r = raw.getUint8(i);
          final g = raw.getUint8(i + 1);
          final b = raw.getUint8(i + 2);
          if (r < 60 && g < 60 && b < 60) black++;
          if (r > 200 && g < 60 && b < 60) redCount++;
        }
        expect(black, 0, reason: '枠の内側に下地の黒が見えている');
        // 画像が実際に描かれている事も確かめる（何も描かなければ黒は0になる）。
        expect(redCount, greaterThan((radius * radius * 4 * 16 * 0.5).round()));
      });
    });
  }
}
