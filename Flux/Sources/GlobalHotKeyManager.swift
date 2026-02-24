import Carbon
import Foundation

final class GlobalHotKeyManager {
  struct Shortcut {
    let keyCode: UInt32
    let modifiers: UInt32
  }

  static let defaultShortcut = Shortcut(
    keyCode: UInt32(kVK_ANSI_R),
    modifiers: UInt32(optionKey | cmdKey)
  )

  private let hotKeyID = EventHotKeyID(signature: OSType(0x464C5558), id: 1)
  private var hotKeyRef: EventHotKeyRef?
  private var eventHandlerRef: EventHandlerRef?
  private var callback: (() -> Void)?

  func register(shortcut: Shortcut = defaultShortcut, onPressed: @escaping () -> Void) throws {
    callback = onPressed

    var eventSpec = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard),
      eventKind: UInt32(kEventHotKeyPressed)
    )

    let userData = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

    let handlerStatus = InstallEventHandler(
      GetApplicationEventTarget(),
      { _, eventRef, userData in
        guard let eventRef, let userData else { return noErr }
        let manager = Unmanaged<GlobalHotKeyManager>.fromOpaque(userData).takeUnretainedValue()
        manager.handleHotKey(eventRef: eventRef)
        return noErr
      },
      1,
      &eventSpec,
      userData,
      &eventHandlerRef
    )

    guard handlerStatus == noErr else {
      throw FluxError.hotKeyRegistrationFailed(handlerStatus)
    }

    var hotKeyRef: EventHotKeyRef?
    let registerStatus = RegisterEventHotKey(
      shortcut.keyCode,
      shortcut.modifiers,
      hotKeyID,
      GetApplicationEventTarget(),
      0,
      &hotKeyRef
    )

    guard registerStatus == noErr, let hotKeyRef else {
      throw FluxError.hotKeyRegistrationFailed(registerStatus)
    }

    self.hotKeyRef = hotKeyRef
  }

  deinit {
    if let hotKeyRef {
      UnregisterEventHotKey(hotKeyRef)
    }
    if let eventHandlerRef {
      RemoveEventHandler(eventHandlerRef)
    }
  }

  private func handleHotKey(eventRef: EventRef) {
    var eventHotKeyID = EventHotKeyID()
    let status = GetEventParameter(
      eventRef,
      EventParamName(kEventParamDirectObject),
      EventParamType(typeEventHotKeyID),
      nil,
      MemoryLayout<EventHotKeyID>.size,
      nil,
      &eventHotKeyID
    )

    guard status == noErr else { return }
    guard eventHotKeyID.signature == hotKeyID.signature && eventHotKeyID.id == hotKeyID.id else {
      return
    }

    callback?()
  }
}
