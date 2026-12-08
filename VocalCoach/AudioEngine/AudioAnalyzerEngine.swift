import AVFAudio
import AVFoundation
import Foundation

enum AudioAnalyzerError: Error {
    case inputUnavailable
    case sessionConfigurationFailed
    case engineStartFailed
    case routeChanged
    case interrupted
}

/// Owns the microphone graph and serializes all DSP work away from the realtime
/// audio callback. The analysis queue preserves sample and event ordering.
///
/// All mutable analysis state is confined to `analysisQueue`; the public surface
/// is only touched from the main thread.
final class AudioAnalyzerEngine: @unchecked Sendable {
    typealias FrameHandler = @MainActor @Sendable (AnalysisFrame) -> Void
    typealias EventHandler = @MainActor @Sendable (VocalEvent) -> Void
    typealias ErrorHandler = @MainActor @Sendable (AudioAnalyzerError) -> Void

    // Handlers are assigned from the main thread and read from the analysis
    // queue, so they are guarded by a lock instead of being plain stored
    // properties on an otherwise unsynchronised class.
    private let handlerLock = NSLock()
    private var frameHandler: FrameHandler?
    private var eventHandler: EventHandler?
    private var errorHandler: ErrorHandler?

    var onFrame: FrameHandler? {
        get { withHandlerLock { frameHandler } }
        set { withHandlerLock { frameHandler = newValue } }
    }

    var onEvent: EventHandler? {
        get { withHandlerLock { eventHandler } }
        set { withHandlerLock { eventHandler = newValue } }
    }

    var onError: ErrorHandler? {
        get { withHandlerLock { errorHandler } }
        set { withHandlerLock { errorHandler = newValue } }
    }

    private let engine = AVAudioEngine()
    private let recorder: SessionRecorder
    private let analysisQueue = DispatchQueue(
        label: "com.vocalcoach.realtime-analysis",
        qos: .userInitiated
    )
    private let stateLock = NSLock()
    private var acceptsBuffers = false

    // `analyzer` and `processedDuration` are only touched on `analysisQueue`.
    private var analyzer: RealtimeVocalAnalyzer?
    private var processedDuration: TimeInterval = 0

    // The remaining properties belong to the main thread.
    private var sampleRate: Double = 48_000
    private var isPrepared = false
    private var isStarted = false
    private var notificationTokens: [NSObjectProtocol] = []
    private var lastConfiguredStrain: Double?
    private var lastConfiguredRushing: Double?

    init(recorder: SessionRecorder) {
        self.recorder = recorder
    }

    static func requestMicrophonePermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    /// Configures the session and installs the input tap without starting audio.
    /// The returned sample rate is used for the WAV writer.
    func prepare() throws -> Double {
        guard !isPrepared else {
            return sampleRate
        }

        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(
                .playAndRecord,
                mode: .measurement,
                options: audioSessionCategoryOptions
            )
            try session.setPreferredSampleRate(48_000)
            try session.setPreferredIOBufferDuration(0.005)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            throw AudioAnalyzerError.sessionConfigurationFailed
        }

        let inputNode = engine.inputNode
        var inputFormat = inputNode.outputFormat(forBus: 0)
        if inputFormat.sampleRate <= 0 || inputFormat.channelCount == 0 {
            inputFormat = inputNode.inputFormat(forBus: 0)
        }
        guard inputFormat.sampleRate > 0, inputFormat.channelCount > 0 else {
            throw AudioAnalyzerError.inputUnavailable
        }

        sampleRate = inputFormat.sampleRate
        let expectedSampleRate = sampleRate

        // The thresholds the user picked are applied to the freshly created
        // analyzer, so a take never runs with the built-in defaults.
        let configuredStrain = lastConfiguredStrain
        let configuredRushing = lastConfiguredRushing

        analysisQueue.sync {
            let analyzer = RealtimeVocalAnalyzer(sampleRate: inputFormat.sampleRate)
            if let configuredStrain {
                analyzer.strainThreshold = configuredStrain
            }
            if let configuredRushing {
                analyzer.rushingSensitivity = configuredRushing
            }
            self.analyzer = analyzer
            self.processedDuration = 0
        }

