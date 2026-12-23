import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// 全てのテストファイルが、最初に通る設定。
///
/// 劇画のテーマは、組む時に`GoogleFonts.anton()`で同梱のAntonを非同期に読み込む。読み込みが
/// 終わると、フレームワークへ「フォントが変わった」という通知が届き、フレームが予約される。
/// この通知がテストの本体の途中や後に届くと、Flutter 3.50では「木を破棄した後もアニメーションが
/// 走っている」という例外で、そのテストが落ちる。CIのFlutter 3.47.9では、落ちない。
/// 読み込みと通知を、各ファイルの最初のテストの前に済ませておく。
///
/// ここでバインディングは作らない。自前のバインディングを`main()`で作るテスト
/// （`app_animation_preference_test.dart`など）と、二重になって読み込みに失敗するため。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // 通信を試みない。`lib/main.dart`と同じ。バインディングは要らない。
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() async {
    // バインディングの無いテスト（素の`test()`だけのファイル）は、読み込めないので飛ばす。
    try {
      WidgetsBinding.instance;
    } catch (_) {
      return;
    }
    GoogleFonts.anton();
    await GoogleFonts.pendingFonts();
    // 読み込みの完了通知は、完了の後に非同期で届くので、少し待って受け取る。
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await testMain();
}
