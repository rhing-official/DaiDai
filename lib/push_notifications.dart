import 'dart:async';
import 'dart:convert';
import 'dart:io' show File, Directory, Platform;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode, kIsWeb;
import 'package:flutter/services.dart' show MethodChannel, rootBundle;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'models/sound_preset.dart';
import 'repositories/direct_message_repository.dart';
import 'repositories/group_repository.dart';
import 'router/app_router.dart' show globalBackStack, globalRouter;
import 'features/chat/room_viewing_presence.dart' show isViewingRoomNow;
import 'theme/motion.dart' show suppressPageLiquify;
import 'utils/notification_history.dart';
import 'utils/notification_target.dart';
import 'utils/android_notification_sound_sync.dart'
    show customNotificationSoundFile;

/// プッシュ通知（FCM）のAndroid側ローカル表示・バックグラウンドハンドラを
/// まとめたトップレベルの仕組み（2026-08-31追加）。今回の実装範囲は
/// Web + Androidのみ（`lib/repositories/push_notification_repository.dart`
/// 参照）。Web版は`web/firebase-messaging-sw.js`側で通知を組み立てて
/// 表示する為、このファイルの`showRemoteMessageNotification`は
/// Androidでのみ動作する（`kIsWeb`ガード）。
///
/// Cloud Functions（`functions/src/pushNotifications.ts`）はAndroid向けに
/// data-onlyメッセージを送る（Androidの通知アイコン/画像はローカル
/// アセットかバイト列でしか渡せず、リモートURLを直接指定出来ない為）。
/// このファイルが`http`でアイコン・プレビュー画像を取得し、
/// `flutter_local_notifications`でリッチ通知として組み立てる。
final _localNotifications = FlutterLocalNotificationsPlugin();

/// 通知音プリセット毎の通知チャンネル定義（既定は`SoundCategory.
/// notification.defaultPreset`、2026-09-06 Phase B追加）。Android通知チャンネルは
/// 作成後に音を変更出来ない為、プリセット毎に別チャンネルを用意し、
/// [_resolveAndroidChannelId]で表示時にどれを使うか切り替える（カスタム
/// アップロード音源用のチャンネルは`android_notification_sound_sync.dart`が
/// 選択・アップロードのタイミングで別途作成する）。
final _notificationChannels = {
  for (final preset in SoundCategory.notification.presets)
    preset.id: AndroidNotificationChannel(
      androidNotificationChannelIdFor(preset.id),
      'メッセージ（${_channelLabelFor(preset.id)}）',
      description: '新着メッセージの通知',
      importance: Importance.high,
      sound: RawResourceAndroidNotificationSound(preset.id),
    ),
};

String _channelLabelFor(String presetId) => switch (presetId) {
  'notification_lasomarie' => 'チャイム',
  'notification_message_pop' => 'ポップ',
  'notification_happy_bells' => 'ハッピー',
  _ => presetId,
};

/// main()から一度だけ呼ぶ。Android通知チャンネルの作成・初期化に加え、
/// 通知タップ検知（[onDidReceiveNotificationResponse]）を登録する
/// （2026-09-02追加）。Androidはdata-onlyメッセージのみでOS自身は通知を
/// 表示しない為、FCMの`onMessageOpenedApp`/`getInitialMessage`では
/// タップを検知出来ず、自前で表示した`flutter_local_notifications`側の
/// コールバックが唯一の検知経路になる（アプリ起動中・バックグラウンドで
/// エンジンが生きている間のタップはこちらで拾える。完全終了状態からの
/// 起動＝cold startは[consumeLaunchNotificationPayload]で別途扱う）。
/// `flutter_local_notifications`の初期化がAndroid向けの設定だけで足りないWindows、および
/// 通知機能の対象外のLinuxでは、通知まわりの処理を行わない（2026-11-12）。
bool get _localNotificationsUnavailable =>
    !kIsWeb && (Platform.isWindows || Platform.isLinux);

/// iOSでOSが表示した通知（FCMのアラート）の、前面表示とタップの検知を設定する
/// （2026-12-05）。`main()`から一度だけ呼ぶ。iOS以外では何もしない。
Future<void> initializeIosRemoteNotifications() async {
  if (kIsWeb || !Platform.isIOS) return;
  await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
    alert: true,
    badge: true,
    sound: true,
  );
  FirebaseMessaging.onMessageOpenedApp.listen((message) {
    navigateFromNotificationPayload(_payloadFromRemoteData(message.data));
  });
}

/// iOSのOS表示の通知がタップされた時の、行き先のpayload。Androidの自前通知と同じ形の
/// JSONにして、[navigateFromNotificationPayload]へ渡せるようにする。
String? _payloadFromRemoteData(Map<String, dynamic> data) {
  final conversationId = data['conversationId'] as String?;
  if (conversationId == null || conversationId.isEmpty) return null;
  return jsonEncode({
    'isDm': (data['isDm'] as String?) == 'true',
    'conversationId': conversationId,
    'roomId': data['roomId'] as String?,
    'recipientId': data['recipientId'] as String?,
  });
}

