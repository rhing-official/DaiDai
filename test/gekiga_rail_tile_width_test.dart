import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/widgets/gekiga/gekiga_panel_box.dart';

void main() {
  testWidgets('幅いっぱいに広げた箱は、中身が違っても同じ幅になる', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 112,
              child: Column(
                children: [
                  GekigaJointedTileList(
                    seeds: const [1],
                    selectedFlags: const [false],
                    children: const [
                      SizedBox(width: double.infinity, child: Text('a')),
                    ],
                  ),
                  GekigaJointedTileList(
                    seeds: const [2],
                    selectedFlags: const [false],
                    children: const [
                      SizedBox(
                        width: double.infinity,
                        child: Text('@hatanaka'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final sizes = tester
        .widgetList(find.byType(GekigaJointedTileList))
        .map((w) => tester.getSize(find.byWidget(w)))
        .toList();
    expect(sizes[0].width, sizes[1].width);
  });
}
