import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 詳細ページの一覧に付けた`PageStorageKey`で、別のページへ移って戻っても、スクロール位置が
/// 保たれる（設定・身だしなみの詳細ページが使う仕組みそのもの）。
void main() {
  testWidgets('PageStorageKeyの一覧は、別のページへ移って戻ってもスクロール位置が残る', (tester) async {
    var page = 0;
    late StateSetter set;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              set = setState;
              return page == 0
                  ? ListView(
                      key: const PageStorageKey<String>('settings-account'),
                      children: [
                        for (var i = 0; i < 80; i++)
                          SizedBox(height: 50, child: Text('行$i')),
                      ],
                    )
                  : const Text('別のページ');
            },
          ),
        ),
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pump();
    final before = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position
        .pixels;
    expect(before, greaterThan(300));
    set(() => page = 1);
    await tester.pump();
    set(() => page = 0);
    await tester.pump();
    expect(
      tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels,
      before,
    );
  });
}
