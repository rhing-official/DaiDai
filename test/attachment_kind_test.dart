import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:daidai/models/image_send_quality.dart';
import 'package:daidai/providers/image_send_quality_provider.dart';
import 'package:daidai/utils/attachment_kind.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _b(List<int> v) => Uint8List.fromList(v);

void main() {
  test('拡張子で、画像・動画・ファイルに振り分ける', () {
    final empty = _b(List.filled(16, 0));
    String kind(String name, {String? mime}) =>
        classifyAttachmentKind(fileName: name, bytes: empty, mimeType: mime);
    expect(kind('a.jpg'), 'image');
    expect(kind('A.PNG'), 'image');
    expect(kind('a.heic'), 'image');
    expect(kind('a.svg'), 'image');
    expect(kind('a.mp4'), 'video');
    expect(kind('a.mov'), 'video');
    expect(kind('a.pdf'), 'file');
    expect(kind('a.txt'), 'file');
    expect(kind('a.tiff'), 'file');
    expect(kind('noext', mime: 'image/png'), 'image');
    expect(kind('a.dng', mime: 'image/x-adobe-dng'), 'file');
  });

  test('SVGの先頭を見分ける', () {
    expect(looksLikeSvgBytes(_b('<svg xmlns="x"></svg>'.codeUnits)), isTrue);
    expect(
      looksLikeSvgBytes(_b('<?xml version="1.0"?><svg></svg>'.codeUnits)),
      isTrue,
    );
    expect(looksLikeSvgBytes(_b('<html></html>'.codeUnits)), isFalse);
  });

  test('極みでなければ、設定に関わらず標準', () {
    expect(
      effectiveImageSendQuality(ImageSendQuality.original, isKiwami: false),
      ImageSendQuality.standard,
    );
    expect(
      effectiveImageSendQuality(ImageSendQuality.lossless, isKiwami: true),
      ImageSendQuality.lossless,
    );
    expect(ImageSendQuality.fromName('xx'), ImageSendQuality.standard);
    expect(ImageSendQuality.fromName('original'), ImageSendQuality.original);
  });

  test('拡張子の分類の表が、サーバーのJSONと一致する', () {
    final json =
        jsonDecode(
              File('functions/src/attachmentKinds.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    final server = {
      for (final k in json['kinds'] as List)
        (k as Map)['id'] as String: {
          for (final e in k['extensions'] as List) e as String,
        },
    };
    expect(kAttachmentKindExtensions.keys.toSet(), server.keys.toSet());
    for (final entry in server.entries) {
      expect(
        kAttachmentKindExtensions[entry.key],
        entry.value,
        reason: entry.key,
      );
    }
    expect(attachmentKindIdOf('a.PDF'), 'pdf');
    expect(attachmentKindIdOf('a.md'), 'markdown');
    expect(attachmentKindIdOf('noext'), 'other');
  });
}
