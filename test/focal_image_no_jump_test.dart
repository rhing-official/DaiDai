import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daidai/models/profile_card.dart';
import 'package:daidai/widgets/focal_image.dart';

/// 焦点を調整した広場のアイコンが、一覧の行の作り直し（選択の切り替え）のたびに、一瞬だけ
/// 違う位置に出て跳ねた不具合（2026-12-02）の再発防止。
const _url = 'http://localhost/icon.png';
const _focal = ImageFocal(dx: 0, dy: -1);
const _imageSize = Size(100, 200);

Widget _host(Key key) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(
    child: SizedBox(
      width: 40,
      height: 40,
      child: FocalImage(key: key, url: _url, focal: _focal),
    ),
  ),
);

void main() {
  setUp(debugClearFocalImageSizes);

  testWidgets('大きさが分かるまでは、仮の位置（中央のcover）で描かない', (tester) async {
    await tester.pumpWidget(_host(const ValueKey('a')));
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('作り直した最初のフレームから、焦点の位置で描く（跳ねない）', (tester) async {
    debugSeedFocalImageSize(_url, _imageSize);
    final expected = focalImageRect(
      box: const Size(40, 40),
      image: _imageSize,
      focal: _focal,
    );
    // 鍵を変えて、行の作り直しと同じく、状態を捨てて作り直す。毎回、最初のフレームで確かめる。
    for (final k in ['a', 'b', 'c']) {
      await tester.pumpWidget(_host(ValueKey(k)));
      final p = tester.widget<Positioned>(
        find.descendant(
          of: find.byType(FocalImage),
          matching: find.byType(Positioned),
        ),
      );
      expect(
        Rect.fromLTWH(p.left!, p.top!, p.width!, p.height!),
        expected,
        reason: '作り直した最初のフレーム（$k）で、焦点の位置になっていない',
      );
    }
  });
}
