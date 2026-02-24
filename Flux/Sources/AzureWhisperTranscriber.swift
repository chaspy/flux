import Foundation

struct AzureWhisperTranscriber: Transcriber {
  private let endpoint: String
  private let deployment: String
  private let apiVersion: String
  private let apiKey: String
  private let session: URLSession

  init(
    endpoint: String,
    deployment: String,
    apiVersion: String,
    apiKey: String,
    session: URLSession = .shared
  ) {
    self.endpoint = endpoint
    self.deployment = deployment
    self.apiVersion = apiVersion
    self.apiKey = apiKey
    self.session = session
  }

  func transcribe(audioFileURL: URL) async throws -> String {
    let endpointURL = try makeEndpointURL()
    let boundary = "Boundary-\(UUID().uuidString)"

    var request = URLRequest(url: endpointURL)
    request.httpMethod = "POST"
    request.setValue(apiKey, forHTTPHeaderField: "api-key")
    request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

    let body = try makeBody(audioFileURL: audioFileURL, boundary: boundary)
    request.httpBody = body

    let (responseData, response) = try await session.data(for: request)
    guard let httpResponse = response as? HTTPURLResponse else {
      throw FluxError.unexpectedResponse
    }

    guard (200..<300).contains(httpResponse.statusCode) else {
      let bodyText = String(data: responseData, encoding: .utf8) ?? "<no body>"
      throw FluxError.httpFailure(statusCode: httpResponse.statusCode, body: bodyText)
    }

    let decoded = try JSONDecoder().decode(AzureWhisperResponse.self, from: responseData)
    let transcript = decoded.text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !transcript.isEmpty else {
      throw FluxError.emptyTranscript
    }
    return transcript
  }

  private func makeEndpointURL() throws -> URL {
    let trimmed = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { throw FluxError.missingAzureEndpoint }

    let normalized = trimmed.hasSuffix("/") ? String(trimmed.dropLast()) : trimmed
    let urlString = "\(normalized)/openai/deployments/\(deployment)/audio/transcriptions?api-version=\(apiVersion)"
    guard let url = URL(string: urlString) else {
      throw FluxError.invalidAzureEndpoint
    }
    return url
  }

  private func makeBody(audioFileURL: URL, boundary: String) throws -> Data {
    let fileData = try Data(contentsOf: audioFileURL)
    var body = Data()

    let filename = audioFileURL.lastPathComponent
    body.append("--\(boundary)\r\n")
    body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(filename)\"\r\n")
    body.append("Content-Type: audio/wav\r\n\r\n")
    body.append(fileData)
    body.append("\r\n")
    body.append("--\(boundary)--\r\n")

    return body
  }
}

private struct AzureWhisperResponse: Decodable {
  let text: String
}

private extension Data {
  mutating func append(_ string: String) {
    if let data = string.data(using: .utf8) {
      append(data)
    }
  }
}
