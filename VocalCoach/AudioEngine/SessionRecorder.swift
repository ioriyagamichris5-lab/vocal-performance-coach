import Accelerate
import AVFAudio
import AVFoundation
import Foundation
import OSLog

/// Writes uncompressed PCM audio and maintains the event timeline for one take.
///
/// Every mutable property is protected by `lock`, so the recorder can be used
/// from the analysis queue while the main thread inspects it.
final class SessionRecorder: @unchecked Sendable {
    private struct WaveformBucket {
        let time: TimeInterval
        let peak: Float
    }

    private let fileManager = FileManager.default
    private let lock = NSLock()
    private let handlerLock = NSLock()
    private var errorHandler: (@MainActor @Sendable () -> Void)?
    private var audioFile: AVAudioFile?
    private var sampleRate: Double = 48_000
    private var writtenFrames: AVAudioFramePosition = 0
    private var sessionID: UUID?
    private var audioURL: URL?
    private var synchronizedEvents: [VocalEvent] = []
    private var waveformBuckets: [WaveformBucket] = []
    private var startedAt: Date?
    private var writeError: Error?

    /// Called on the main actor when the WAV writer fails.
    var onError: (@MainActor @Sendable () -> Void)? {
        get {
            handlerLock.lock()
            defer { handlerLock.unlock() }
            return errorHandler
        }
        set {
            handlerLock.lock()
            errorHandler = newValue
            handlerLock.unlock()
        }
    }

    func begin(sessionID: UUID, sampleRate: Double) throws {
        lock.lock()
        defer { lock.unlock() }

        self.sessionID = sessionID
        self.sampleRate = sampleRate
        writtenFrames = 0
        synchronizedEvents.removeAll(keepingCapacity: true)
        waveformBuckets.removeAll(keepingCapacity: true)
        startedAt = Date()
        writeError = nil

        let directory = try recordingsDirectory()
        let url = directory.appendingPathComponent("\(sessionID.uuidString).wav")
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false
        ]

        let file = try AVAudioFile(
            forWriting: url,
            settings: settings,
            commonFormat: .pcmFormatFloat32,
            interleaved: false
        )
        audioFile = file
        audioURL = url
    }

    func append(buffer: AVAudioPCMBuffer, timestamp: TimeInterval) {
        lock.lock()
        defer { lock.unlock() }

        guard let audioFile else { return }
        do {
            try audioFile.write(from: buffer)
            writtenFrames += AVAudioFramePosition(buffer.frameLength)

            var peak: Float = 0
            if let samples = buffer.floatChannelData?[0], buffer.frameLength > 0 {
                vDSP_maxmgv(samples, 1, &peak, vDSP_Length(buffer.frameLength))
            }
            let centerTime = timestamp + Double(buffer.frameLength) / (2 * sampleRate)
            waveformBuckets.append(WaveformBucket(time: centerTime, peak: min(peak, 1)))

            if waveformBuckets.count > 20_000 {
                waveformBuckets = mergeWaveformBuckets(waveformBuckets)
            }
        } catch {
            writeError = error
            let logger = Logger(
                subsystem: "com.vocalcoach.performance",
                category: "SessionRecorder"
            )
            logger.error("WAV write failed: \(error.localizedDescription, privacy: .public)")
            Task { @MainActor [weak self] in
                self?.onError?()
            }
        }
    }

    func append(event: VocalEvent) {
        lock.lock()
        defer { lock.unlock() }
        synchronizedEvents.append(event)
    }

    func finish(name: String, metrics: SessionMetrics) throws -> VocalSession {
        lock.lock()
        defer { lock.unlock() }

        if let writeError {
            throw writeError
        }
        guard let sessionID, let audioURL else {
            throw CocoaError(.fileNoSuchFile)
        }

        let duration = Double(writtenFrames) / sampleRate

        // Closing the file finalises the RIFF header before the take is persisted.
        audioFile = nil

        return VocalSession(
            id: sessionID,
            name: name,
            createdAt: startedAt ?? Date(),
            duration: duration,
            audioFileName: audioURL.lastPathComponent,
            events: synchronizedEvents.sorted { $0.timestamp < $1.timestamp },
            metrics: metrics,
            waveform: resampledWaveform(duration: duration)
        )
    }

    /// Discards the take and removes the partially written WAV file.
    func abort() {
        lock.lock()
        defer { lock.unlock() }

        audioFile = nil
        if let audioURL, fileManager.fileExists(atPath: audioURL.path) {
            try? fileManager.removeItem(at: audioURL)
        }
        sessionID = nil
        self.audioURL = nil
        writtenFrames = 0
        synchronizedEvents.removeAll()
        waveformBuckets.removeAll()
        startedAt = nil
    }

    func reset() {
        lock.lock()
        defer { lock.unlock() }
        audioFile = nil
        sessionID = nil
        audioURL = nil
        writtenFrames = 0
        synchronizedEvents.removeAll()
        waveformBuckets.removeAll()
        startedAt = nil
    }

    private func recordingsDirectory() throws -> URL {
        let documents = try fileManager.url(
            for: .documentDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = documents
            .appendingPathComponent("VocalCoach", isDirectory: true)
            .appendingPathComponent("Recordings", isDirectory: true)

        try fileManager.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        return directory
    }

    /// Halves the resolution of the envelope while keeping every bucket's timing.
    private func mergeWaveformBuckets(_ buckets: [WaveformBucket]) -> [WaveformBucket] {
        var merged: [WaveformBucket] = []
        merged.reserveCapacity(buckets.count / 2)

        var index = 0
        while index < buckets.count {
            let next = min(index + 2, buckets.count)
            var peak = buckets[index].peak
            var time = buckets[index].time
            for bucketIndex in (index + 1)..<next {
                peak = max(peak, buckets[bucketIndex].peak)
                time = buckets[bucketIndex].time
            }
            merged.append(WaveformBucket(time: time, peak: peak))
            index = next
        }

        return merged
    }

    /// Builds an evenly spaced envelope so the waveform stays aligned with the
    /// timestamped issue markers of the take.
    private func resampledWaveform(duration: TimeInterval) -> [Float] {
        guard duration > 0, !waveformBuckets.isEmpty else { return [] }

        let targetCount = max(60, min(1_500, Int(duration * 30)))
        var samples = [Float](repeating: 0, count: targetCount)
        var bucketIndex = 0

        for outputIndex in 0..<targetCount {
            let time = (Double(outputIndex) + 0.5) / Double(targetCount) * duration
            while bucketIndex + 1 < waveformBuckets.count,
                  waveformBuckets[bucketIndex + 1].time <= time {
                bucketIndex += 1
            }
            samples[outputIndex] = waveformBuckets[bucketIndex].peak
        }

        return samples
    }
}
