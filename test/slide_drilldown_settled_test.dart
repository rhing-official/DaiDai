import 'package:daidai/theme/backdrop_base.dart';
import 'package:daidai/widgets/slide_drilldown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app({required bool layered}) {
  const real = Color(0xFFAA3030);
  final theme = ThemeData(
    scaffoldBackgroundColor: layered ? real.withValues(alpha: 0) : real,
    extensions: [if (layered) const BackdropBase(real)],
  );
  return MaterialApp(
    theme: theme,
    home: Scaffold(
      body: SlideDrilldown(
        master: const Text('一覧'),
        detail: const Text('詳細'),
        detailKey: 'a',
        onBack: () {},
      ),
    ),
  );
}

void main() {
  testWidgets('背景の層が有ると、止まった後は裏の一覧を描かず、詳細の塗りが透明', (tester) async {
    await tester.pumpWidget(_app(layered: true));
    await tester.pumpAndSettle();
    expect(find.text('一覧'), findsNothing);
    expect(find.text('詳細'), findsOneWidget);
    final material = tester.widget<Material>(
      find.ancestor(of: find.text('詳細'), matching: find.byType(Material)).first,
    );
    expect(material.color, Colors.transparent);
  });

  testWidgets('背景の層が無ければ、従来どおり一覧は残り、詳細は不透明', (tester) async {
    await tester.pumpWidget(_app(layered: false));
    await tester.pumpAndSettle();
    expect(find.text('一覧'), findsOneWidget);
    final material = tester.widget<Material>(
      find.ancestor(of: find.text('詳細'), matching: find.byType(Material)).first,
    );
    expect(material.color!.a, 1);
  });
}
