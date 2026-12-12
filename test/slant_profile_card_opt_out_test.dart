import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:daidai/models/group_profile_card.dart';
import 'package:daidai/theme/slant/slant_theme.dart';
import 'package:daidai/widgets/group_profile_card_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

// プロフィールカードとドラッグボタンは、斜陽の形の対象外（2026-12-12、ユーザー指示）。
// 斜陽でも、元の丸角のまま描かれることを、画素で測る。

Widget _app(Widget child, {Key? key}) => MaterialApp(
  theme: SlantTheme.build(const Color(0xFFD80000), null),
  home: Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: RepaintBoundary(key: key, child: child),
    ),
  ),
);

Future<int> _alphaAt(WidgetTester tester, GlobalKey key, int x, int y) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  late ui.Image image;
  await tester.runAsync(() async {
    image = await boundary.toImage();
  });
  late ByteData data;
  await tester.runAsync(() async {
    data = (await image.toByteData())!;
  });
  return data.getUint8((y * image.width + x) * 4 + 3);
}

void main() {
  testWidgets('寄合のカードは、斜陽でも丸角のまま（左下の隅が削れる）', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      _app(
        const GroupProfileCardView(card: GroupProfileCard(name: 'a')),
        key: key,
      ),
    );
    // 左下の隅（1, 高さ-2）。平行四辺形なら塗られる。丸角なら、塗られない。
    expect(await _alphaAt(tester, key, 1, 347), 0);
    // 中央は塗られる。
    expect(await _alphaAt(tester, key, 140, 175), isNot(0));
  });

  testWidgets('対照: 止め口の無い斜陽の箱は、左下の隅が塗られる', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => appClipRRect(
            context,
            borderRadius: BorderRadius.circular(16),
            child: const SizedBox(
              width: 280,
              height: 350,
              child: ColoredBox(color: Color(0xFFFF0000)),
            ),
          ),
        ),
        key: key,
      ),
    );
    expect(await _alphaAt(tester, key, 1, 347), isNot(0));
  });

  testWidgets('止め口の中では、斜陽の判定が偽になる', (tester) async {
    late bool inside;
    late bool outside;
    await tester.pumpWidget(
      MaterialApp(
        theme: SlantTheme.build(const Color(0xFFD80000), null),
        home: Builder(
          builder: (context) {
            outside = isSlantTheme(context);
            return ShapeOptOut(
              child: Builder(
                builder: (inner) {
                  inside = isSlantTheme(inner);
                  return const SizedBox();
                },
              ),
            );
          },
        ),
      ),
    );
    expect(outside, isTrue);
    expect(inside, isFalse);
  });
}
