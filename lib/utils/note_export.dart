import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/painting.dart';

import '../models/note_object.dart';
import '../models/note_stroke.dart';

/// 線の`Path`。線は作った後に変わらない為、一度だけ作って使い回す（拡縮の度に
/// 全ての点から作り直すと、縮小した時にカクつく、2026-12-02）。
final _strokePathCache = Expando<Path>();

/// 線[stroke]を[canvas]へ描く（キャンバス表示とPNG書き出しで共有）。
void paintNoteStroke(Canvas canvas, NoteStroke stroke) {
  final paint = Paint()
    ..color = Color(stroke.color)
    ..strokeWidth = stroke.width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;
  if (stroke.pointCount == 1) {
    canvas.drawCircle(
      stroke.pointAt(0),
      stroke.width / 2,
      paint..style = PaintingStyle.fill,
    );
    return;
  }
  var path = _strokePathCache[stroke];
  if (path == null) {
    path = Path()..moveTo(stroke.points[0], stroke.points[1]);
    for (var i = 1; i < stroke.pointCount; i++) {
      path.lineTo(stroke.points[i * 2], stroke.points[i * 2 + 1]);
    }
    _strokePathCache[stroke] = path;
  }
  canvas.drawPath(path, paint);
}

const _stickyPadding = 12.0;
const _stickyTextColor = Color(0xFF222222);

/// 付箋・テキストの文字の配置。文字の配置（折り返し）は、拡縮では変わらない為、
/// 内容が同じ間は使い回す。描く度に作って配置し直すと、拡縮でカクつく（2026-12-02）。
final _objectTextCache = <String, TextPainter>{};
const _objectTextCacheLimit = 300;

TextPainter _objectTextPainter(
  NoteObject o,
  double maxWidth,
  String? fontFamily,
) {
  final key =
      '${o.isSticky ? 's' : o.color}|${o.fontSize}|$maxWidth|$fontFamily|${o.text}';
  final cached = _objectTextCache[key];
  if (cached != null) return cached;
  if (_objectTextCache.length >= _objectTextCacheLimit) {
    for (final p in _objectTextCache.values) {
      p.dispose();
    }
    _objectTextCache.clear();
  }
  return _objectTextCache[key] = _buildObjectTextPainter(
    o,
    maxWidth,
    fontFamily,
  );
}

TextPainter _buildObjectTextPainter(
  NoteObject o,
  double maxWidth,
  String? fontFamily,
) {
  return TextPainter(
    text: TextSpan(
      text: o.text,
      style: TextStyle(
        // アプリの設定フォントを使う。指定が無いと日本語を持たない既定のフォントで描き、
        // 開いた直後に字が□になる。
        fontFamily: fontFamily,
        color: o.isSticky ? _stickyTextColor : Color(o.color),
        fontSize: o.fontSize,
        height: 1.35,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxWidth);
}

/// テキスト（枠の無い文字）の高さ。幅[width]で折り返した時の文字の高さ。
double measureNoteTextHeight(
  String text,
  double width,
  double fontSize, {
  String? fontFamily,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text.isEmpty ? ' ' : text,
      style: TextStyle(
        fontFamily: fontFamily,
        fontSize: fontSize,
        height: 1.35,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: width);
  final h = painter.height;
  painter.dispose();
  return h;
}

/// 文字が収まるのに必要な高さ。付箋は上下の余白込み。付箋は、これより低くしない
/// （文字が縦に収まらなくなったら、スクロールせず高さを伸ばす為）。
double noteObjectContentHeight(NoteObject o, {String? fontFamily}) {
  final inner = o.isSticky ? o.w - _stickyPadding * 2 : o.w;
  final h = measureNoteTextHeight(
    o.text,
    inner,
    o.fontSize,
    fontFamily: fontFamily,
  );
  return o.isSticky ? h + _stickyPadding * 2 : h;
}

/// 付箋・テキスト[o]を[canvas]へ描く（キャンバス表示とPNG書き出しで共有）。
void paintNoteObject(Canvas canvas, NoteObject o, {String? fontFamily}) {
  final rect = o.rect;
  if (o.isSticky) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    canvas.drawRRect(rrect, Paint()..color = Color(o.color));
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = const Color(0x26000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.save();
    canvas.clipRect(rect);
    final painter = _objectTextPainter(o, o.w - _stickyPadding * 2, fontFamily);
    painter.paint(
      canvas,
      rect.topLeft + const Offset(_stickyPadding, _stickyPadding),
    );
    canvas.restore();
  } else {
    final painter = _objectTextPainter(o, o.w, fontFamily);
    painter.paint(canvas, rect.topLeft);
  }
}

/// 全ての線・付箋・テキストを白背景・外接矩形＋余白でPNGにする。何も無ければnull。
Future<Uint8List?> renderStrokesToPng(
  List<NoteStroke> strokes, {
  List<NoteObject> objects = const [],
  String? fontFamily,
  double margin = 40,
  double pixelRatio = 2,
}) async {
  final drawable = strokes.where((s) => s.pointCount > 0).toList();
  if (drawable.isEmpty && objects.isEmpty) return null;
  Rect? bounds;
  for (final s in drawable) {
    bounds = bounds == null ? s.bounds : bounds.expandToInclude(s.bounds);
  }
  for (final o in objects) {
    bounds = bounds == null ? o.rect : bounds.expandToInclude(o.rect);
  }
  bounds = bounds!;
  bounds = bounds.inflate(margin);
  // 極端に大きな画像でメモリを使い切らないよう、一辺の上限を決めて縮小する。
  const maxSide = 8000.0;
  final ratio = [
    pixelRatio,
    maxSide / bounds.width,
    maxSide / bounds.height,
  ].reduce((a, b) => a < b ? a : b);
  final width = (bounds.width * ratio).ceil();
  final height = (bounds.height * ratio).ceil();

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = const Color(0xFFFFFFFF),
  );
  canvas.scale(ratio);
  canvas.translate(-bounds.left, -bounds.top);
  for (final o in objects) {
    paintNoteObject(canvas, o, fontFamily: fontFamily);
  }
  for (final s in drawable) {
    paintNoteStroke(canvas, s);
  }
  final image = await recorder.endRecording().toImage(width, height);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

/// ファイル名に使えない文字を置換し、空なら[fallback]にする。
String sanitizeFileName(String name, String fallback) {
  final cleaned = name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_').trim();
  return cleaned.isEmpty ? fallback : cleaned;
}

/// 端末へ保存する（Web=ダウンロード、デスクトップ=保存ダイアログ、
/// モバイル=共有シート/保存先選択。`file_picker`の`saveFile`が各プラット
/// フォームを吸収する）。キャンセルされたらfalse。
Future<bool> saveNoteFile({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
}) async {
  final result = await FilePicker.saveFile(
    fileName: fileName,
    bytes: bytes,
    mimeType: mimeType,
  );
  return result != null;
}
