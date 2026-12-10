import Flutter
import UIKit
import PushKit
import CallKit
import CryptoKit
import Intents
import flutter_callkit_incoming
import WebRTC

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var voipRegistry: PKPushRegistry?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    // firebase_messagingプラグインは、プラグイン登録時（didInitializeImplicitFlutterEngine、
    // didFinishLaunchingWithOptionsより後）にregisterForRemoteNotifications()を自動で呼ぶが、
    // FlutterImplicitEngineDelegate方式ではこのタイミングが遅く、APNs側からの応答コールバックが
    // 永久に返らなかった（2026-12-06発覚）。起動直後に自前で呼ぶことで解決する。
    // 自動登録側はInfo.plistのFirebaseMessagingAutoInitEnabled=falseで無効化し、二重呼び出し
    // （ハング の原因になった）を避けている。
    DispatchQueue.main.async {
      application.registerForRemoteNotifications()
    }

    // 着信表示（CallKit/PushKit、2026-12-06追加）。VoIPプッシュの受信登録。
    let registry = PKPushRegistry(queue: .main)
    registry.delegate = self
    registry.desiredPushTypes = [.voIP]
    voipRegistry = registry

    return result
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}

// MARK: - 着信表示（CallKit/PushKit、2026-12-06追加）
//
// VoIPプッシュを受けたら、Flutterエンジンの起動を待たずに、この場で同期的にCallKitへ
// 着信を報告する（Appleの仕様で、報告が遅れる・無いとOSがアプリを終了させる）。
// 応答・拒否・終了の実際の処理（Dart側）は`flutter_callkit_incoming`の
// `FlutterCallkitIncoming.onEvent`が拾う（`lib/features/push_notification_bootstrap.dart`）。

extension AppDelegate: PKPushRegistryDelegate {
  func pushRegistry(
    _ registry: PKPushRegistry,
    didUpdate credentials: PKPushCredentials,
    for type: PKPushType
  ) {
    let token = credentials.token.map { String(format: "%02x", $0) }.joined()
    SwiftFlutterCallkitIncomingPlugin.sharedInstance?.setDevicePushTokenVoIP(token)
  }

  func pushRegistry(
    _ registry: PKPushRegistry,
    didInvalidatePushTokenFor type: PKPushType
  ) {
    SwiftFlutterCallkitIncomingPlugin.sharedInstance?.setDevicePushTokenVoIP("")
  }

