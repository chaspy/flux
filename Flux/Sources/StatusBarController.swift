import AppKit
import Combine
import Foundation

@MainActor
final class StatusBarController: NSObject {
  private let coordinator: FluxCoordinator
  private let statusItem: NSStatusItem

  private let menu = NSMenu()
  private let toggleRecordingItem = NSMenuItem(title: "Start Recording", action: #selector(toggleRecording), keyEquivalent: "")
  private let transcribeLastRecordingItem = NSMenuItem(title: "Transcribe Last Recording", action: #selector(transcribeLastRecording), keyEquivalent: "")
  private let settingsItem = NSMenuItem(title: "Settings...", action: #selector(openSettings), keyEquivalent: ",")
  private let quitItem = NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q")

  private var cancellables: Set<AnyCancellable> = []

  init(coordinator: FluxCoordinator) {
    self.coordinator = coordinator
    self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    super.init()

    configureMenu()
    bindState()
    updateAppearance(for: coordinator.phase)
  }

  private func configureMenu() {
    toggleRecordingItem.target = self
    transcribeLastRecordingItem.target = self
    settingsItem.target = self
    quitItem.target = self

    menu.addItem(toggleRecordingItem)
    menu.addItem(transcribeLastRecordingItem)
    menu.addItem(.separator())
    menu.addItem(settingsItem)
    menu.addItem(.separator())
    menu.addItem(quitItem)

    statusItem.menu = menu
  }

  private func bindState() {
    coordinator.$phase
      .receive(on: RunLoop.main)
      .sink { [weak self] phase in
        self?.updateAppearance(for: phase)
      }
      .store(in: &cancellables)

    coordinator.$lastRecordingURL
      .receive(on: RunLoop.main)
      .sink { [weak self] url in
        self?.transcribeLastRecordingItem.isEnabled = (url != nil)
      }
      .store(in: &cancellables)
  }

  private func updateAppearance(for phase: AppPhase) {
    guard let button = statusItem.button else { return }

    let symbolName: String
    switch phase {
    case .idle:
      toggleRecordingItem.title = "Start Recording"
      symbolName = "waveform"
      button.contentTintColor = nil
      transcribeLastRecordingItem.isEnabled = coordinator.lastRecordingURL != nil
    case .recording:
      toggleRecordingItem.title = "Stop Recording"
      symbolName = "record.circle.fill"
      button.contentTintColor = .systemRed
      transcribeLastRecordingItem.isEnabled = false
    case .transcribing:
      toggleRecordingItem.title = "Start Recording"
      symbolName = "arrow.up.circle"
      button.contentTintColor = .systemBlue
      transcribeLastRecordingItem.isEnabled = false
    }

    button.image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "Flux")
    button.image?.isTemplate = true
  }

  @objc
  private func toggleRecording() {
    Task { @MainActor in
      await coordinator.toggleRecording()
    }
  }

  @objc
  private func transcribeLastRecording() {
    Task { @MainActor in
      await coordinator.transcribeLastRecording()
    }
  }

  @objc
  private func openSettings() {
    NSApp.activate(ignoringOtherApps: true)
    NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
  }

  @objc
  private func quit() {
    NSApp.terminate(nil)
  }
}