Future<void> initializeLocalNotifications() async {
  if (kIsWeb || _localNotificationsUnavailable) return;
  final android = _localNotifications
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  for (final channel in _notificationChannels.values) {
    await android?.createNotificationChannel(channel);
  }
  await _localNotifications.initialize(
    settings: const InitializationSettings(
      android: // 通知の小アイコンは白いシルエット（`drawable-*/ic_notification.png`、単色版の絵から作成、
          // 2026-11-12）。アダプティブアイコンの`@mipmap/ic_launcher`は小アイコンに使えない。
          AndroidInitializationSettings('ic_notification'),
      // iOS/macOSでは設定無しだと初期化自体が例外で落ちる為必須（2026-11-22追加）。
      // 許可リクエストはここでは行わず、Androidと同様に
      // push_notification_repository.dartのrequestPermissionAndRegister（
      // FirebaseMessaging.instance.requestPermission()）側で制御されたタイミングに任せる。
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestSoundPermission: false,
        requestBadgePermission: false,
      ),
    ),
    onDidReceiveNotificationResponse: (response) {
      if (kDebugMode) {
        debugPrint('[DIAG-TAP] response payload=${response.payload}');
      }
      if (response.actionId == _replyActionId) {
        unawaited(handleNotificationReply(response));
        return;
      }
      navigateFromNotificationPayload(response.payload);
    },
    // アプリのプロセスが無い時の、通知の「返信」ボタン（2026-12-04）。
    onDidReceiveBackgroundNotificationResponse: notificationBackgroundResponse,
  );
}

/// cold start（アプリ完全終了状態からの起動）で通知タップにより起動された
/// 場合、その通知のpayloadを返す（それ以外はnull）。`main()`が`runApp`の後、
/// 最初のフレーム描画後に呼び、[globalRouter]が確実に埋まった状態で
/// [navigateFromNotificationPayload]へ渡す（2026-09-02追加）。
Future<String?> consumeLaunchNotificationPayload() async {
  if (kIsWeb || _localNotificationsUnavailable) return null;
  // iOSは、OSが表示したFCMの通知から起動された場合を、FCMの側で取る。
  if (Platform.isIOS) {
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    return initial == null ? null : _payloadFromRemoteData(initial.data);
  }
  final details = await _localNotifications.getNotificationAppLaunchDetails();
  if (kDebugMode) {
    debugPrint(
      '[DIAG-TAP] launchDetails didLaunch=${details?.didNotificationLaunchApp} '
      'payload=${details?.notificationResponse?.payload}',
    );
  }
  if (details?.didNotificationLaunchApp != true) return null;
  return details?.notificationResponse?.payload;
}