  func pushRegistry(
    _ registry: PKPushRegistry,
    didReceiveIncomingPushWith payload: PKPushPayload,
    for type: PKPushType,
    completion: @escaping () -> Void
  ) {
    guard type == .voIP else { completion(); return }
    let json = payload.dictionaryPayload
    guard let callId = json["callId"] as? String, !callId.isEmpty else { completion(); return }
    let uuid = daidaiCallKitUUID(for: callId)

    if (json["type"] as? String) == "call_cancel" {
      // 応答すると通話の状態が変わり、取り消しは応答した端末自身にも届く。応答済みの通話は
      // 閉じない。閉じる時も、拒否・終了のイベントを出さない。出すと、別の端末が応答した
      // 通話まで拒否扱いになる（2026-12-07）。
      NSLog("[DaiDaiCall] call_cancel received for \(callId)")  // 診断用（2026-12-09）。
      SwiftFlutterCallkitIncomingPlugin.sharedInstance?.endCallRemotely(
        uuid.uuidString, onlyIfUnanswered: true
      )
      completion()
      return
    }

    let isVideo = (json["isVideo"] as? String) == "true"
    let handle = (json["dmId"] as? String) ?? (json["groupId"] as? String) ?? ""
    let callerName = (json["callerName"] as? String) ?? "DaiDai"
    let data = flutter_callkit_incoming.Data(
      id: uuid.uuidString,
      nameCaller: callerName,
      handle: handle,
      type: isVideo ? 1 : 0
    )
    data.appName = "DaiDai"
    // プラグインの既定値はビデオ通話の可否に関わらず常にtrueで、着信画面の見出しが
    // 常に「DaiDai オーディオ／ビデオ」という種別付きの表記になる一因になっていた。
    // 実際の通話種別に合わせることで、音声通話ではビデオ切替を提示しないようにする
    // （2026-12-06、「DaiDaiオーディオ」ではなく「DaiDai」にしてほしいという指摘への対応）。
    data.supportsVideo = isVideo
    // CallKitは既定でhandleを暗号化した文字列へ変える（プラグインのgetEncryptHandle）。
    // 発信者の写真をCallKitの着信画面へ結び付ける為のINPersonは、CXHandleの値と
    // INPersonHandleの値が一致している必要があり、暗号化前の生のhandleのままにする。
    data.normalHandle = 1
    // 未指定だとプラグインのAVAudioSessionが`.default`モードのままになり、受話口の
    // 出力ゲインが`.voiceChat`/`.videoChat`より低い。物理音量を上げても相手の声が
    // ほとんど聞こえない不具合の原因だった（2026-12-09、あらじいのiPad9で確認）。
    data.audioSessionMode = isVideo ? "videoChat" : "voiceChat"
    data.missedNotificationSubtitle = "不在着信"
    data.missedNotificationCallbackText = "かけ直す"
    data.callingNotificationSubtitle = "発信中"
    data.callingNotificationHangupText = "終了"
    var extra = [String: Any]()
    for (key, value) in json {
      if let key = key as? String { extra[key] = value }
    }
    data.extra = extra as NSDictionary

    // DaiDaiを開いた状態（フォアグラウンド）で着信を受けた時は、Firestore経由の
    // アプリ内バナー（IncomingCallBannerOverlay等、Android・Webと共通の仕組み）が
    // 既に表示されるため、システムのCallKit画面は不要かつ二重表示で邪魔になる
    // （2026-12-06判明）。当初は「必ず報告してすぐ閉じる」対応にしたが、Apple自身が
    // この手法を推奨しておらず（https://developer.apple.com/forums/thread/128667）、
    // 実機でも二重表示が解消しなかった。フォアグラウンドの間はVoIPプッシュをCallKitへ
    // 一切報告せず、アプリ内バナーだけに任せる（2026-12-06、ユーザー判断）。
    let isForeground = UIApplication.shared.applicationState == .active
    if isForeground {
      completion()
      return
    }

    let present: () -> Void = {
      SwiftFlutterCallkitIncomingPlugin.sharedInstance?.showCallkitIncoming(data, fromPushKit: true) {
        completion()
      }
    }

    // 発信者のアイコンを、ロック画面の着信画面へ結び付ける試み（2026-12-06追加、実機で
    // 要確認）。CallKitは、ハンドルが一致するINPersonをIntentsへ事前に「寄贈」しておくと、
    // 一致した写真を着信画面の背景として使う場合がある（電話帳連携の仕組みを応用）。
    // 画像取得に時間を掛けすぎるとCallKitへの報告が遅れる為、短い期限を設ける。
    let iconUrlString = json["iconUrl"] as? String
    downloadImage(iconUrlString, timeout: 2.5) { image in
      self.donateIncomingCallIntent(
        handleValue: handle, callerName: callerName, image: image, isVideo: isVideo
      ) {
        present()
      }
    }
  }

  private func downloadImage(
    _ urlString: String?, timeout: TimeInterval, completion: @escaping (INImage?) -> Void
  ) {
    guard let urlString = urlString, !urlString.isEmpty, let url = URL(string: urlString) else {
      completion(nil)
      return
    }
    var didComplete = false
    let finish: (INImage?) -> Void = { image in
      if didComplete { return }
      didComplete = true
      completion(image)
    }
    let task = URLSession.shared.dataTask(with: url) { data, _, _ in
      guard let data = data else { finish(nil); return }
      finish(INImage(imageData: data))
    }
    task.resume()
    DispatchQueue.main.asyncAfter(deadline: .now() + timeout) {
      if !didComplete {
        task.cancel()
        finish(nil)
      }
    }
  }

