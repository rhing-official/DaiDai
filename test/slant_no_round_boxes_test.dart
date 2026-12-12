import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 斜陽で、丸い箱が取り残されないことを、ソースの走査で確かめる（2026-12-12）。
///
/// 斜陽は、全ての箱を、メニューチップと同じ平行四辺形にする。丸い箱を直接書くと、斜陽でも丸いまま
/// 残る。丸い箱は、`lib/theme/slant/slant_surface.dart`の部品（`appBoxDecoration`・
/// `appClipRRect`・`appShape`・`appRoundShape`・`appInkShape`・`appStadium`・
/// `appOutlineInputBorder`）を通す。ここに無い丸い箱を足すと、このテストが落ちる。
///
/// 同じ入口は、劇画・版画・チョーク・紙肌の多角形（`StyleShapeScope`、2026-12-12）も通る。
/// このテストが通れば、4つのスタイルでも、直接書いた丸い箱は残らない。
///
/// 検査しない場所: `lib/theme/`（各スタイルが、自分のテーマの中で丸い箱を作る）、
/// `lib/widgets/glass/`（ガラスの描画の部品）。
void main() {
  /// 許す取り残し（ファイル名:行の内容の一部）と、その理由。
  const allowed = <String, String>{
    'lib/widgets/nav_chip.dart': '劇画は直角。角丸ゼロの`RoundedRectangleBorder`',
    'lib/features/setup/initial_setup_screen.dart': '全画面の時は直角',
    'lib/features/chat/user_profile_card_dialog.dart':
        'テーマの枠が二重になるのを避ける為の、枠の無い`RoundedRectangleBorder()`',
    'lib/features/chat/chat_screen.dart': '劇画は直角。角丸ゼロの`RoundedRectangleBorder`',
    'lib/features/note/note_pane_view.dart':
        '挿入メニューの面。斜陽は専用の枝（`SlantBorder`）を持ち、ここは斜陽以外のスタイル用',
  };

  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .where((f) => !f.path.startsWith('lib/theme/'))
      .where((f) => !f.path.startsWith('lib/widgets/glass/'));

  /// `name(`の呼び出しごとに、括弧の中（引数）を返す。
  Iterable<(int, String)> calls(String src, String name) sync* {
    final re = RegExp('(?<![\\w.\$])$name\\(');
    for (final m in re.allMatches(src)) {
      var depth = 0;
      var j = m.end - 1;
      while (j < src.length) {
        final c = src[j];
        if (c == '(') depth++;
        if (c == ')') {
          depth--;
          if (depth == 0) break;
        }
        j++;
      }
      yield (m.start, src.substring(m.end, j));
    }
  }

  /// 引数の文字列から、深さ0（その呼び出し直下）の名前付き引数の名前を集める。
  Set<String> topNames(String body) {
    final names = <String>{};
    var depth = 0;
    var start = 0;
    void take(int end) {
      final m = RegExp(r'^\s*(\w+)\s*:').firstMatch(body.substring(start, end));
      if (m != null) names.add(m.group(1)!);
    }

    for (var i = 0; i < body.length; i++) {
      final c = body[i];
      if (c == "'" || c == '"') {
        final q = c;
        i++;
        while (i < body.length && body[i] != q) {
          if (body[i] == r'\\') i++;
          i++;
        }
        continue;
      }
      if ('([{'.contains(c)) depth++;
      if (')]}'.contains(c)) depth--;
      if (c == ',' && depth == 0) {
        take(i);
        start = i + 1;
      }
    }
    take(body.length);
    return names;
  }

  int line(String src, int pos) =>
      '\n'.allMatches(src.substring(0, pos)).length + 1;

  test('丸い箱が、共有の部品を通らずに残っていない', () {
    final found = <String>[];
    for (final f in files) {
      final src = f.readAsStringSync();
      final path = f.path;
      void report(String kind, int pos) {
        if (allowed.containsKey(path) && kind == 'RoundedRectangleBorder')
          return;
        if (allowed.containsKey(path) && kind == 'ClipRRect') return;
        found.add('$path:${line(src, pos)} $kind');
      }

      for (final (pos, body) in calls(src, 'BoxDecoration')) {
        final names = topNames(body);
        if (names.contains('borderRadius') && !names.contains('shape')) {
          report('BoxDecoration(borderRadius)', pos);
        }
      }
      for (final (pos, _) in calls(src, 'ClipRRect')) {
        report('ClipRRect', pos);
      }
      for (final (pos, _) in calls(src, 'RoundedRectangleBorder')) {
        report('RoundedRectangleBorder', pos);
      }
      for (final (pos, _) in calls(src, 'StadiumBorder')) {
        report('StadiumBorder', pos);
      }
      for (final name in ['CircleBorder', 'ClipOval', 'CircleAvatar']) {
        for (final (pos, _) in calls(src, name)) {
          report(name, pos);
        }
      }
      for (final (pos, body) in calls(src, 'BoxDecoration')) {
        if (topNames(body).contains('shape') &&
            body.contains('BoxShape.circle')) {
          report('BoxDecoration(shape: circle)', pos);
        }
      }
      for (final (pos, _) in calls(src, 'OutlineInputBorder')) {
        report('OutlineInputBorder', pos);
      }
      for (final name in ['InkWell', 'InkResponse']) {
        for (final (pos, body) in calls(src, name)) {
          if (body.contains('borderRadius:') &&
              !body.contains('customBorder:')) {
            report('$name(borderRadius、customBorderなし)', pos);
          }
        }
      }
      for (final (pos, body) in calls(src, 'Material')) {
        final names = topNames(body);
        if (names.contains('borderRadius') &&
            !names.contains('shape') &&
            !body.contains('MaterialType.circle')) {
          report('Material(borderRadius)', pos);
        }
      }
    }
    expect(found, isEmpty, reason: found.join('\n'));
  });
}
