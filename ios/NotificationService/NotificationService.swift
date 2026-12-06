import UIKit
import UserNotifications

class NotificationService: UNNotificationServiceExtension {
  var contentHandler: ((UNNotificationContent) -> Void)?
  var bestAttemptContent: UNMutableNotificationContent?

  override func didReceive(
    _ request: UNNotificationRequest,
    withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
  ) {
    self.contentHandler = contentHandler
    let content =
      (request.content.mutableCopy() as? UNMutableNotificationContent) ?? UNMutableNotificationContent()
    bestAttemptContent = content

    guard
      let previewUrlString = request.content.userInfo["previewUrl"] as? String,
      !previewUrlString.isEmpty,
      let previewUrl = URL(string: previewUrlString)
    else {
      contentHandler(content)
      return
    }

    let task = URLSession.shared.downloadTask(with: previewUrl) { [weak self] location, _, _ in
      guard let self = self, let content = self.bestAttemptContent else { return }
      defer { self.contentHandler?(content) }
      guard let location = location else { return }

      // UNNotificationAttachmentはJPEG/PNG/GIF等のみ対応でWebPを受け付けない
      // （ぺったん・独自絵文字はWebPで保存される為、2026-12-06判明）。元の形式に関わらず
      // 一度UIImageへ復号してPNGへ書き出すことで、形式差を気にせず添付できるようにする。
      let tempDir = location.deletingLastPathComponent()
      guard
        let data = try? Data(contentsOf: location),
        let image = UIImage(data: data),
        let pngData = image.pngData()
      else {
        // 復号に失敗した場合は、元のファイルのまま添付を試す（最後の手段）。
        let fallback = tempDir.appendingPathComponent(
          "\(ProcessInfo.processInfo.globallyUniqueString).\(previewUrl.pathExtension.isEmpty ? "jpg" : previewUrl.pathExtension)"
        )
        if let attachment = try? { () -> UNNotificationAttachment in
          try FileManager.default.moveItem(at: location, to: fallback)
          return try UNNotificationAttachment(identifier: "preview", url: fallback, options: nil)
        }() {
          content.attachments = [attachment]
        }
        return
      }

      let destination = tempDir.appendingPathComponent(
        "\(ProcessInfo.processInfo.globallyUniqueString).png"
      )
      do {
        try pngData.write(to: destination)
        let attachment = try UNNotificationAttachment(
          identifier: "preview",
          url: destination,
          options: nil
        )
        content.attachments = [attachment]
      } catch {
        // 添付に失敗しても、文字だけのアラートは表示させる。
      }
    }
    task.resume()
  }

  override func serviceExtensionTimeWillExpire() {
    // ダウンロードが間に合わなかった場合も、アラート自体は必ず表示する。
    if let contentHandler = contentHandler, let bestAttemptContent = bestAttemptContent {
      contentHandler(bestAttemptContent)
    }
  }
}
