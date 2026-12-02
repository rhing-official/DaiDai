import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';

/// jamの付箋・テキスト（`notes/{noteId}/objects/{objectId}`、2026-12-02追加）。
///
/// 線（[NoteStroke]）と同じ論理キャンバス（幅1000）上に置く。1件1ドキュメントで、
/// 移動・文字編集は上書き（同時に編集した時は、後から保存した方が反映される）。
class NoteObject {
  const NoteObject({
    required this.objectId,
    required this.kind,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.text,
    required this.color,
    required this.fontSize,
    required this.authorId,
    this.createdAt,
    this.updatedAt,
  });

  static const kindSticky = 'sticky';
  static const kindText = 'text';

  static const defaultStickySize = 180.0;
  static const defaultStickyFontSize = 22.0;
  static const defaultTextWidth = 320.0;
  static const defaultTextFontSize = 28.0;

  /// 文字の長さの上限（firestore.rulesと揃える）。
  static const maxTextLength = 2000;

  final String objectId;

  /// [kindSticky]（色付きの四角）か[kindText]（枠の無い文字）。
  final String kind;
  final double x;
  final double y;
  final double w;
  final double h;
  final String text;

  /// 0xAARRGGBB。付箋では地の色、テキストでは文字の色。
  final int color;
  final double fontSize;
  final String authorId;
  final Timestamp? createdAt;

  /// 最後に移動・大きさの変更・文字の編集をした時刻。大きいほど手前に描く。
  final Timestamp? updatedAt;

  bool get isSticky => kind == kindSticky;

  Rect get rect => Rect.fromLTWH(x, y, w, h);

  /// [position]（論理座標）がこの物の上に有るか。
  bool hitTest(Offset position) => rect.contains(position);

  NoteObject copyWith({
    String? objectId,
    double? x,
    double? y,
    double? w,
    double? h,
    String? text,
  }) {
    return NoteObject(
      objectId: objectId ?? this.objectId,
      kind: kind,
      x: x ?? this.x,
      y: y ?? this.y,
      w: w ?? this.w,
      h: h ?? this.h,
      text: text ?? this.text,
      color: color,
      fontSize: fontSize,
      authorId: authorId,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory NoteObject.fromJson(String objectId, Map<String, dynamic> json) {
    return NoteObject(
      objectId: objectId,
      kind: json['kind'] as String? ?? kindSticky,
      x: (json['x'] as num?)?.toDouble() ?? 0,
      y: (json['y'] as num?)?.toDouble() ?? 0,
      w: (json['w'] as num?)?.toDouble() ?? defaultStickySize,
      h: (json['h'] as num?)?.toDouble() ?? defaultStickySize,
      text: json['text'] as String? ?? '',
      color: (json['color'] as num?)?.toInt() ?? 0xFFFFF59D,
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? defaultStickyFontSize,
      authorId: json['authorId'] as String? ?? '',
      createdAt: json['createdAt'] as Timestamp?,
      updatedAt: json['updatedAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'x': x,
    'y': y,
    'w': w,
    'h': h,
    'text': text,
    'color': color,
    'fontSize': fontSize,
    'authorId': authorId,
    'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

/// 描く順（奥から手前）に並べる。最後に触った物ほど手前に来る。サーバーに反映される
/// 前（時刻がnull）の物は、今触った物なので最も手前に置く。
List<NoteObject> sortNoteObjectsForPaint(List<NoteObject> objects) {
  int key(NoteObject o) {
    final t = o.updatedAt ?? o.createdAt;
    return t?.microsecondsSinceEpoch ?? (1 << 62);
  }

  final indexed = [for (var i = 0; i < objects.length; i++) (i, objects[i])];
  indexed.sort((a, b) {
    final c = key(a.$2).compareTo(key(b.$2));
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
}
