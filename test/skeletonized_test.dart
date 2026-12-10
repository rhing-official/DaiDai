import 'package:daidai/features/yokocho/yokocho_skeleton.dart';
import 'package:daidai/widgets/skeletonized.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('子の文字の位置と大きさに、棒を重ね、元の文字は見せない', (tester) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Skeletonized(
            color: Colors.black,
            fallback: SizedBox(key: ValueKey('fallback')),
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text('見出し'), SizedBox(height: 30), Text('本文の行')],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(TypedSkeletonBlock), findsNWidgets(2));
    expect(find.byKey(const ValueKey('fallback')), findsNothing);
    final text = tester.getTopLeft(find.text('見出し', skipOffstage: false));
    final bar = tester.getTopLeft(find.byType(TypedSkeletonBlock).first);
    expect(bar.dx, text.dx);
    final opacity = tester.widget<Opacity>(find.byType(Opacity).first);
    expect(opacity.opacity, 0);
  });
  _emojiRowTest();
}

void _emojiRowTest() {
  testWidgets('絵文字の保存中の行も、本物の行から棒を作る', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 56,
            child: Skeletonized(
              color: Colors.black,
              child: ListTile(
                leading: Icon(Icons.image_outlined, size: 32),
                title: Text(':emoji_name:'),
                trailing: Icon(Icons.edit_outlined),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(TypedSkeletonBlock), findsNWidgets(3));
  });
}
