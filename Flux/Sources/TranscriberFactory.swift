import Foundation

enum TranscriberFactory {
  @MainActor
  static func makeTranscriber(settings: SettingsStore) throws -> any Transcriber {
    switch settings.selectedProvider {
    case .gemini:
      let apiKey = try settings.geminiAPIKey().trimmingCharacters(in: .whitespacesAndNewlines)
      guard !apiKey.isEmpty else {
        throw FluxError.missingGeminiAPIKey
      }
      return GeminiTranscriber(apiKey: apiKey, model: settings.geminiModel)

    case .azureWhisper:
      let apiKey = try settings.azureAPIKey().trimmingCharacters(in: .whitespacesAndNewlines)
      guard !apiKey.isEmpty else {
        throw FluxError.missingAzureAPIKey
      }

      let endpoint = settings.azureEndpoint.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !endpoint.isEmpty else {
        throw FluxError.missingAzureEndpoint
      }

      let deployment = settings.azureDeployment.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !deployment.isEmpty else {
        throw FluxError.missingAzureDeployment
      }

      let apiVersion = settings.azureAPIVersion.trimmingCharacters(in: .whitespacesAndNewlines)
      return AzureWhisperTranscriber(
        endpoint: endpoint,
        deployment: deployment,
        apiVersion: apiVersion.isEmpty ? "2024-02-01" : apiVersion,
        apiKey: apiKey
      )
    }
  }
}