        // The tap is installed without an explicit format so the engine always
        // uses the live hardware format. A stale format would raise an
        // uncatchable exception on the render thread after a route change.
        inputNode.installTap(
            onBus: 0,
            bufferSize: 1_024,
            format: nil
        ) { [weak self] buffer, _ in
            guard let self else { return }
            guard self.isAcceptingBuffers() else { return }
            guard let monoBuffer = self.copyToMono(buffer) else { return }
            let bufferSampleRate = monoBuffer.format.sampleRate

            // The block is queued while the state lock is held, so it can never
            // land in the queue after `stop()` drained it.
            self.stateLock.lock()
            if self.acceptsBuffers {
                self.analysisQueue.async { [weak self] in
                    guard let self else { return }

                    // A route change can alter the hardware format. Writing audio
                    // with a mismatched sample rate would corrupt the take.
                    guard abs(bufferSampleRate - expectedSampleRate) < 0.5 else {
                        self.deliver(error: .routeChanged)
                        return
                    }

                    let sampleDuration = Double(monoBuffer.frameLength) / bufferSampleRate
                    let timestamp = self.processedDuration
                    self.processedDuration += sampleDuration

                    self.recorder.append(buffer: monoBuffer, timestamp: timestamp)

                    guard let analyzer = self.analyzer else { return }
                    let sampleCount = Int(monoBuffer.frameLength)
                    let samples: [Float]
                    if let pointers = monoBuffer.floatChannelData, sampleCount > 0 {
                        samples = Array(UnsafeBufferPointer(start: pointers[0], count: sampleCount))
                    } else {
                        samples = []
                    }

                    guard !samples.isEmpty else { return }
                    let output = analyzer.process(samples: samples, timestamp: timestamp)

                    for event in output.events {
                        self.recorder.append(event: event)
                    }

                    self.deliver(events: output.events, frame: output.frame)
                }
            }
            self.stateLock.unlock()
        }

