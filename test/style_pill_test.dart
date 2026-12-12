import 'package:daidai/features/chat/talks_search_field.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/theme/app_theme.dart';
import 'package:daidai/theme/block/block_theme.dart';
import 'package:daidai/theme/chalk/chalk_theme.dart';
import 'package:daidai/theme/gekiga/gekiga_theme.dart';
import 'package:daidai/theme/glass/glass_theme.dart';
import 'package:daidai/theme/kinari/kinari_theme.dart';
import 'package:daidai/theme/slant/slant_theme.dart';
import 'package:daidai/widgets/style_choice_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedStyle extends AppUiStyleNotifier {
  _FixedStyle(this._style);
  final AppUiStyle _style;

  @override
  AppUiStyle build() => _style;
}

const _accent = Color(0xFFEE7800);

ThemeData _theme(AppUiStyle style) => switch (style) {
  AppUiStyle.flat => AppTheme.light(_accent),
  AppUiStyle.glass => GlassTheme.light(_accent),
  AppUiStyle.block => BlockTheme.light(_accent),
  AppUiStyle.gekiga => GekigaTheme.build(const Color(0xFF444444)),
  AppUiStyle.chalk => ChalkTheme.build(_accent, null),
  AppUiStyle.kinari => KinariTheme.build(_accent, null),
  AppUiStyle.slant => SlantTheme.build(_accent, null),
};

void main() {
  for (final style in AppUiStyle.values) {
    testWidgets('$style: ピルと検索欄が、崩れず押せる', (tester) async {
      var tapped = 0;
      var deleted = 0;
      var cleared = 0;
      final controller = TextEditingController(text: 'abc');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialAccentColorProvider.overrideWithValue(_accent),
            appUiStyleProvider.overrideWith(() => _FixedStyle(style)),
          ],
          child: MaterialApp(
            theme: _theme(style),
            home: Scaffold(
              body: Column(
                children: [
                  TalksSearchField(
                    controller: controller,
                    hintText: 'search',
                    onChanged: () {},
                    onClear: () => cleared++,
                  ),
                  // 絵文字の候補と同じ、横に流れる一覧の中。
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Center(
                          child: StylePill(
                            label: 'strip',
                            onTap: () => tapped++,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Wrap(
                    children: [
                      StylePill(
                        label: 'とても長い名前' * 20,
                        leading: (fg) => Icon(Icons.person, color: fg),
                        onDeleted: () => deleted++,
                      ),
                      const StylePill(label: 'off', selected: true),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('strip'));
      await tester.tap(find.byIcon(Icons.close));
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();
      expect([tapped, deleted, cleared], [1, 1, 1]);
      expect(tester.takeException(), isNull);
    });
  }
}
