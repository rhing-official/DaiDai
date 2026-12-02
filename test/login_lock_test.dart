import 'package:flutter_test/flutter_test.dart';

import 'package:daidai/services/app_functions.dart';
import 'package:daidai/utils/login_lock.dart';

void main() {
  test('resource-exhaustedとretryAfterSecがあれば、待つ秒数を返す', () {
    final e = AppFunctionsException(
      code: 'resource-exhausted',
      details: {'retryAfterSec': 600},
    );
    expect(loginLockRetryAfterSec(e), 600);
  });

  test('別のコード・detailsなし・不正な値はnull', () {
    expect(
      loginLockRetryAfterSec(
        AppFunctionsException(code: 'not-found', details: {'retryAfterSec': 5}),
      ),
      isNull,
    );
    expect(
      loginLockRetryAfterSec(AppFunctionsException(code: 'resource-exhausted')),
      isNull,
    );
    expect(
      loginLockRetryAfterSec(
        AppFunctionsException(
          code: 'resource-exhausted',
          details: {'retryAfterSec': 'x'},
        ),
      ),
      isNull,
    );
    expect(loginLockRetryAfterSec(StateError('x')), isNull);
  });

  test('分への換算は切り上げ、最低1分', () {
    expect(loginLockMinutes(1), 1);
    expect(loginLockMinutes(60), 1);
    expect(loginLockMinutes(61), 2);
    expect(loginLockMinutes(900), 15);
  });
}
