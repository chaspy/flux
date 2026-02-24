import AppKit
import ApplicationServices
import Foundation

final class AccessibilityService {
  func hasPermission(promptIfNeeded: Bool = false) -> Bool {
    if promptIfNeeded {
      let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
      return AXIsProcessTrustedWithOptions(options)
    }
    return AXIsProcessTrusted()
  }

  func openAccessibilitySettings() {
    guard
      let url = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
      )
    else {
      return
    }
    NSWorkspace.shared.open(url)
  }

  func openMicrophoneSettings() {
    guard
      let url = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone"
      )
    else {
      return
    }
    NSWorkspace.shared.open(url)
  }

  func isFocusedElementEditableTextInput() -> Bool {
    guard hasPermission() else { return false }

    let systemWide = AXUIElementCreateSystemWide()
    var focusedValue: CFTypeRef?
    let focusedStatus = AXUIElementCopyAttributeValue(
      systemWide,
      kAXFocusedUIElementAttribute as CFString,
      &focusedValue
    )

    guard focusedStatus == .success, let focusedValue else { return false }
    guard CFGetTypeID(focusedValue) == AXUIElementGetTypeID() else { return false }

    let element = unsafeBitCast(focusedValue, to: AXUIElement.self)

    var editableValue: CFTypeRef?
    let editableStatus = AXUIElementCopyAttributeValue(
      element,
      "AXEditable" as CFString,
      &editableValue
    )

    guard
      editableStatus == .success,
      let editableNumber = editableValue as? NSNumber,
      editableNumber.boolValue
    else {
      return false
    }

    var selectedRangeValue: CFTypeRef?
    let selectedRangeStatus = AXUIElementCopyAttributeValue(
      element,
      kAXSelectedTextRangeAttribute as CFString,
      &selectedRangeValue
    )

    if selectedRangeStatus == .success {
      return true
    }

    var isSettable = DarwinBoolean(false)
    let settableStatus = AXUIElementIsAttributeSettable(
      element,
      kAXSelectedTextRangeAttribute as CFString,
      &isSettable
    )

    return settableStatus == .success && isSettable.boolValue
  }
}
