import AppKit
import Foundation

final class AppDelegate: NSObject, NSApplicationDelegate {
  private var statusBarController: StatusBarController?

  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.accessory)

    let context = AppContext.shared
    context.coordinator.start()
    statusBarController = StatusBarController(coordinator: context.coordinator)
  }
}
