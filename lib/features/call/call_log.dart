import 'package:flutter/foundation.dart';

/// 通話の診断ログ（2026-11-03）。映像が届かない・接続が遅い、といった不具合を実機で
/// 切り分ける為、ブラウザのコンソール（F12）で`[CALL]`を検索して見る。
/// ネイティブ側（iOSのNSLog）のログとの前後関係を見る為、時刻（HH:mm:ss.SSS）を付ける
/// （2026-12-09）。
void callLog(String message) {
  final now = DateTime.now();
  final time =
      '${now.hour.toString().padLeft(2, '0')}:'
      '${now.minute.toString().padLeft(2, '0')}:'
      '${now.second.toString().padLeft(2, '0')}.'
      '${now.millisecond.toString().padLeft(3, '0')}';
  debugPrint('[CALL] $time $message');
}
