import Foundation

struct GeminiTranscriber: Transcriber {
  private let apiKey: String
  private let model: String
  private let session: URLSession
  private let maxInlineBytes = 20 * 1024 * 1024

  init(apiKey: String, model: String, session: URLSession = .shared) {
    self.apiKey = apiKey
    self.model = model
    self.session = session
  }

  func transcribe(audioFileURL: URL) async throws -> String {
    let data = try Data(contentsOf: audioFileURL)
    guard data.count <= maxInlineBytes else {
      throw FluxError.audioFileTooLarge(maxBytes: maxInlineBytes)
    }

    let base64Audio = data.base64EncodedString()
    let endpoint = "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent"
    guard let url = URL(string: endpoint) else {
      throw FluxError.unexpectedResponse
    }

    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")

    let body: [String: Any] = [
      "contents": [
        [
          "parts": [
            ["text": "Generate a transcript of the speech. Output only the transcript text."],
            [
              "inlineData": [
                "mimeType": "audio/wav",
                "data": base64Audio
              ]
            ]
          ]
        ]
      ]
    ]

    request.httpBody = try JSONSerialization.data(withJSONObject: body)

    let (responseData, response) = try await session.data(for: request)
    guard let httpResponse = response as? HTTPURLResponse else {
      throw FluxError.unexpectedResponse
    }

    guard (200..<300).contains(httpResponse.statusCode) else {
      let bodyText = String(data: responseData, encoding: .utf8) ?? "<no body>"
      throw FluxError.httpFailure(statusCode: httpResponse.statusCode, body: bodyText)
    }

    let decoded = try JSONDecoder().decode(GeminiResponse.self, from: responseData)
    let transcript = decoded.candidates?
      .compactMap { $0.content?.parts?.compactMap(\.text).joined(separator: "\n") }
      .first?
      .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

    guard !transcript.isEmpty else {
      throw FluxError.emptyTranscript
    }
    return transcript
  }
}

private struct GeminiResponse: Decodable {
  let candidates: [GeminiCandidate]?
}

private struct GeminiCandidate: Decodable {
  let content: GeminiContent?
}

private struct GeminiContent: Decodable {
  let parts: [GeminiPart]?
}

private struct GeminiPart: Decodable {
  let text: String?
}
