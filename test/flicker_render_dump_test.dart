import 'dart:io';
import 'dart:ui' as ui;

import 'package:daidai/theme/flicker_palette.dart';
import 'package:daidai/widgets/flicker_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_harness.dart';

/// 揺らぎのラベルを、時刻を変えて並べ、PNGへ書き出す（2026-12-13）。見た目を自分の目で確かめる道具。
/// `FLICKER_DUMP_DIR`を指定した時だけ書き出す。
void main() {
  const dir = String.fromEnvironment('FLICKER_DUMP_DIR');
  if (dir.isEmpty) return;
  testWidgets('揺らぎの欠片を時刻ごとに描いて書き出す', (tester) async {
    await loadJapaneseFont();
    const cols = 5;
    const rows = 4;
    const cell = Size(300, 150);
    const inset = 10.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Offset.zero & Size(cell.width * cols, cell.height * rows),
      Paint()..color = const Color(0xFF111111),
    );
    const textColor = Color(0xFFF2F2F5);
    final palette = FlickerPalette.fromAccent(
      const Color(0xFFC10010),
    ).fitTo(textColor);
    void label(Canvas c, String text, Offset at, double size) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: const Color(0xFFF2F2F5),
            fontSize: size,
            fontWeight: FontWeight.bold,
            fontFamily: 'NotoSansJP',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, at);
    }

    for (var i = 0; i < cols * rows; i++) {
      final t = i * 0.25;
      canvas.save();
      canvas.translate((i % cols) * cell.width, (i ~/ cols) * cell.height);
      canvas.clipRect(Offset.zero & cell);
      // 上: 一覧の行（幅260・高さ56）。下: メニューチップ（48）。欠片を先に描き、文字は、その前に描く。
      FlickerClock.instance.seconds = t;
      canvas.save();
      canvas.translate(20, 14);
      FlickerPainter(
        clock: FlickerClock.instance,
        palette: palette,
        inset: inset,
      ).paint(canvas, const Size(260 + inset * 2, 56 + inset * 2));
      canvas.restore();
      label(
        canvas,
        'ITEM  アイテム',
        const Offset(20 + inset + 16, 14 + inset + 14),
        20,
      );
      canvas.save();
      canvas.translate(20, 84);
      FlickerPainter(
        clock: FlickerClock.instance,
        palette: palette,
        inset: inset,
      ).paint(canvas, const Size(48 + inset * 2, 48 + inset * 2));
      canvas.restore();
      label(canvas, 'M', const Offset(20 + inset + 14, 84 + inset + 8), 24);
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
