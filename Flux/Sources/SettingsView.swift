import SwiftUI

struct SettingsView: View {
  @ObservedObject var settings: SettingsStore
  @ObservedObject var coordinator: FluxCoordinator

  let accessibilityService: AccessibilityService

  @State private var geminiAPIKey: String = ""
  @State private var azureAPIKey: String = ""
  @State private var saveResultMessage: String = ""
  @State private var hasAccessibilityPermission: Bool = false

  var body: some View {
    Form {
      Section("Provider") {
        Picker("Transcriber", selection: $settings.selectedProvider) {
          ForEach(TranscriptionProvider.allCases) { provider in
            Text(provider.displayName).tag(provider)
          }
        }
        .pickerStyle(.segmented)
      }

      Section("Gemini") {
        SecureField("Gemini API Key", text: $geminiAPIKey)
        TextField("Model", text: $settings.geminiModel)
      }

      Section("Azure OpenAI Whisper") {
        SecureField("Azure OpenAI API Key", text: $azureAPIKey)
        TextField("Endpoint (https://...)", text: $settings.azureEndpoint)
        TextField("Deployment Name", text: $settings.azureDeployment)
        TextField("API Version", text: $settings.azureAPIVersion)
      }

      Section("Behavior") {
        Toggle("Auto paste after transcription (safe mode)", isOn: $settings.autoPasteEnabled)
        HStack {
          Text("Global shortcut")
          Spacer()
          Text("Option + Command + R")
            .foregroundStyle(.secondary)
        }
      }

      Section("Permissions") {
        HStack {
          Text("Accessibility")
          Spacer()
          Text(hasAccessibilityPermission ? "Granted" : "Not Granted")
            .foregroundStyle(hasAccessibilityPermission ? .green : .red)
        }

        HStack(spacing: 8) {
          Button("Request Accessibility Permission") {
            _ = accessibilityService.hasPermission(promptIfNeeded: true)
            refreshPermissionState()
          }
          Button("Open Accessibility Settings") {
            accessibilityService.openAccessibilitySettings()
          }
          Button("Open Microphone Settings") {
            accessibilityService.openMicrophoneSettings()
          }
          Button("Refresh") {
            refreshPermissionState()
          }
        }
      }

      Section {
        Button("Save API Keys") {
          saveAPIKeys()
        }

        if !saveResultMessage.isEmpty {
          Text(saveResultMessage)
            .foregroundStyle(.secondary)
        }

        if let error = coordinator.lastErrorMessage {
          Text(error)
            .foregroundStyle(.red)
        }
      }
    }
    .formStyle(.grouped)
    .onAppear {
      loadAPIKeys()
      refreshPermissionState()
    }
  }

  private func loadAPIKeys() {
    do {
      geminiAPIKey = try settings.geminiAPIKey()
      azureAPIKey = try settings.azureAPIKey()
    } catch {
      saveResultMessage = error.localizedDescription
    }
  }

  private func saveAPIKeys() {
    do {
      try settings.saveGeminiAPIKey(geminiAPIKey)
      try settings.saveAzureAPIKey(azureAPIKey)
      saveResultMessage = "Saved to Keychain"
    } catch {
      saveResultMessage = error.localizedDescription
    }
  }

  private func refreshPermissionState() {
    hasAccessibilityPermission = accessibilityService.hasPermission()
  }
}
