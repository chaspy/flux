import Foundation

enum AppPhase: Equatable {
  case idle
  case recording
  case transcribing
}

enum TranscriptionProvider: String, CaseIterable, Codable, Identifiable {
  case gemini
  case azureWhisper

  var id: String { rawValue }

  var displayName: String {
    switch self {
    case .gemini:
      return "Gemini"
    case .azureWhisper:
      return "Azure OpenAI Whisper"
    }
  }
}

enum PasteOutcome: Equatable {
  case pasted
  case clipboardOnly(reason: String)
}

enum FluxError: LocalizedError {
  case microphonePermissionDenied
  case microphoneDeviceUnavailable
  case noActiveRecording
  case recordingStartFailed
  case hotKeyRegistrationFailed(OSStatus)
  case missingGeminiAPIKey
  case missingAzureAPIKey
  case missingAzureEndpoint
  case missingAzureDeployment
  case invalidAzureEndpoint
  case audioFileTooLarge(maxBytes: Int)
  case emptyTranscript
  case httpFailure(statusCode: Int, body: String)
  case unexpectedResponse
  case keychainError(status: OSStatus)

  var errorDescription: String? {
    switch self {
    case .microphonePermissionDenied:
      return "Microphone permission is required."
    case .microphoneDeviceUnavailable:
      return "No audio input device is available."
    case .noActiveRecording:
      return "No active recording session."
    case .recordingStartFailed:
      return "Failed to start recording."
    case .hotKeyRegistrationFailed(let status):
      return "Failed to register global hotkey. (OSStatus: \(status))"
    case .missingGeminiAPIKey:
      return "Gemini API key is missing."
    case .missingAzureAPIKey:
      return "Azure OpenAI API key is missing."
    case .missingAzureEndpoint:
      return "Azure OpenAI endpoint is missing."
    case .missingAzureDeployment:
      return "Azure deployment name is missing."
    case .invalidAzureEndpoint:
      return "Azure endpoint URL is invalid."
    case .audioFileTooLarge:
      return "Audio file is too large for inline upload (20MB limit)."
    case .emptyTranscript:
      return "Transcription result was empty."
    case .httpFailure(let statusCode, let body):
      return "HTTP request failed (\(statusCode)): \(body)"
    case .unexpectedResponse:
      return "Unexpected response format from transcription API."
    case .keychainError(let status):
      return "Keychain operation failed. (OSStatus: \(status))"
    }
  }
}
