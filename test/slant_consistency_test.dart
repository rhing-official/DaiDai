import 'dart:io';

import 'package:daidai/features/setup/taste_quiz.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/theme/popup_surface_colors.dart';
import 'package:daidai/widgets/style_preview_scope.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:daidai/theme/slant/slant_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 斜陽が、他のスタイルと食い違う実装を持たないことを確かめる（2026-12-12）。
void main() {
  Widget app(ThemeData theme, Widget Function(BuildContext) build) =>
      MaterialApp(
        theme: theme,
        home: Builder(builder: (context) => Scaffold(body: build(context))),
      );

  testWidgets('斜陽は影を出さない。他のスタイルは、渡した値のまま', (tester) async {
    late double slant;
    late double plain;
    await tester.pumpWidget(
      app(SlantTheme.build(const Color(0xFFD80000), null), (context) {
        slant = appElevation(context, 8);
        return const SizedBox();
      }),
    );
    await tester.pumpWidget(
      app(ThemeData(), (context) {
        plain = appElevation(context, 8);
        return const SizedBox();
      }),
    );
    // テーマの切り替えは、補間される。補間が終わってから読む。
    await tester.pumpAndSettle();
    expect(slant, 0);
    expect(plain, 8);
  });

  testWidgets('斜陽のポップアップの面は、テーマの面の色の平行四辺形', (tester) async {
    late Decoration d;
    late Color surface;
    await tester.pumpWidget(
      app(SlantTheme.build(const Color(0xFFD80000), null), (context) {
        surface = Theme.of(context).colorScheme.surface;
        d = popupCardDecoration(context, Brightness.dark, AppUiStyle.slant);
        return const SizedBox();
      }),
    );
    expect(d, isA<ShapeDecoration>());
    final shape = d as ShapeDecoration;
    expect(shape.color, surface);
    expect(shape.shape, isA<SlantBorder>());
  });

  test('斜陽は明るさが固定なので、初期設定のクイズで明るさを聞かない', () {
    expect(tasteStyleFixesBrightness(AppUiStyle.slant), isTrue);
    expect(TasteFeel.values.map((f) => f.style), contains(AppUiStyle.slant));
  });

  test('紙肌だけが影を消す形（isKinariTheme ? 0）が、lib に残っていない', () {
    final found = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.startsWith('lib/theme/')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (RegExp(r'isKinariTheme\(context\)\s*\?\s*0\b').hasMatch(lines[i])) {
          found.add('${f.path}:${i + 1}');
        }
      }
    }
    expect(found, isEmpty, reason: '斜陽にも影が出る。appElevationを使う: $found');
  });

  testWidgets('斜陽: 入力欄の枠は、渡された色によらず、白い縁になる', (tester) async {
    late InputBorder border;
    await tester.pumpWidget(
      app(SlantTheme.build(const Color(0xFFD80000), null), (context) {
        border = appOutlineInputBorder(
          context,
          borderSide: const BorderSide(color: Color(0xFFD80000), width: 1),
        );
        return const SizedBox();
      }),
    );
    expect(border, isA<SlantInputBorder>());
    expect(border.borderSide.color, SlantColors.edge);
    expect(border.borderSide.width, 1.5);
  });

  testWidgets('スタイル一覧の行は、今のスタイルが斜陽でも、その行のスタイルで描く', (tester) async {
    late bool slantRow;
    late bool blockRow;
    await tester.pumpWidget(
      ProviderScope(
        child: app(SlantTheme.build(const Color(0xFFD80000), null), (context) {
          return Column(
            children: [
              StylePreviewScope(
                style: AppUiStyle.slant,
                child: Builder(
                  builder: (c) {
                    slantRow = isSlantTheme(c);
                    return const SizedBox();
                  },
                ),
              ),
              StylePreviewScope(
                style: AppUiStyle.block,
                child: Builder(
                  builder: (c) {
                    blockRow = isSlantTheme(c);
                    return const SizedBox();
                  },
                ),
              ),
            ],
          );
        }),
      ),
    );
    expect(slantRow, isTrue);
    expect(blockRow, isFalse, reason: '版画の行は、斜陽の形にならない');
  });

  test('斜陽の箱の縁に、アクセントカラーを渡す `line:` が lib に無い', () {
    final found = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.startsWith('lib/theme/')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (RegExp(
          r'line:\s*\w*[cC]olorScheme\.primary|line:\s*scheme\.primary|line:\s*Theme\.of\(context\)\.colorScheme\.primary',
        ).hasMatch(lines[i])) {
          found.add('${f.path}:${i + 1}');
        }
      }
    }
    expect(found, isEmpty, reason: '斜陽の縁は白。アクセントは塗りだけ: $found');
  });
}
