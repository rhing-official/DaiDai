// 絵文字カタログの生成スクリプト（2026-12-02）。
//
// 使い方（入力は、ダウンロードして専用ディレクトリへ置いたもの）:
//   dart run tool/gen_emoji_data.dart <入力ディレクトリ> <Twemojiのassets/svg>
//
// 入力ディレクトリに置くもの:
//   emoji-test.txt（https://unicode.org/Public/emoji/latest/emoji-test.txt）
//   annotations-{ja,en,fr}.json・annotationsDerived-{ja,en,fr}.json
//     （unicode-org/cldr-json の cldr-annotations-full / cldr-annotations-derived-full）
//
// 出力: lib/models/emoji_catalog.g.dart と、足りないSVGの一覧（標準エラー）。
// Twemojiの`<assets/svg>`から、使うSVGを assets/twemoji/ へ写す。
import 'dart:convert';
import 'dart:io';

const _langs = ['ja', 'en', 'fr'];

/// Unicodeのグループ名→（ピッカーの）グループ番号。Componentは出さない。
const _groupIndex = {
  'Smileys & Emotion': 0,
  'People & Body': 1,
  'Animals & Nature': 2,
  'Food & Drink': 3,
  'Travel & Places': 4,
  'Activities': 5,
  'Objects': 6,
  'Symbols': 7,
  'Flags': 8,
};

bool _isTone(int c) => c >= 0x1F3FB && c <= 0x1F3FF;

String _hex(List<int> cps) => cps.map((c) => c.toRadixString(16)).join('-');

String _str(List<int> cps) => String.fromCharCodes(cps);

String _stripFe0f(String s) => s.replaceAll('️', '');

class _Entry {
  _Entry(this.cps, this.name, this.group);
  final List<int> cps;
  final String name;
  final int group;
  // 肌色（1〜5）→ コードポイント列。全ての人が同じ肌色のものだけ。
  final Map<int, List<int>> tones = {};
}

Map<String, Map<String, List<String>>> _loadAnnotations(
  String dir,
  String lang,
) {
  final out = <String, Map<String, List<String>>>{};
  for (final f in [
    ('annotations', 'annotations'),
    ('annotationsDerived', 'annotationsDerived'),
  ]) {
    final data =
        jsonDecode(File('$dir/${f.$1}-$lang.json').readAsStringSync())
            as Map<String, dynamic>;
    final ann =
        (data[f.$2] as Map<String, dynamic>)['annotations']
            as Map<String, dynamic>;
    ann.forEach((k, v) {
      final m = v as Map<String, dynamic>;
      out[_stripFe0f(k)] = {
        'default': [for (final s in (m['default'] as List? ?? [])) '$s'],
        'tts': [for (final s in (m['tts'] as List? ?? [])) '$s'],
      };
    });
  }
  return out;
}

String _slug(String name) {
  var s = name.toLowerCase();
  s = s.replaceAll(RegExp(r'[^a-z0-9]+'), '_');
  s = s.replaceAll(RegExp(r'^_+|_+$'), '');
  return s;
}

String _q(String s) =>
    "'${s.replaceAll(r'\', r'\\').replaceAll("'", r"\'").replaceAll(r'$', r'\$')}'";