  private func donateIncomingCallIntent(
    handleValue: String, callerName: String, image: INImage?, isVideo: Bool,
    completion: @escaping () -> Void
  ) {
    guard !handleValue.isEmpty, let image = image else {
      completion()
      return
    }
    let person = INPerson(
      personHandle: INPersonHandle(value: handleValue, type: .unknown),
      nameComponents: nil,
      displayName: callerName,
      image: image,
      contactIdentifier: nil,
      customIdentifier: nil
    )
    let intent = INStartCallIntent(
      callRecordFilter: nil,
      callRecordToCallBack: nil,
      audioRoute: .unknown,
      destinationType: .normal,
      contacts: [person],
      callCapability: isVideo ? .videoCall : .audioCall
    )
    let interaction = INInteraction(intent: intent, response: nil)
    interaction.direction = .incoming
    interaction.donate { _ in completion() }
  }
}

// MARK: - CallKitとWebRTCの音声セッションの受け渡し（2026-12-06追加）
//
// CallKitの着信画面（システムのバナー・ロック画面）から応答すると、2秒前後で通話が
// 強制的に切れる不具合が判明した。原因は、CallKitが通話中のAVAudioSessionを管理する
// 一方、flutter_webrtc（WebRTCのRTCAudioSession）も自動で同じAVAudioSessionを
// 構成・有効化しようとし、両者が競合していたこと（flutter_webrtcにはCallKit連携の
// 仕組みが元々無い）。`CallkitIncomingAppDelegate`に準拠すると、CallKitが音声
// セッションを有効化・無効化した瞬間に通知を受け取れる為、その間だけWebRTC側の
// 自動管理を止め（`useManualAudio`）、CallKitが有効化した同じセッションをWebRTCへ
// 明示的に渡す。通話が終わったら自動管理に戻し、CallKitを経由しない発信（現状の
// 発信側の実装）には影響しないようにする。
//
// この準拠により、CXAnswerCallAction/CXEndCallAction/タイムアウトの`action.fulfill()`も
// 自前で呼ぶ必要がある（準拠していない時はプラグイン側が自動で呼んでいた分）。
extension AppDelegate: CallkitIncomingAppDelegate {
  func onAccept(_ call: Call, _ action: CXAnswerCallAction) {
    // 診断用（2026-12-09）。Dart側の`[CALL]`ログとの前後関係を見る為。
    NSLog("[DaiDaiCall] onAccept")
    action.fulfill()
  }

  func onDecline(_ call: Call, _ action: CXEndCallAction) {
    action.fulfill()
  }

  func onEnd(_ call: Call, _ action: CXEndCallAction) {
    action.fulfill()
  }

  func onTimeOut(_ call: Call) {
  }

  func providerDidReset() {
  }

  func didActivateAudioSession(_ audioSession: AVAudioSession) {
    // 診断用（2026-12-09）。
    NSLog("[DaiDaiCall] didActivateAudioSession")
    let session = RTCAudioSession.sharedInstance()
    session.lockForConfiguration()
    session.useManualAudio = true
    session.isAudioEnabled = true
    session.unlockForConfiguration()
    session.audioSessionDidActivate(audioSession)
  }

  func didDeactivateAudioSession(_ audioSession: AVAudioSession) {
    // 診断用（2026-12-09）。
    NSLog("[DaiDaiCall] didDeactivateAudioSession")
    let session = RTCAudioSession.sharedInstance()
    session.audioSessionDidDeactivate(audioSession)
    session.lockForConfiguration()
    session.isAudioEnabled = false
    session.useManualAudio = false
    session.unlockForConfiguration()
  }
}

/// `callId`から、CallKitが要求するUUID形式の識別子を決定的に作る。同じ通話なら、着信・
/// 終了のどちらのVoIPプッシュでも同じ値になる（FirestoreのcallIdはUUID形式でない為）。
private func daidaiCallKitUUID(for callId: String) -> UUID {
  let digest = SHA256.hash(data: Foundation.Data("daidai-call:\(callId)".utf8))
  var bytes = Array(digest.prefix(16))
  bytes[6] = (bytes[6] & 0x0f) | 0x40
  bytes[8] = (bytes[8] & 0x3f) | 0x80
  let hex = bytes.map { String(format: "%02x", $0) }.joined()
  let formatted = "\(hex.prefix(8))-\(hex.dropFirst(8).prefix(4))-\(hex.dropFirst(12).prefix(4))-"
    + "\(hex.dropFirst(16).prefix(4))-\(hex.dropFirst(20))"
  return UUID(uuidString: formatted)!
}