        engine.prepare()
        installSessionObservers()
        isPrepared = true
        setAcceptingBuffers(true)
        return inputFormat.sampleRate
    }

    func start() throws {
        if !isPrepared {
            _ = try prepare()
        }

        do {
            try engine.start()
            isStarted = true
        } catch {
            throw AudioAnalyzerError.engineStartFailed
        }
    }

    func pause() {
        guard isStarted else { return }
        engine.pause()
    }

    func resume() throws {
        guard isPrepared else {
            throw AudioAnalyzerError.engineStartFailed
        }
        if !engine.isRunning {
            try engine.start()
        }
        isStarted = true
    }

    /// Stops input, removes the tap, and waits until every queued sample and event
    /// has been written before the caller finalizes the session.
    func stop() {
        setAcceptingBuffers(false)

        if isPrepared {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
        }

        // Drain the queue so every captured sample reached the WAV writer.
        analysisQueue.sync { }
        isStarted = false
        isPrepared = false

        try? AVAudioSession.sharedInstance().setActive(
            false,
            options: .notifyOthersOnDeactivation
        )
    }

    func updateConfiguration(strainThreshold: Double, rushingSensitivity: Double) {
        let threshold = strainThreshold.clamped(to: 0.25...0.95)
        let sensitivity = rushingSensitivity.clamped(to: 0.05...0.60)

        // Coalesce slider ticks so the analysis queue is not flooded.
        guard threshold != lastConfiguredStrain || sensitivity != lastConfiguredRushing else {
            return
        }
        lastConfiguredStrain = threshold
        lastConfiguredRushing = sensitivity

        analysisQueue.async {
            self.analyzer?.strainThreshold = threshold
            self.analyzer?.rushingSensitivity = sensitivity
        }
    }

    func makeSummary() -> SessionMetrics {
        analysisQueue.sync {
            analyzer?.makeSummary() ?? .empty
        }
    }

    func finalizePause() -> [VocalEvent] {
        analysisQueue.sync {
            analyzer?.finalizePause() ?? []
        }
    }

    func reset() {
        stop()
        removeSessionObservers()
        analysisQueue.sync {
            analyzer = nil
            processedDuration = 0
        }
        lastConfiguredStrain = nil
        lastConfiguredRushing = nil
    }

    private var audioSessionCategoryOptions: AVAudioSession.CategoryOptions {
#if compiler(>=6.2)
        return [.defaultToSpeaker, .allowBluetoothHFP, .allowBluetoothA2DP]
#else
        return [.defaultToSpeaker, .allowBluetooth, .allowBluetoothA2DP]
#endif
    }

    private func installSessionObservers() {
        removeSessionObservers()
        let center = NotificationCenter.default
        notificationTokens = [
            center.addObserver(
                forName: AVAudioSession.routeChangeNotification,
                object: nil,
                queue: nil
            ) { [weak self] notification in
                guard let self else { return }
                guard self.isFatalRouteChange(notification) else { return }
                self.deliver(error: .routeChanged)
            },
            center.addObserver(
                forName: AVAudioSession.interruptionNotification,
                object: nil,
                queue: nil
            ) { [weak self] notification in
                guard let self else { return }
                guard let typeValue = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                      let type = AVAudioSession.InterruptionType(rawValue: typeValue),
                      type == .began else { return }
                self.deliver(error: .interrupted)
            }
        ]
    }

    /// Only route changes that can alter the capture format end a take. Benign
    /// notifications (a new device appearing, a category change made by another
    /// app) are ignored; the per-buffer sample-rate check is the real guard.
    private func isFatalRouteChange(_ notification: Notification) -> Bool {
        guard let reasonNumber = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? NSNumber else {
            return false
        }

        let reason = AVAudioSession.RouteChangeReason(rawValue: reasonNumber.uintValue)
        return reason == .oldDeviceUnavailable || reason == .routeConfigurationChange
    }

    private func removeSessionObservers() {
        let center = NotificationCenter.default
        notificationTokens.forEach { center.removeObserver($0) }
        notificationTokens.removeAll()
    }

    // MARK: - Delivery

    /// Delivers frames and events to the main actor. The controller keeps the
    /// live views in chronological order regardless of the delivery order.
    private func deliver(events: [VocalEvent], frame: AnalysisFrame) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            for event in events {
                self.onEvent?(event)
            }
            self.onFrame?(frame)
        }
    }

    private func deliver(error: AudioAnalyzerError) {
        Task { @MainActor [weak self] in
            self?.onError?(error)
        }
    }

    private func withHandlerLock<T>(_ body: () -> T) -> T {
        handlerLock.lock()
        defer { handlerLock.unlock() }
        return body()
    }

    private func isAcceptingBuffers() -> Bool {
        stateLock.lock()
        defer { stateLock.unlock() }
        return acceptsBuffers
    }

    private func setAcceptingBuffers(_ value: Bool) {
        stateLock.lock()
        acceptsBuffers = value
        stateLock.unlock()
    }

    // MARK: - PCM conversion

    private func copyToMono(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
        let frameCount = Int(buffer.frameLength)
        guard frameCount > 0,
              let format = AVAudioFormat(
                commonFormat: .pcmFormatFloat32,
                sampleRate: buffer.format.sampleRate,
                channels: 1,
                interleaved: false
              ) else {
            return nil
        }

        guard let output = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frameCount)),
              let destination = output.floatChannelData?[0] else {
            return nil
        }

        if let channels = buffer.floatChannelData {
            let channelCount = Int(buffer.format.channelCount)
            for frame in 0..<frameCount {
                var sum: Float = 0
                for channel in 0..<channelCount {
                    sum += channels[channel][frame]
                }
                destination[frame] = sum / Float(channelCount)
            }
        } else if let channels = buffer.int16ChannelData {
            let channelCount = Int(buffer.format.channelCount)
            for frame in 0..<frameCount {
                var sum: Float = 0
                for channel in 0..<channelCount {
                    sum += Float(channels[channel][frame]) / Float(Int16.max)
                }
                destination[frame] = sum / Float(channelCount)
            }
        } else if let channels = buffer.int32ChannelData {
            let channelCount = Int(buffer.format.channelCount)
            for frame in 0..<frameCount {
                var sum: Float = 0
                for channel in 0..<channelCount {
                    sum += Float(channels[channel][frame]) / Float(Int32.max)
                }
                destination[frame] = sum / Float(channelCount)
            }
        } else {
            // `mutableAudioBufferList` is available on every supported SDK, while
            // `audioBufferList` changed its type in the iOS 26 SDK.
            let buffers = buffer.mutableAudioBufferList
            guard let rawData = buffers[0].mData else { return nil }
            let channelCount = Int(buffer.format.channelCount)

            switch buffer.format.commonFormat {
            case .pcmFormatFloat32:
                let interleaved = rawData.assumingMemoryBound(to: Float.self)
                for frame in 0..<frameCount {
                    var sum: Float = 0
                    for channel in 0..<channelCount {
                        sum += interleaved[frame * channelCount + channel]
                    }
                    destination[frame] = sum / Float(channelCount)
                }
            case .pcmFormatInt16:
                let interleaved = rawData.assumingMemoryBound(to: Int16.self)
                for frame in 0..<frameCount {
                    var sum: Float = 0
                    for channel in 0..<channelCount {
                        sum += Float(interleaved[frame * channelCount + channel]) / Float(Int16.max)
                    }
                    destination[frame] = sum / Float(channelCount)
                }
            case .pcmFormatInt32:
                let interleaved = rawData.assumingMemoryBound(to: Int32.self)
                for frame in 0..<frameCount {
                    var sum: Float = 0
                    for channel in 0..<channelCount {
                        sum += Float(interleaved[frame * channelCount + channel]) / Float(Int32.max)
                    }
                    destination[frame] = sum / Float(channelCount)
                }
            default:
                return nil
            }
        }

        output.frameLength = AVAudioFrameCount(frameCount)
        return output
    }
}
