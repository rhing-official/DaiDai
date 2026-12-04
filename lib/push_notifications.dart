import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode, kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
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
const _messageGroupKey = 'daidai_messages';

/// 束の概要通知のid。
const _messageGroupSummaryId = 0x44414944;

Future<void> _showRemoteMessageNotification(RemoteMessage message) async {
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
    payload: payload,
    entries: entries,
    alert: true,
  );
}

String _notificationMetaKey(String tag) => 'notificationMeta:$tag';

/// 送信者のアイコンの取得結果。同じ通知を作り直す間に、同じ画像を何度も取らないための控え。
final _iconCache = <String, Uint8List?>{};

/// 会話の通知を、LINEのような会話の形（`MessagingStyle`）で表示する（2026-12-04）。
/// 送信者のアイコンが名前の左隣に付き、時刻は本文に入れない。「返信」ボタンを付ける。
/// [alert]がfalseの時は、音や振動を出さずに内容だけ置き換える。
Future<void> _renderConversationNotification({
  required String? tag,
  required int id,
  required String title,
  required bool isDm,
  required String payload,
  required List<NotificationHistoryEntry> entries,
  required bool alert,
}) async {
  final channel = await _resolveAndroidChannel();
  final people = <String, Person>{};
  Future<Person> personFor(NotificationHistoryEntry e) async {
    final key = e.isSelf ? 'self' : e.name;
    final existing = people[key];
    if (existing != null) return existing;
    final url = e.iconUrl;
    Uint8List? bytes;
    if (url != null && url.isNotEmpty) {
      bytes = _iconCache.containsKey(url)
          ? _iconCache[url]
          : (_iconCache[url] = await _downloadBytes(url));
    }
    final person = Person(
      name: e.name,
      key: key,
      icon: bytes != null ? ByteArrayAndroidIcon(bytes) : null,
    );
    return people[key] = person;
  }

  final messages = <Message>[];
  for (final e in entries) {
    messages.add(
      Message(
        e.text,
        DateTime.fromMillisecondsSinceEpoch(e.sentAtMs),
        await personFor(e),
      ),
    );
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
        groupKey: _messageGroupKey,
        onlyAlertOnce: !alert,
        showWhen: false,
        styleInformation: MessagingStyleInformation(
          const Person(name: 'あなた', key: 'self'),
          // 広場は広場名を会話名にする。一対は相手の名前が送信者として出るので付けない。
          conversationTitle: isDm ? null : title,
          groupConversation: !isDm,
          messages: messages,
        ),
        actions: const [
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
  await _showGroupSummary(channel);
}

/// 複数の会話の通知を1つの「DaiDai」の下にまとめる概要通知。音は鳴らさない。
Future<void> _showGroupSummary(AndroidNotificationChannel channel) async {
  await _localNotifications.show(
    id: _messageGroupSummaryId,
    title: 'DaiDai',
    body: '新着メッセージ',
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        channel.id,
        channel.name,
        channelDescription: channel.description,
        importance: Importance.high,
        priority: Priority.high,
        groupKey: _messageGroupKey,
        setAsGroupSummary: true,
        groupAlertBehavior: GroupAlertBehavior.children,
        showWhen: false,
      ),
    ),
  );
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
      final userDoc = await FirebaseFirestore.instance
          .doc('users/${user.uid}')
          .get();
      final seed = userDoc.data()?['rhingSeed'] as String?;
      if (seed != null && seed.isNotEmpty) {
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
        sent = true;
      }
    }
  } catch (e) {
    if (kDebugMode) debugPrint('[DIAG-REPLY] send failed: $e');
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
