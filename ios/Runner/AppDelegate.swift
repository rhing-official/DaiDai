import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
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
    return result
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
