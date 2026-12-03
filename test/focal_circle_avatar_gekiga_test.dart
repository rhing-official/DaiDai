import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/theme/gekiga/gekiga_colors.dart';
import 'package:daidai/widgets/focal_circle_avatar.dart';

void main() {
  testWidgets('劇画の枠は、角が尖った四角で、渡した色の太枠、影は無し', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: FocalCircleAvatar(
            url: null,
            fallback: Icon(Icons.person),
            foregroundColor: Colors.white,
            gekigaFrameColor: GekigaColors.onPanel,
          ),
        ),
      ),
    );
    final box = tester.widget<Container>(find.byType(Container).first);
    final decoration = box.decoration! as BoxDecoration;
    expect(decoration.shape, BoxShape.rectangle);
    expect(decoration.borderRadius, BorderRadius.zero);
    expect((decoration.border! as Border).top.color, GekigaColors.onPanel);
    expect(decoration.boxShadow, isNull);
    expect(decoration.color, GekigaColors.panel);
  });

  testWidgets('劇画で選択中の未設定アイコンは、下地と人型の色を反転する', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: FocalCircleAvatar(
            url: null,
            fallback: Icon(Icons.person),
            foregroundColor: Colors.grey,
            gekigaFrameColor: GekigaColors.panel,
            gekigaInverted: true,
          ),
        ),
      ),
    );
    final box = tester.widget<Container>(find.byType(Container).first);
    final decoration = box.decoration! as BoxDecoration;
    expect(decoration.color, GekigaColors.onPanel);
    final theme = tester.widget<IconTheme>(
      find
          .ancestor(
            of: find.byIcon(Icons.person),
            matching: find.byType(IconTheme),
          )
          .first,
    );
    expect(theme.data.color, GekigaColors.panel);
  });
}
