import Foundation

@MainActor
final class AppContext {
  static let shared = AppContext()

  let settings: SettingsStore
  let accessibilityService: AccessibilityService
  let coordinator: FluxCoordinator

  private init() {
    let settings = SettingsStore()
    let accessibilityService = AccessibilityService()
    let recorder = RecorderService()
    let hotKeyManager = GlobalHotKeyManager()
    let clipboardService = ClipboardService()
    let pasteService = PasteService(accessibilityService: accessibilityService)
    let notificationService = NotificationService()

    self.settings = settings
    self.accessibilityService = accessibilityService
    self.coordinator = FluxCoordinator(
      settings: settings,
      recorder: recorder,
      hotKeyManager: hotKeyManager,
      clipboardService: clipboardService,
      pasteService: pasteService,
      notificationService: notificationService
    )
  }
}