void main(List<String> args) {
  if (args.length < 2) {
    stderr.writeln('usage: gen_emoji_data.dart <入力dir> <twemoji assets/svg>');
    exit(64);
  }
  final dir = args[0];
  final svgDir = args[1];

  // 1. emoji-test.txt
  final bases = <String, _Entry>{}; // key = コードポイント列（肌色なし）
  final order = <String>[];
  final toneLines = <(List<int>, String)>[];
  var group = -1;
  for (final line in File('$dir/emoji-test.txt').readAsLinesSync()) {
    if (line.startsWith('# group:')) {
      group = _groupIndex[line.substring(8).trim()] ?? -1;
      continue;
    }
    if (line.startsWith('#') || line.trim().isEmpty) continue;
    final parts = line.split(';');
    if (parts.length < 2) continue;
    final rest = parts[1];
    if (!rest.trim().startsWith('fully-qualified')) continue;
    if (group < 0) continue;
    final cps = [
      for (final h in parts[0].trim().split(RegExp(r'\s+')))
        int.parse(h, radix: 16),
    ];
    // 「# 😀 E1.0 grinning face」から名前だけ取り出す。
    final comment = rest.substring(rest.indexOf('#') + 1).trim();
    final name = comment.split(RegExp(r'\s+')).skip(2).join(' ');
    if (cps.any(_isTone)) {
      toneLines.add((cps, name));
      continue;
    }
    final key = _hex(cps);
    bases[key] = _Entry(cps, name, group);
    order.add(key);
  }
  // 肌色違いを、基底へ束ねる（全員が同じ肌色のものだけ）。
  var skippedTone = 0;
  for (final (cps, _) in toneLines) {
    final tones = {
      for (final c in cps)
        if (_isTone(c)) c,
    };
    final stripped = [
      for (final c in cps)
        if (!_isTone(c)) c,
    ];
    final base = bases[_hex(stripped)] ?? bases[_hex([...stripped, 0xFE0F])];
    final withFe0f = bases.values.where(
      (e) => _stripFe0f(_str(e.cps)) == _stripFe0f(_str(stripped)),
    );
    final target = base ?? (withFe0f.isEmpty ? null : withFe0f.first);
    if (target == null || tones.length != 1) {
      skippedTone++;
      continue;
    }
    target.tones[tones.first - 0x1F3FA] = cps;
  }

  // 2. Twemojiの画像を引く。ファイル名は小文字で、FE0Fは（ZWJ列以外）落とす。
  final svgNames = {
    for (final f in Directory(svgDir).listSync())
      if (f.path.endsWith('.svg'))
        f.uri.pathSegments.last.replaceAll('.svg', ''),
  };
  String? fileFor(List<int> cps) {
    final full = _hex(cps);
    final noFe = _hex([
      for (final c in cps)
        if (c != 0xFE0F) c,
    ]);
    for (final c in [noFe, full]) {
      if (svgNames.contains(c)) return c;
    }
    return null;
  }

  // 3. 注釈
  final ann = {for (final l in _langs) l: _loadAnnotations(dir, l)};

  final missing = <String>[];
  final used = <String>{};
  final codeNames = <String>{};
  final sb = StringBuffer()
    ..writeln('// 生成物。直接は編集しない（2026-12-02）。')
    ..writeln(
      '// 再生成: dart run tool/gen_emoji_data.dart <入力dir> <twemoji assets/svg>',
    )
    ..writeln('// ignore_for_file: lines_longer_than_80_chars')
    ..writeln()
    ..writeln("import 'emoji_catalog.dart';")
    ..writeln()
    ..writeln('const kEmojiCatalog = <CatalogEmoji>[');
  final perGroup = List.filled(9, 0);
  for (final key in order) {
    final e = bases[key]!;
    final file = fileFor(e.cps);
    if (file == null) {
      missing.add('$key ${e.name}');
      continue;
    }
    used.add(file);
    final s = _stripFe0f(_str(e.cps));
    final names = <String>[];
    final kws = <String>[];
    for (final l in _langs) {
      final a = ann[l]![s];
      final tts = a == null || a['tts']!.isEmpty ? '' : a['tts']!.first;
      names.add(tts);
      final list = [
        for (final k in a?['default'] ?? <String>[])
          if (k != tts) k,
      ];
      kws.add(list.join('|'));
    }
    // 英語の名前が無い時は、emoji-test.txtの名前を使う。
    if (names[1].isEmpty) names[1] = e.name;
    final toneFiles = <String>[];
    for (var t = 1; t <= 5; t++) {
      final tc = e.tones[t];
      final tf = tc == null ? null : fileFor(tc);
      if (tf == null) {
        toneFiles.clear();
        break;
      }
      toneFiles.add(tf);
    }
    // 肌色違いの名前は`<コード>_tone1`〜`_tone5`なので、32文字に収まるよう、コードを短くする。
    final maxCode = toneFiles.isEmpty ? 32 : 26;
    var code = _slug(e.name);
    if (code.length > maxCode) {
      code = code.substring(0, maxCode).replaceAll(RegExp(r'_+$'), '');
    }
    if (code.length < 2) code = 'emoji';
    if (!codeNames.add(code)) {
      // 切り詰めて重複したら、末尾に連番を付ける（長い名前は、略した名前になる）。
      var n = 2;
      String candidate;
      do {
        final suffix = '_$n';
        final head = code.length + suffix.length > maxCode
            ? code.substring(0, maxCode - suffix.length)
            : code;
        candidate = '$head$suffix';
        n++;
      } while (!codeNames.add(candidate));
      code = candidate;
    }
    used.addAll(toneFiles);
    perGroup[e.group]++;
    sb.writeln(
      '  CatalogEmoji(${_q(file)}, ${e.group}, ${_q(code)}, ${_q(names[0])}, ${_q(names[1])}, ${_q(names[2])}, ${_q(kws[0])}, ${_q(kws[1])}, ${_q(kws[2])}, ${toneFiles.isEmpty ? 'null' : _q(toneFiles.join(','))}),',
    );
  }
  sb.writeln('];');
  File('lib/models/emoji_catalog.g.dart').writeAsStringSync(sb.toString());

  // 4. 使うSVGと、既存の172種を assets/twemoji/ へ写す。
  Directory('assets/twemoji').createSync(recursive: true);
  for (final f in used) {
    File('$svgDir/$f.svg').copySync('assets/twemoji/$f.svg');
  }

  stdout.writeln('基底の絵文字: ${used.length} 画像 / グループ別: $perGroup');
  stdout.writeln('肌色を束ねられなかった行: $skippedTone');
  stderr.writeln('画像が無く外した絵文字: ${missing.length}');
  for (final m in missing.take(40)) {
    stderr.writeln('  $m');
  }
}