/// 通知タップ時のディープリンク先へ遷移する（2026-09-02追加）。
/// [showRemoteMessageNotification]が積んだpayload（`isDm`/`conversationId`/
/// `roomId`のJSON）を`app_router.dart`の`/chat/dm/:dmId`・
/// `/chat/group/:groupId`（[NotificationChatOpener]参照）へのURLに変換する。
///
/// 通知の宛先（`recipientId`）が今のアカウントと違う時は、すぐには開かず、
/// [pendingNotificationTarget]に行き先を置く。`PushNotificationBootstrap`が宛先の
/// アカウントへ切り替えてから、[skipAccountCheck]付きでもう一度呼ぶ（2026-11-24）。
void navigateFromNotificationPayload(
  String? payload, {
  bool skipAccountCheck = false,
}) {
  if (kDebugMode) {
    debugPrint(
      '[DIAG-TAP] navigate payload=$payload router=${globalRouter != null}',
    );
  }
  if (payload == null) return;
  try {
    final data = jsonDecode(payload) as Map<String, dynamic>;
    final isDm = data['isDm'] as bool? ?? true;
    final conversationId = data['conversationId'] as String?;
    if (conversationId == null || conversationId.isEmpty) return;
    final recipientId = data['recipientId'] as String?;
    if (!skipAccountCheck &&
        needsAccountSwitch(recipientId, signedInAccountId)) {
      pendingNotificationTarget.value = NotificationTarget(
        kind: NotificationTargetKind.chat,
        recipientId: recipientId!,
        data: {'payload': payload},
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      return;
    }
    final roomId = data['roomId'] as String?;
    final path = isDm
        ? '/chat/dm/$conversationId'
        : '/chat/group/$conversationId';
    // 通知から開く時は、遷移の液状化を切る（重い画面の構築と重なると、画面が見えなく
    // なる不具合があった、2026-11-12。2026-11-14に、通常の遷移では戻した）。
    suppressPageLiquify = true;
    Timer(
      const Duration(milliseconds: 1500),
      () => suppressPageLiquify = false,
    );
    // 遷移が「戻る操作」として横取りされ中止されないようにする。
    globalBackStack?.bypassGuardsBriefly();
    globalRouter?.go(
      roomId != null && roomId.isNotEmpty ? '$path?roomId=$roomId' : path,
    );
  } catch (_) {
    // 壊れたpayload（古いバージョンの通知が残っていた等）は無視する。
  }
}

/// data-onlyの[RemoteMessage]から、語らいのアイコン・名前・メッセージ本文、
/// （スタンプ/動画の場合は）プレビュー画像付きの通知を組み立てて表示する。
/// フォアグラウンド（`FirebaseMessaging.onMessage`）・バックグラウンド
/// （[firebaseMessagingBackgroundHandler]）どちらからも呼ぶ共通処理。
Future<void> showRemoteMessageNotification(RemoteMessage message) async {
  if (kIsWeb) return;
  // iOSは、サーバーが付けた`apns`のアラートをOSが表示する（2026-12-05）。ここで重ねて
  // 出すと二重になる。
  if (Platform.isIOS) return;
  // 通話の着信・取消しは、ネイティブ側（`CallNotificationReceiver`、CallStyleの着信通知）が
  // 扱う（2026-11-12）。ここで通常の通知を重ねて出さない。
  if (isCallPushMessage(message.data)) return;
  // 送信取消の合図。出ている通知を閉じるだけで、何も表示しない（2026-11-15）。
  if (isMessageRecallPush(message.data)) {
    await dismissRecalledMessageNotification(
      conversationId: message.data['conversationId'] as String?,
      roomId: message.data['roomId'] as String?,
      messageId: message.data['messageId'] as String?,
    );
    return;
  }
  // いま開いている寄合のメッセージは、メンションも含めて通知しない（2026-11-14）。
  // サーバー側の抑制（`conversationPrefs.viewing`）は更新の間隔・反映待ちの分だけ
  // 遅れるため、前面の端末でも確実に止める。
  if (isViewingRoomNow(
    message.data['conversationId'] as String?,
    message.data['roomId'] as String?,
  )) {
    return;
  }
  try {
    await _showRemoteMessageNotification(message);
    if (kDebugMode) debugPrint('[DIAG-PUSH] notification shown');
  } catch (e, st) {
    if (kDebugMode) debugPrint('[DIAG-PUSH] show failed: $e\n$st');
    rethrow;
  }
}

/// 通知の「返信」ボタンの識別子。
const _replyActionId = 'reply';

/// 会話の通知をまとめる束の名前。複数の相手の通知が、1つの「DaiDai」の下に並ぶ。

/// 会話の通知を、長期のショートカットに結び付けるためのチャンネル（`third_party/daidai_shortcuts`）。
const _shortcutChannel = MethodChannel('jp.rhing.daidai/shortcuts');

/// 以前の版が出していた、束の概要通知のid。束ねるのをやめたので、残っていたら消す。
const _legacyGroupSummaryId = 0x44414944;

/// 受信の入口。会話の通知を組み立てる途中で何が失敗しても、最後に、題と本文だけの
/// 最小の通知を出す（通知が届かないことが、最も困るため）。
Future<void> _showRemoteMessageNotification(RemoteMessage message) async {
  try {
    await _showRemoteMessageNotificationImpl(message);
  } catch (e, st) {
    debugPrint('[NOTIF] build failed, fallback: ${e.runtimeType} $e\n$st');
    try {
      final data = message.data;
      final channel = await _resolveAndroidChannel();
      await _localNotifications.show(
        id: messageNotificationId(
          data['messageId'] as String?,
          message.hashCode,
        ),
        title: data['title'] as String? ?? 'DaiDai',
        body: data['body'] as String? ?? '',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    } catch (e2) {
      debugPrint('[NOTIF] fallback failed: ${e2.runtimeType} $e2');
    }
  }
}

Future<void> _showRemoteMessageNotificationImpl(RemoteMessage message) async {
  final data = message.data;
  final title = data['title'] as String? ?? '';
  final rawBody = data['body'] as String? ?? '';
  // 送信者の名前は別に表示するので、本文には名前の付かない素の本文を使う。古いサーバーの
  // 通知には`plainBody`が無いため、その時は従来どおり`body`をそのまま出す。
  final plainBody = data['plainBody'] as String? ?? rawBody;
  final senderName = (data['senderName'] as String?)?.isNotEmpty == true
      ? data['senderName'] as String
      : title;
  final sentAtMs =
      int.tryParse(data['sentAt'] as String? ?? '') ??
      DateTime.now().millisecondsSinceEpoch;
  final conversationId = data['conversationId'] as String?;
  final roomId = data['roomId'] as String?;
  final tag = roomNotificationTag(conversationId, roomId);
  final payload = jsonEncode({
    'isDm': (data['isDm'] as String?) == 'true',
    'conversationId': conversationId,
    'roomId': roomId,
    // 使っていないアカウント宛ての通知をタップした時に、宛先へ切り替えるため
    // （2026-11-24、`navigateFromNotificationPayload`）。古いサーバーの通知には無い。
    'recipientId': data['recipientId'] as String?,
    // 通知を作り直す時と、返信の送り先に使う。
    'title': title,
    // 送信先の語らいの名前（寄合・お触れ・談論）。通知のヘッダーに出す。
    'destination': data['destination'] as String? ?? '',
    // 広場のアイコン。広場の通知の、大きなアイコンに使う。
    'groupIconUrl': data['groupIconUrl'] as String? ?? '',
  });

  final prefs = await SharedPreferences.getInstance();
  // 背景のisolateは古い設定を持ち続けることがあるため、読む前に取り直す。
  await prefs.reload();
  if (tag == null) {
    // 会話を特定できない通知（古い形式）は、まとめずに1件だけ出す。
    await _renderConversationNotification(
      tag: null,
      id: messageNotificationId(data['messageId'] as String?, message.hashCode),
      title: title,
      isDm: (data['isDm'] as String?) == 'true',
      destination: data['destination'] as String? ?? '',
      groupIconUrl: data['groupIconUrl'] as String? ?? '',
      payload: payload,
      entries: [
        NotificationHistoryEntry(
          name: senderName,
          text: plainBody,
          sentAtMs: sentAtMs,
          iconUrl: data['iconUrl'] as String?,
        ),
      ],
      alert: true,
    );
    return;
  }
  final entries = appendNotificationHistory(
    decodeNotificationHistory(prefs.getString(notificationHistoryKey(tag))),
    NotificationHistoryEntry(
      name: senderName,
      text: plainBody,
      sentAtMs: sentAtMs,
      iconUrl: data['iconUrl'] as String?,
      messageId: data['messageId'] as String?,
      // 画像として載せるのは、サーバーが種類（`previewKind`）を付けたものだけ。
      // 本文だけの絵文字の画像は載せない。
      imageUrl:
          (data['previewKind'] as String?)?.isNotEmpty == true &&
              (data['previewUrl'] as String?)?.isNotEmpty == true
          ? data['previewUrl'] as String
          : null,
    ),
  );
  await prefs.setString(
    notificationHistoryKey(tag),
    encodeNotificationHistory(entries),
  );
  await prefs.setString(_notificationMetaKey(tag), payload);
  await _renderConversationNotification(
    tag: tag,
    id: conversationNotificationId(tag),
    title: title,
    isDm: (data['isDm'] as String?) == 'true',
    destination: data['destination'] as String? ?? '',
    groupIconUrl: data['groupIconUrl'] as String? ?? '',
    payload: payload,
    entries: entries,
    alert: true,
  );
}

String _notificationMetaKey(String tag) => 'notificationMeta:$tag';

/// 送信者のアイコンの取得結果。同じ通知を作り直す間に、同じ画像を何度も取らないための控え。
final _iconCache = <String, Uint8List?>{};

/// 長辺を[maxSide]に縮めたPNGのバイト列。通知は、画像を端末の仕組み（Binder）で渡すため、
/// 大きいと登録に失敗して通知が出なくなる。縮められなければnull。
Future<Uint8List?> _scaledPng(Uint8List bytes, int maxSide) async {
  ui.Codec? codec;
  try {
    codec = await ui.instantiateImageCodec(bytes, targetWidth: maxSide);
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    frame.image.dispose();
    return data?.buffer.asUint8List();
  } catch (_) {
    return null;
  } finally {
    codec?.dispose();
  }
}

/// 画像を、[side]px四方の透明な正方形のキャンバスの、左端に寄せて、はめ込んだPNG。
/// 中身は、幅いっぱい、高さは[side]の64%までに収める（縦横比は保つ）。縦は中央。
/// - 縮小表示は、右の小さな正方形の枠に、キャンバスを中央で切り取って出す。正方形なら、
///   全体が入る（横長のキャンバスだと、端が細く切れる）。
/// - 拡大表示は、キャンバスの中央の約72%の高さだけを出して、上下を切り取る。中身を64%に収めれば、
///   欠けない。
/// 作れなければnull。
Future<Uint8List?> _fitPng(Uint8List bytes, {int side = 512}) async {
  ui.Codec? codec;
  try {
    codec = await ui.instantiateImageCodec(bytes, targetWidth: side * 2);
    final frame = await codec.getNextFrame();
    final src = frame.image;
    final scale = math.min(side / src.width, side * 0.64 / src.height);
    final w = src.width * scale;
    final h = src.height * scale;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawImageRect(
      src,
      ui.Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble()),
      // 横は左端に寄せる（本文の左端と揃える）。縦は中央。
      ui.Rect.fromLTWH(0, (side - h) / 2, w, h),
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
    final out = await recorder.endRecording().toImage(side, side);
    final data = await out.toByteData(format: ui.ImageByteFormat.png);
    out.dispose();
    src.dispose();
    return data?.buffer.asUint8List();
  } catch (_) {
    return null;
  } finally {
    codec?.dispose();
  }
}

/// 送信者のアイコン。取得して縮小した結果を覚える。
Future<Uint8List?> _iconBytes(String? url) async {
  if (url == null || url.isEmpty) return null;
  if (_iconCache.containsKey(url)) return _iconCache[url];
  final raw = await _downloadBytes(url);
  return _iconCache[url] = raw == null ? null : await _scaledPng(raw, 128);
}

Uint8List? _appIconCache;

/// DaiDaiのアイコン。アイコンを設定していない広場・一対の通知に使う。
Future<Uint8List?> _appIconBytes() async {
  if (_appIconCache != null) return _appIconCache;
  try {
    final data = await rootBundle.load('assets/branding/app_icon_source.png');
    return _appIconCache = await _scaledPng(data.buffer.asUint8List(), 128);
  } catch (e) {
    debugPrint('[NOTIF] app icon load failed: ${e.runtimeType} $e');
    return null;
  }
}

/// 会話の通知を、LINEのような会話の形（`MessagingStyle`）で表示する（2026-12-04）。
/// 送信者のアイコンが名前の左隣に付き、時刻は本文に入れない。「返信」ボタンを付ける。
/// [alert]がfalseの時は、音や振動を出さずに内容だけ置き換える。
///
/// 通知が出ないことが最も困るので、①アイコンと画像つき、②アイコンだけ、③文字だけ、
/// の順に、失敗したら一段ずつ簡単な形でやり直す。
Future<void> _renderConversationNotification({
  required String? tag,
  required int id,
  required String title,
  required bool isDm,
  String destination = '',
  String groupIconUrl = '',
  required String payload,
  required List<NotificationHistoryEntry> entries,
  required bool alert,
}) async {
  final channel = await _resolveAndroidChannel();
  for (var level = 2; level >= 0; level--) {
    try {
      await _showConversationNotification(
        channel: channel,
        level: level,
        tag: tag,
        id: id,
        title: title,
        isDm: isDm,
        destination: destination,
        groupIconUrl: groupIconUrl,
        entries: entries,
        alert: alert,
        payload: payload,
      );
      await _localNotifications.cancel(id: _legacyGroupSummaryId);
      return;
    } catch (e, st) {
      debugPrint('[NOTIF] level=$level failed: ${e.runtimeType} $e\n$st');
      if (level == 0) rethrow;
    }
  }
}

/// [level]は2=アイコンと画像つき、1=アイコンだけ、0=文字だけ。
Future<void> _showConversationNotification({
  required AndroidNotificationChannel channel,
  required int level,
  required String? tag,
  required int id,
  required String title,
  required bool isDm,
  String destination = '',
  String groupIconUrl = '',
  required String payload,
  required List<NotificationHistoryEntry> entries,
  required bool alert,
}) async {
  final people = <String, Person>{};
  Future<Person> personFor(NotificationHistoryEntry e) async {
    final key = e.isSelf ? 'self' : e.name;
    final existing = people[key];
    if (existing != null) return existing;
    final bytes = level >= 1 ? await _iconBytes(e.iconUrl) : null;
    final person = Person(
      name: e.name,
      key: key,
      icon: bytes != null ? ByteArrayAndroidIcon(bytes) : null,
    );
    return people[key] = person;
  }

  final messages = <Message>[];
  for (final e in entries) {
    // 画像は、一番新しいメッセージにだけ付ける。古い画像まで付けると、拡大の高さの上限で
    // 最新の文字が押し出され、縮小（最新の文字）と拡大で、内容が食い違う。
    final imageUri = level >= 2 && identical(e, entries.last)
        ? await _notificationImageUri(e.imageUrl)
        : null;
    messages.add(
      Message(
        e.text,
        DateTime.fromMillisecondsSinceEpoch(e.sentAtMs),
        await personFor(e),
        dataMimeType: imageUri == null ? null : 'image/png',
        dataUri: imageUri,
      ),
    );
    // Androidは、縮小で、画像つきの最新メッセージを飛ばして、1つ前の文字を出す。拡大は
    // 画像だけで、文字を出さない。同じ文字を、画像の直後に足して、両方で揃える。
    if (imageUri != null) {
      messages.add(
        Message(
          e.text,
          DateTime.fromMillisecondsSinceEpoch(e.sentAtMs + 1),
          await personFor(e),
        ),
      );
    }
  }
  // 大きなアイコン。広場は広場のアイコン、一対は相手のアイコン。無ければDaiDaiのアイコン。
  Uint8List? largeIconBytes;
  if (level >= 1) {
    // 広場は、拡大した時に、上の大きなアイコンと本文の左の送信者のアイコンが重ならないよう、
    // 送信者ではなく広場のアイコンにする。
    if (isDm) {
      for (final e in entries.reversed) {
        if (e.isSelf) continue;
        largeIconBytes = await _iconBytes(e.iconUrl);
        break;
      }
    } else if (groupIconUrl.isNotEmpty) {
      largeIconBytes = await _iconBytes(groupIconUrl);
    }
    // アイコンの無い広場・一対は、DaiDaiのアイコンを大きく出す。
    largeIconBytes ??= await _appIconBytes();
  }
  // 長期のショートカットに結び付けると、Androidが「会話」の通知として扱い、縮小でも、左に
  // 送信者の丸いアイコンと、アプリ名が出る（LINEと同じ）。登録に失敗したら、結び付けない。
  String? shortcutId;
  if (level >= 1 && tag != null) {
    try {
      await _shortcutChannel.invokeMethod<bool>('publish', {
        'id': tag,
        'label': isDm && entries.isNotEmpty ? entries.last.name : title,
        'icon': largeIconBytes,
      });
      shortcutId = tag;
    } catch (e) {
      debugPrint('[NOTIF] shortcut publish failed: ${e.runtimeType} $e');
    }
  }
  await _localNotifications.show(
    id: id,
    title: title,
    body: entries.isEmpty ? '' : entries.last.text,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        channel.id,
        channel.name,
        channelDescription: channel.description,
        importance: Importance.high,
        priority: Priority.high,
        // 寄合を開いた時にまとめて消せるよう、寄合ごとのタグを付ける。
        tag: tag,
        shortcutId: shortcutId,
        // 束ねない（LINEと同じ）。束にすると、子の通知のヘッダー（アプリ名・時刻）と送信者の
        // アイコンが、概要通知に任されて、未読が1件の縮小表示で出なくなる。
        onlyAlertOnce: !alert,
        // ヘッダーは「DaiDai・広場名・時刻」。一対は広場名が無いので、アプリ名と時刻だけ。
        showWhen: true,
        when: entries.isEmpty ? null : entries.last.sentAtMs,
        // 広場は「広場名・語らい名」、一対は語らい名（寄合が複数の時だけ）。
        subText: isDm
            ? (destination.isEmpty ? null : destination)
            : (destination.isEmpty ? title : '$title・$destination'),
        largeIcon: largeIconBytes == null
            ? null
            : ByteArrayAndroidBitmap(largeIconBytes),
        styleInformation: MessagingStyleInformation(
          const Person(name: 'あなた', key: 'self'),
          // 広場は広場名を会話名にする。一対は相手の名前が送信者として出るので付けない。
          conversationTitle: isDm ? null : title,
          groupConversation: !isDm,
          messages: messages,
        ),
        // 一対のお触れは寄合ではなく、通知から返信すると存在しない寄合へ書こうとするので、
        // 「返信」を出さない（2026-12-07）。
        actions: isDm && payload.contains('"roomId":"notice:')
            ? null
            : const [
                AndroidNotificationAction(
                  _replyActionId,
                  '返信',
                  inputs: [AndroidNotificationActionInput(label: '返信')],
                  // 返信したあと、通知を閉じずに自分の発言を足して残す。
                  cancelNotification: false,
                  showsUserInterface: false,
                  semanticAction: SemanticAction.reply,
                ),
              ],
      ),
    ),
    // タップ時に該当の語らいまで開くためのディープリンク情報
    // （2026-09-02追加、`navigateFromNotificationPayload`参照）。
    payload: payload,
  );
}

