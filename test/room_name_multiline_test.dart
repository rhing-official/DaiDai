import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/widgets/gekiga/gekiga_panel_box.dart';

Widget _name(String s) =>
    Text(s, maxLines: 3, overflow: TextOverflow.ellipsis);

void main() {
  testWidgets('劇画の箱でも、長い寄合名は複数行になり、あふれない', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 160,
              child: GekigaJointedTileList(
                seeds: const [1],
                selectedFlags: const [false],
                children: [
                  GekigaTileContent(
                    selected: false,
                    title: _name('とても長い寄合の名前です。三行を超えるくらい長い名前をつけた場合の確認です'),
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final h = tester.getSize(find.byType(GekigaTileContent)).height;
    expect(h, greaterThan(60));
  });

  testWidgets('ListTileでも、長い名前は複数行になる', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 160,
            child: ListTile(
              title: _name('とても長い寄合の名前です。三行を超えるくらい長い名前をつけた場合の確認です'),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(ListTile)).height, greaterThan(72));
  });
}
