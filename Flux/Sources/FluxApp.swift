import SwiftUI

@main
struct FluxApp: App {
  @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

  var body: some Scene {
    Settings {
      SettingsView(
        settings: AppContext.shared.settings,
        coordinator: AppContext.shared.coordinator,
        accessibilityService: AppContext.shared.accessibilityService
      )
      .frame(width: 560)
      .padding()
    }
  }
}