/// 通知に載せる画像（ぺったん）を、キャッシュへ書き出して`content://`のURIにする。
/// 取得や書き出しに失敗した時はnull（文字だけで出す）。
Future<String?> _notificationImageUri(String? url) async {
  if (url == null || url.isEmpty) return null;
  try {
    final dir = Directory(
      '${(await getTemporaryDirectory()).path}/notification_images',
    );
    final name = '${conversationNotificationId(url)}_sq2.png';
    final file = File('${dir.path}/$name');
    if (!await file.exists()) {
      final raw = await _downloadBytes(url);
      if (raw == null) return null;
      final bytes = await _fitPng(raw);
      if (bytes == null) return null;
      await dir.create(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
    }
    return 'content://jp.rhing.daidai.fileprovider/notification_images/$name';
  } catch (_) {
    return null;
  }
}

/// アプリのプロセスが無い状態で通知の「返信」が押された時の入口。トップレベル関数で、
/// `@pragma('vm:entry-point')`が要る（Flutterの制約）。
@pragma('vm:entry-point')
void notificationBackgroundResponse(NotificationResponse response) {
  if (response.actionId == _replyActionId) {
    unawaited(handleNotificationReply(response));
  }
}

/// 通知から返信を送る（2026-12-04）。テキスト（標準の絵文字を含む）だけを送る。
/// 送れなかった時は、通知にその旨を足し、タップで語らいを開けるようにする。
Future<void> handleNotificationReply(NotificationResponse response) async {
  final text = response.input?.trim() ?? '';
  final payload = response.payload;
  if (text.isEmpty || payload == null) return;
  Map<String, dynamic> meta;
  try {
    meta = jsonDecode(payload) as Map<String, dynamic>;
  } catch (_) {
    return;
  }
  final isDm = meta['isDm'] as bool? ?? true;
  final conversationId = meta['conversationId'] as String?;
  final roomId = meta['roomId'] as String?;
  final recipientId = meta['recipientId'] as String?;
  final title = meta['title'] as String? ?? '';
  final tag = roomNotificationTag(conversationId, roomId);
  if (conversationId == null || roomId == null || tag == null) return;

  var sent = false;
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    final auth = FirebaseAuth.instance;
    final user =
        auth.currentUser ??
        await auth.authStateChanges().first.timeout(
          const Duration(seconds: 8),
          onTimeout: () => null,
        );
    // 宛先のアカウントでログインしている時だけ送る。別のアカウントのまま送ると、
    // 違う人の名前で発言してしまう。
    if (user != null && (recipientId == null || recipientId == user.uid)) {
      // 背景のisolateでは、書き込みにログインの情報が付かないことがあるため、先にトークンを取る。
      await user.getIdToken();
      final userDoc = await FirebaseFirestore.instance
          .doc('users/${user.uid}')
          .get();
      final seed = userDoc.data()?['rhingSeed'] as String?;
      if (seed != null && seed.isNotEmpty) {
        Future<void> send() async {
          if (isDm) {
            await FirestoreDirectMessageRepository().sendTextMessage(
              dmId: conversationId,
              roomId: roomId,
              senderId: user.uid,
              senderRhingSeed: seed,
              content: text,
            );
          } else {
            await FirestoreGroupRepository().sendRoomMessage(
              groupId: conversationId,
              roomId: roomId,
              senderId: user.uid,
              senderRhingSeed: seed,
              content: text,
            );
          }
        }

        try {
          await send();
        } catch (e) {
          // 一度だけやり直す。原因を後から調べられるよう、リリース版でも種類を残す。
          debugPrint('[REPLY] first attempt failed: ${e.runtimeType} $e');
          await user.getIdToken(true);
          await send();
        }
        sent = true;
      }
    }
  } catch (e) {
    debugPrint('[REPLY] send failed: ${e.runtimeType} $e');
  }

  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final key = notificationHistoryKey(tag);
  final entries = appendNotificationHistory(
    decodeNotificationHistory(prefs.getString(key)),
    sent
        ? NotificationHistoryEntry(
            name: 'あなた',
            text: text,
            sentAtMs: DateTime.now().millisecondsSinceEpoch,
            isSelf: true,
          )
        : NotificationHistoryEntry(
            name: 'DaiDai',
            text: '返信を送れませんでした。タップして開いてください。',
            sentAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
  );
  await prefs.setString(key, encodeNotificationHistory(entries));
  await _renderConversationNotification(
    tag: tag,
    id: conversationNotificationId(tag),
    title: title,
    isDm: isDm,
    destination: meta['destination'] as String? ?? '',
    groupIconUrl: meta['groupIconUrl'] as String? ?? '',
    payload: payload,
    entries: entries,
    // 送れなかった時だけ、気付けるよう通常どおり知らせる。
    alert: !sent,
  );
}

/// 送信取消の合図（`message_recalled`、サーバーの`onDm/GroupMessageDeleted`）か。
bool isMessageRecallPush(Map<String, dynamic> data) =>
    data['type'] == 'message_recalled';

/// メッセージの通知のid。送信取消で特定して閉じられるよう、メッセージidから決める。
/// メッセージidが無い（古い）通知は[fallback]（従来の値）。
int messageNotificationId(String? messageId, int fallback) =>
    (messageId == null || messageId.isEmpty)
    ? fallback
    : messageId.hashCode & 0x7fffffff;

/// 送信取消されたメッセージを、出ている通知（Android）から外す。会話の通知に他の
/// メッセージが残る時は、その分だけ残して作り直す。
Future<void> dismissRecalledMessageNotification({
  required String? conversationId,
  required String? roomId,
  required String? messageId,
}) async {
  if (kIsWeb || _localNotificationsUnavailable) return;
  if (messageId == null || messageId.isEmpty) return;
  final tag = roomNotificationTag(conversationId, roomId);
  try {
    if (tag == null) {
      await _localNotifications.cancel(id: messageNotificationId(messageId, 0));
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final entries = removeNotificationHistoryMessage(
      decodeNotificationHistory(prefs.getString(notificationHistoryKey(tag))),
      messageId,
    );
    final id = conversationNotificationId(tag);
    final meta = prefs.getString(_notificationMetaKey(tag));
    if (entries.isEmpty || meta == null) {
      await prefs.remove(notificationHistoryKey(tag));
      await _localNotifications.cancel(id: id, tag: tag);
      return;
    }
    await prefs.setString(
      notificationHistoryKey(tag),
      encodeNotificationHistory(entries),
    );
    final decoded = jsonDecode(meta) as Map<String, dynamic>;
    await _renderConversationNotification(
      tag: tag,
      id: id,
      title: decoded['title'] as String? ?? '',
      isDm: decoded['isDm'] as bool? ?? true,
      destination: decoded['destination'] as String? ?? '',
      groupIconUrl: decoded['groupIconUrl'] as String? ?? '',
      payload: meta,
      entries: entries,
      alert: false,
    );
  } catch (_) {
    // 通知を直せなくても、動作には影響しない。
  }
}

/// 寄合の通知のタグ（寄合を開いた時に消すための目印、2026-11-14）。
String? roomNotificationTag(String? conversationId, String? roomId) {
  if (conversationId == null ||
      conversationId.isEmpty ||
      roomId == null ||
      roomId.isEmpty) {
    return null;
  }
  return 'room:$conversationId:$roomId';
}

/// その寄合の、いま出ている通知（Android）を消す（2026-11-14）。通知をタップせずに、
/// 自分でその寄合を開いた時に呼ぶ。
Future<void> dismissRoomNotificationsLocal(
  String conversationId,
  String roomId,
) async {
  if (kIsWeb || _localNotificationsUnavailable) return;
  final tag = roomNotificationTag(conversationId, roomId);
  if (tag == null) return;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(notificationHistoryKey(tag));
    await prefs.remove(_notificationMetaKey(tag));
    final active = await _localNotifications.getActiveNotifications();
    for (final n in active) {
      final id = n.id;
      if (id != null && n.tag == tag) {
        await _localNotifications.cancel(id: id, tag: tag);
      }
    }
  } catch (_) {
    // 通知を消せなくても、動作には影響しない。
  }
}

/// 現在選択されている通知音（`SharedPreferences`の`notificationSound`
/// キー、`notificationSoundProvider`と同じ永続化）に応じて表示すべき
/// 通知チャンネルを解決する（2026-09-06 Phase B追加）。バックグラウンド
/// isolateから呼ばれるためRiverpodの`ref`は使えず、`SharedPreferences`を
/// 直接読む。カスタムアップロード音源が選択されていても、まだ端末側の
/// ダウンロード・チャンネル作成（`ensureCustomNotificationChannelReady`）が
/// 完了していなければ標準プリセットにフォールバックする。
Future<AndroidNotificationChannel> _resolveAndroidChannel() async {
  final standard =
      _notificationChannels[SoundCategory.notification.defaultPreset.id]!;
  final prefs = await SharedPreferences.getInstance();
  // 背景のisolateは古い設定を持ち続けることがあるため、読む前に取り直す（2026-11-13）。
  await prefs.reload();
  final selected = prefs.getString('notificationSound');
  // 診断用（2026-11-27）。選ばれた通知音と、実際に使うチャンネルを、実機のログで確かめる。
  debugPrint(
    '[SOUND] notification selected=$selected '
    'readyUrl=${prefs.getString('notificationSoundCustomChannelReadyUrl')}',
  );
  if (selected == null) return standard;
  if (selected.startsWith('http')) {
    final readyUrl = prefs.getString('notificationSoundCustomChannelReadyUrl');
    // 音ファイルが消えている時は、音なしのチャンネルを自動作成させず標準プリセットで鳴らす。
    if (readyUrl == selected &&
        await (await customNotificationSoundFile(selected)).exists()) {
      debugPrint('[SOUND] notification channel=custom');
      return AndroidNotificationChannel(
        androidCustomNotificationChannelIdFor(selected),
        'メッセージ（カスタム音）',
        description: '新着メッセージの通知（アップロードした音源）',
        importance: Importance.high,
      );
    }
    debugPrint('[SOUND] notification channel=standard (custom not ready)');
    return standard;
  }
  final resolved = _notificationChannels[selected] ?? standard;
  debugPrint('[SOUND] notification channel=${resolved.id}');
  return resolved;
}

Future<Uint8List?> _downloadBytes(String? url) async {
  if (url == null || url.isEmpty) return null;
  try {
    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) return null;
    return response.bodyBytes;
  } catch (_) {
    return null;
  }
}

/// アプリ終了状態でプッシュ通知を受信した際にOSから起動されるトップレベルの
/// バックグラウンドハンドラ（Flutterの制約でトップレベル関数である必要が
/// あり、`@pragma('vm:entry-point')`必須）。`main()`の`Firebase.initializeApp`
/// 直後に`FirebaseMessaging.onBackgroundMessage`へ登録する。
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (kDebugMode) debugPrint('[DIAG-PUSH] background message received');
  await showRemoteMessageNotification(message);
}

/// 通話の着信・取消しのプッシュか（2026-11-12）。Android側の`CallNotificationReceiver`が
/// 着信通知（CallStyle）として表示・取消しするため、Dart側では通常の通知にしない。
bool isCallPushMessage(Map<String, dynamic> data) {
  final type = data['type'];
  return type == 'incoming_call' ||
      type == 'incoming_group_call' ||
      type == 'call_cancel';
}
