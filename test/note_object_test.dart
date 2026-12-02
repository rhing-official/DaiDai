import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/models/note_object.dart';
import 'package:daidai/utils/note_export.dart';

void main() {
  sortTests();
  test('NoteObjectのJSON読み込みと当たり判定', () {
    final o = NoteObject.fromJson('o1', {
      'kind': 'sticky',
      'x': 10,
      'y': 20,
      'w': 100,
      'h': 80,
      'text': 'メモ',
      'color': 0xFFFFF59D,
      'fontSize': 22,
      'authorId': 'u',
    });
    expect(o.isSticky, isTrue);
    expect(o.rect, const Rect.fromLTWH(10, 20, 100, 80));
    expect(o.hitTest(const Offset(50, 50)), isTrue);
    expect(o.hitTest(const Offset(5, 50)), isFalse);
    expect(o.copyWith(x: 0, y: 0).rect.topLeft, Offset.zero);
  });

  test('線が無くても付箋だけでPNGに書き出せる', () async {
    const o = NoteObject(
      objectId: 'o1',
      kind: NoteObject.kindText,
      x: 0,
      y: 0,
      w: 200,
      h: 40,
      text: 'abc',
      color: 0xFF000000,
      fontSize: 24,
      authorId: 'u',
    );
    expect(await renderStrokesToPng(const [], objects: const [o]), isNotNull);
    expect(await renderStrokesToPng(const []), isNull);
  });
}

void sortTests() {
  test('最後に触った物ほど手前（後ろ）に並ぶ', () {
    NoteObject make(String id, int created, [int? updated]) => NoteObject(
      objectId: id,
      kind: NoteObject.kindSticky,
      x: 0,
      y: 0,
      w: 10,
      h: 10,
      text: '',
      color: 0xFFFFFFFF,
      fontSize: 20,
      authorId: 'u',
      createdAt: Timestamp.fromMicrosecondsSinceEpoch(created),
      updatedAt: updated == null
          ? null
          : Timestamp.fromMicrosecondsSinceEpoch(updated),
    );
    final sorted = sortNoteObjectsForPaint([
      make('a', 1, 10),
      make('b', 2),
      make('c', 3),
    ]);
    expect([for (final o in sorted) o.objectId], ['b', 'c', 'a']);
  });
}
