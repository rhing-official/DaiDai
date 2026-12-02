import 'dart:ui';

import 'package:daidai/utils/yokocho.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Webの横丁タブは、幅が1024以下の画面だけ出す', () {
    expect(yokochoTabAvailableOnWeb(const Size(390, 844)), isTrue);
    expect(yokochoTabAvailableOnWeb(const Size(1024, 768)), isTrue);
    expect(yokochoTabAvailableOnWeb(const Size(768, 1024)), isTrue);
    expect(yokochoTabAvailableOnWeb(const Size(1440, 900)), isFalse);
    expect(yokochoTabAvailableOnWeb(const Size(1025, 600)), isFalse);
  });
}
