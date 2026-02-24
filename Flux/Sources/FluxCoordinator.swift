import Foundation

@MainActor
final class FluxCoordinator: ObservableObject {
  @Published private(set) var phase: AppPhase = .idle
  @Published private(set) var lastErrorMessage: String?
  @Published private(set) var lastRecordingURL: URL?

  private let settings: SettingsStore
  private let recorder: RecorderService
  private let hotKeyManager: GlobalHotKeyManager
  private let clipboardService: ClipboardService
  private let pasteService: PasteService
  private let notificationService: NotificationService

  init(
    settings: SettingsStore,
    recorder: RecorderService,
    hotKeyManager: GlobalHotKeyManager,
    clipboardService: ClipboardService,
    pasteService: PasteService,
    notificationService: NotificationService
  ) {
    self.settings = settings
    self.recorder = recorder
    self.hotKeyManager = hotKeyManager
    self.clipboardService = clipboardService
    self.pasteService = pasteService
    self.notificationService = notificationService
  }

  func start() {
    do {
      try hotKeyManager.register { [weak self] in
        Task { @MainActor in
          await self?.toggleRecording()
        }
      }
    } catch {
      handleError(error)
    }
  }

  func toggleRecording() async {
    switch phase {
    case .idle:
      await startRecording()
    case .recording:
      await stopRecordingAndTranscribe()
    case .transcribing:
      break
    }
  }

  func startRecording() async {
    guard phase == .idle else { return }

    let hasPermission = await recorder.requestMicrophonePermission()
    guard hasPermission else {
      handleError(FluxError.microphonePermissionDenied)
      return
    }

    do {
      _ = try recorder.startRecording()
      phase = .recording
      lastErrorMessage = nil
      notificationService.notify(title: "Flux", body: "Recording started")
    } catch {
      handleError(error)
    }
  }

  func stopRecordingAndTranscribe() async {
    guard phase == .recording else { return }

    do {
      let audioURL = try recorder.stopRecording()
      lastRecordingURL = audioURL
      phase = .transcribing
      notificationService.notify(title: "Flux", body: "Transcribing...")

      let transcript = try await transcribe(audioURL: audioURL)
      clipboardService.write(transcript)

      let pasteOutcome = pasteService.pasteFromClipboardIfSafe(autoPasteEnabled: settings.autoPasteEnabled)
      switch pasteOutcome {
      case .pasted:
        notificationService.notify(title: "Flux", body: "Transcript copied and pasted")
      case .clipboardOnly(let reason):
        notificationService.notify(title: "Flux", body: "Transcript copied to clipboard. \(reason)")
      }

      phase = .idle
      lastErrorMessage = nil
    } catch {
      handleError(error)
    }
  }

  func transcribeLastRecording() async {
    guard phase == .idle else { return }
    guard let lastRecordingURL else {
      handleError(FluxError.noActiveRecording)
      return
    }

    phase = .transcribing
    do {
      let transcript = try await transcribe(audioURL: lastRecordingURL)
      clipboardService.write(transcript)
      let pasteOutcome = pasteService.pasteFromClipboardIfSafe(autoPasteEnabled: settings.autoPasteEnabled)
      switch pasteOutcome {
      case .pasted:
        notificationService.notify(title: "Flux", body: "Last recording transcribed and pasted")
      case .clipboardOnly(let reason):
        notificationService.notify(title: "Flux", body: "Last recording copied. \(reason)")
      }
      phase = .idle
      self.lastErrorMessage = nil
    } catch {
      handleError(error)
    }
  }

  private func transcribe(audioURL: URL) async throws -> String {
    let transcriber = try TranscriberFactory.makeTranscriber(settings: settings)
    return try await transcriber.transcribe(audioFileURL: audioURL)
  }

  private func handleError(_ error: Error) {
    phase = .idle

    let message: String
    if let localizedError = error as? LocalizedError, let description = localizedError.errorDescription {
      message = description
    } else {
      message = error.localizedDescription
    }

    lastErrorMessage = message
    notificationService.notify(title: "Flux Error", body: message)
  }
}
