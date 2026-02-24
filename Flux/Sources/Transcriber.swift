import Foundation

protocol Transcriber {
  func transcribe(audioFileURL: URL) async throws -> String
}
