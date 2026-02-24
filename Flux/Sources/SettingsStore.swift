import Foundation

@MainActor
final class SettingsStore: ObservableObject {
  private enum DefaultsKey {
    static let provider = "settings.provider"
    static let geminiModel = "settings.geminiModel"
    static let azureEndpoint = "settings.azureEndpoint"
    static let azureDeployment = "settings.azureDeployment"
    static let azureAPIVersion = "settings.azureAPIVersion"
    static let autoPasteEnabled = "settings.autoPasteEnabled"
  }

  private enum KeychainKey {
    static let geminiAPIKey = "credential.geminiAPIKey"
    static let azureAPIKey = "credential.azureAPIKey"
  }

  @Published var selectedProvider: TranscriptionProvider { didSet { persist() } }
  @Published var geminiModel: String { didSet { persist() } }
  @Published var azureEndpoint: String { didSet { persist() } }
  @Published var azureDeployment: String { didSet { persist() } }
  @Published var azureAPIVersion: String { didSet { persist() } }
  @Published var autoPasteEnabled: Bool { didSet { persist() } }

  private let defaults: UserDefaults
  private let keychain: KeychainService

  init(defaults: UserDefaults = .standard, keychain: KeychainService = .shared) {
    self.defaults = defaults
    self.keychain = keychain

    let providerRaw = defaults.string(forKey: DefaultsKey.provider) ?? TranscriptionProvider.gemini.rawValue
    self.selectedProvider = TranscriptionProvider(rawValue: providerRaw) ?? .gemini
    self.geminiModel = defaults.string(forKey: DefaultsKey.geminiModel) ?? "gemini-2.0-flash"
    self.azureEndpoint = defaults.string(forKey: DefaultsKey.azureEndpoint) ?? ""
    self.azureDeployment = defaults.string(forKey: DefaultsKey.azureDeployment) ?? ""
    self.azureAPIVersion = defaults.string(forKey: DefaultsKey.azureAPIVersion) ?? "2024-02-01"
    if defaults.object(forKey: DefaultsKey.autoPasteEnabled) == nil {
      self.autoPasteEnabled = true
    } else {
      self.autoPasteEnabled = defaults.bool(forKey: DefaultsKey.autoPasteEnabled)
    }
  }

  func geminiAPIKey() throws -> String {
    try keychain.get(KeychainKey.geminiAPIKey) ?? ""
  }

  func azureAPIKey() throws -> String {
    try keychain.get(KeychainKey.azureAPIKey) ?? ""
  }

  func saveGeminiAPIKey(_ value: String) throws {
    let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.isEmpty {
      try keychain.delete(KeychainKey.geminiAPIKey)
    } else {
      try keychain.set(trimmed, for: KeychainKey.geminiAPIKey)
    }
  }

  func saveAzureAPIKey(_ value: String) throws {
    let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.isEmpty {
      try keychain.delete(KeychainKey.azureAPIKey)
    } else {
      try keychain.set(trimmed, for: KeychainKey.azureAPIKey)
    }
  }

  private func persist() {
    defaults.set(selectedProvider.rawValue, forKey: DefaultsKey.provider)
    defaults.set(geminiModel.trimmingCharacters(in: .whitespacesAndNewlines), forKey: DefaultsKey.geminiModel)
    defaults.set(azureEndpoint.trimmingCharacters(in: .whitespacesAndNewlines), forKey: DefaultsKey.azureEndpoint)
    defaults.set(azureDeployment.trimmingCharacters(in: .whitespacesAndNewlines), forKey: DefaultsKey.azureDeployment)
    defaults.set(azureAPIVersion.trimmingCharacters(in: .whitespacesAndNewlines), forKey: DefaultsKey.azureAPIVersion)
    defaults.set(autoPasteEnabled, forKey: DefaultsKey.autoPasteEnabled)
  }
}
