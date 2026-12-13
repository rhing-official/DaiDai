import 'dart:io';
import 'dart:ui' as ui;

import 'package:daidai/theme/flicker_palette.dart';
import 'package:daidai/widgets/flicker_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 揺らぎのラベルを、時刻を変えて並べ、PNGへ書き出す（2026-12-13）。見た目を自分の目で確かめる道具。
/// `FLICKER_DUMP_DIR`を指定した時だけ書き出す。
void main() {
  const dir = String.fromEnvironment('FLICKER_DUMP_DIR');
  if (dir.isEmpty) return;
  testWidgets('揺らぎのラベルを時刻ごとに描いて書き出す', (tester) async {
    const cols = 5;
    const rows = 4;
    const cell = Size(300, 130);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Offset.zero & Size(cell.width * cols, cell.height * rows),
      Paint()..color = const Color(0xFFF2F2F5),
    );
    final palette = FlickerPalette.fromAccent(const Color(0xFFC10010));
    for (var i = 0; i < cols * rows; i++) {
      final t = i * 0.25;
      canvas.save();
      canvas.translate((i % cols) * cell.width, (i ~/ cols) * cell.height);
      canvas.clipRect(Offset.zero & cell);
      canvas.translate(50, 30);
      final painter = FlickerPainter(
        clock: FlickerClock.instance,
        palette: palette,
        inset: 40,
      );
      FlickerClock.instance.seconds = t;
      painter.paint(canvas, const Size(160 + 80, 40 + 80));
      canvas.restore();
    }
    final picture = recorder.endRecording();
    await tester.runAsync(() async {
      final image = await picture.toImage(
        (cell.width * cols).toInt(),
        (cell.height * rows).toInt(),
      );
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$dir/flicker.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  });
}
