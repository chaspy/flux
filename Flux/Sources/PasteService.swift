import AppKit
import Foundation

final class PasteService {
  private let accessibilityService: AccessibilityService

  init(accessibilityService: AccessibilityService) {
    self.accessibilityService = accessibilityService
  }

  func pasteFromClipboardIfSafe(autoPasteEnabled: Bool) -> PasteOutcome {
    guard autoPasteEnabled else {
      return .clipboardOnly(reason: "Auto paste is disabled in settings.")
    }

    guard accessibilityService.hasPermission() else {
      return .clipboardOnly(reason: "Accessibility permission required to paste.")
    }

    guard accessibilityService.isFocusedElementEditableTextInput() else {
      return .clipboardOnly(reason: "Focused element is not an editable text input.")
    }

    guard sendCommandV() else {
      return .clipboardOnly(reason: "Failed to send Cmd+V event.")
    }

    return .pasted
  }

  private func sendCommandV() -> Bool {
    guard let source = CGEventSource(stateID: .combinedSessionState) else {
      return false
    }

    let keyCodeForV: CGKeyCode = 9

    guard
      let keyDown = CGEvent(keyboardEventSource: source, virtualKey: keyCodeForV, keyDown: true),
      let keyUp = CGEvent(keyboardEventSource: source, virtualKey: keyCodeForV, keyDown: false)
    else {
      return false
    }

    keyDown.flags = .maskCommand
    keyUp.flags = .maskCommand

    keyDown.post(tap: .cghidEventTap)
    keyUp.post(tap: .cghidEventTap)
    return true
  }
}
