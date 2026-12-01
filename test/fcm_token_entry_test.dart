import 'package:daidai/models/fcm_token_entry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('登録は、token と platform だけを書き、読み戻せる', () {
    const entry = FcmTokenEntry(token: 't', platform: 'web');
    expect(entry.toJson(), {'token': 't', 'platform': 'web'});
    final back = FcmTokenEntry.fromJson(entry.toJson());
    expect(back.token, 't');
    expect(back.platform, 'web');
  });

  test('旧形式の muted が付いた登録も、読める（値は使わない）', () {
    final entry = FcmTokenEntry.fromJson({
      'token': 't',
      'platform': 'android',
      'muted': true,
    });
    expect(entry.token, 't');
  });
}
