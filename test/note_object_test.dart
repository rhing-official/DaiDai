import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/models/note_object.dart';
import 'package:daidai/utils/note_export.dart';

void main() {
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
