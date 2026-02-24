import AVFoundation
import Foundation

final class RecorderService: NSObject {
  private var recorder: AVAudioRecorder?

  var isRecording: Bool {
    recorder?.isRecording == true
  }

  func requestMicrophonePermission() async -> Bool {
    switch AVCaptureDevice.authorizationStatus(for: .audio) {
    case .authorized:
      return true
    case .notDetermined:
      return await withCheckedContinuation { continuation in
        AVCaptureDevice.requestAccess(for: .audio) { granted in
          continuation.resume(returning: granted)
        }
      }
    case .denied, .restricted:
      return false
    @unknown default:
      return false
    }
  }

  func startRecording() throws -> URL {
    guard AVCaptureDevice.default(for: .audio) != nil else {
      throw FluxError.microphoneDeviceUnavailable
    }

    let recordingURL = try makeRecordingURL()
    let settings: [String: Any] = [
      AVFormatIDKey: Int(kAudioFormatLinearPCM),
      AVSampleRateKey: 16_000,
      AVNumberOfChannelsKey: 1,
      AVLinearPCMBitDepthKey: 16,
      AVLinearPCMIsBigEndianKey: false,
      AVLinearPCMIsFloatKey: false,
      AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
    ]

    recorder = try AVAudioRecorder(url: recordingURL, settings: settings)
    guard recorder?.record() == true else {
      throw FluxError.recordingStartFailed
    }
    return recordingURL
  }

  func stopRecording() throws -> URL {
    guard let recorder, recorder.isRecording else {
      throw FluxError.noActiveRecording
    }

    recorder.stop()
    self.recorder = nil
    return recorder.url
  }

  private func makeRecordingURL() throws -> URL {
    let cachesDirectory = try FileManager.default.url(
      for: .cachesDirectory,
      in: .userDomainMask,
      appropriateFor: nil,
      create: true
    )
    let directory = cachesDirectory.appendingPathComponent("Flux/Recordings", isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

    let formatter = DateFormatter()
    formatter.dateFormat = "yyyyMMdd-HHmmss"
    let filename = "flux-\(formatter.string(from: Date())).wav"
    return directory.appendingPathComponent(filename)
  }
}
