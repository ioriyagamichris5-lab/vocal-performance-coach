import Foundation
import Observation

/// Persistent analysis thresholds. Values update immediately while a take is active.
@Observable
@MainActor
final class CoachingSettings {
    var strainThreshold: Double {
        didSet { defaults.set(strainThreshold, forKey: Keys.strainThreshold) }
    }

    var rushingSensitivity: Double {
        didSet { defaults.set(rushingSensitivity, forKey: Keys.rushingSensitivity) }
    }

    private let defaults: UserDefaults

    private enum Keys {
        static let strainThreshold = "strainThreshold"
        static let rushingSensitivity = "rushingSensitivity"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let storedThreshold = defaults.object(forKey: Keys.strainThreshold) as? Double
        let storedSensitivity = defaults.object(forKey: Keys.rushingSensitivity) as? Double
        strainThreshold = (storedThreshold ?? 0.65).clamped(to: 0.25...0.95)
        rushingSensitivity = (storedSensitivity ?? 0.18).clamped(to: 0.05...0.60)
    }
}

/// Coordinates the audio engine, recorder, local library, and observable UI state.
@Observable
@MainActor
final class CoachController {
    var recordingState: RecordingState = .idle
    var elapsed: TimeInterval = 0
    var frequency: Double?
    var note: String?
    var octave: Int?
    var cents: Double?
    var stability = 0.0
    var strain = 0.0
    var pace = 0.0
    var waveformLevel = 0.0
    var pitchReadings: [PitchReading] = []
    var liveEvents: [VocalEvent] = []
    var currentSession: VocalSession?
    var presentsReview = false
    var errorMessageKey: Strings.Key?
    var microphonePermissionDenied = false

    let settings: CoachingSettings
    let sessionStore: SessionStore

    private let analyzer: AudioAnalyzerEngine
    private let recorder: SessionRecorder
    private var pendingSessionName = ""
    private var hasStartedRecording = false

    init(
        settings: CoachingSettings? = nil,
        sessionStore: SessionStore? = nil
    ) {
        // The default arguments stay `nil` because the initializers of the
        // main-actor types are not callable from a nonisolated default value.
        self.settings = settings ?? CoachingSettings()
        self.sessionStore = sessionStore ?? SessionStore()

        let recorder = SessionRecorder()
        self.recorder = recorder
        self.analyzer = AudioAnalyzerEngine(recorder: recorder)

        analyzer.onFrame = { [weak self] frame in
            self?.apply(frame)
        }

        analyzer.onEvent = { [weak self] event in
            self?.appendLiveEvent(event)
        }

        analyzer.onError = { [weak self] error in
            self?.handleAudioError(error)
        }

        recorder.onError = { [weak self] in
            self?.errorMessageKey = .saveError
        }
    }

    var isRecording: Bool {
        recordingState == .recording
    }

    var isPaused: Bool {
        recordingState == .paused
    }

    func startRecording(defaultName: String) async {
        guard recordingState == .idle else { return }
        errorMessageKey = nil
        microphonePermissionDenied = false
        pendingSessionName = defaultName

        let granted = await AudioAnalyzerEngine.requestMicrophonePermission()
        guard granted else {
            microphonePermissionDenied = true
            errorMessageKey = .permissionDenied
            return
        }

        analyzer.updateConfiguration(
            strainThreshold: settings.strainThreshold,
            rushingSensitivity: settings.rushingSensitivity
        )

        do {
            let sampleRate = try analyzer.prepare()
            try recorder.begin(sessionID: UUID(), sampleRate: sampleRate)
            try analyzer.start()

            elapsed = 0
            frequency = nil
            note = nil
            octave = nil
            cents = nil
            stability = 0
            strain = 0
            pace = 0
            waveformLevel = 0
            pitchReadings.removeAll(keepingCapacity: true)
            liveEvents.removeAll(keepingCapacity: true)
            recordingState = .recording
            hasStartedRecording = true
        } catch {
            recorder.abort()
            analyzer.reset()
            recordingState = .idle
            errorMessageKey = .recordingError
        }
    }

    func pauseRecording() {
        guard recordingState == .recording else { return }
        analyzer.pause()
        recordingState = .paused
    }

    func resumeRecording() {
        guard recordingState == .paused else { return }
        do {
            try analyzer.resume()
            recordingState = .recording
        } catch {
            errorMessageKey = .audioEngineError
        }
    }

    func stopRecording() {
        guard recordingState != .idle, hasStartedRecording else { return }

        // Flip the state first so a late audio callback or a route-change
        // notification cannot restart or re-enter the teardown.
        recordingState = .idle
        hasStartedRecording = false

        analyzer.stop()
        for event in analyzer.finalizePause() {
            recorder.append(event: event)
        }
        let metrics = analyzer.makeSummary()

        do {
            let session = try recorder.finish(name: pendingSessionName, metrics: metrics)
            try sessionStore.save(session)
            currentSession = session
            presentsReview = true
        } catch {
            recorder.abort()
            errorMessageKey = .saveError
        }

        recorder.reset()
        analyzer.reset()
        elapsed = 0
        pitchReadings.removeAll(keepingCapacity: true)
    }

    func settingsChanged() {
        analyzer.updateConfiguration(
            strainThreshold: settings.strainThreshold,
            rushingSensitivity: settings.rushingSensitivity
        )
    }

    func clearError() {
        errorMessageKey = nil
        microphonePermissionDenied = false
    }

    private func handleAudioError(_ error: AudioAnalyzerError) {
        guard recordingState != .idle else { return }

        switch error {
        case .routeChanged:
            errorMessageKey = .audioRouteChanged
            stopRecording()
        case .interrupted:
            if recordingState == .recording {
                pauseRecording()
            }
            errorMessageKey = .audioInterrupted
        case .inputUnavailable, .sessionConfigurationFailed, .engineStartFailed:
            errorMessageKey = .audioEngineError
        }
    }

    /// Keeps the live observation list short so the coaching card stays readable.
    /// The list is kept in chronological order so the contour markers always line
    /// up with the pitch trace.
    private func appendLiveEvent(_ event: VocalEvent) {
        guard recordingState != .idle else { return }

        if let last = liveEvents.last, last.timestamp > event.timestamp {
            liveEvents.append(event)
            liveEvents.sort { $0.timestamp < $1.timestamp }
        } else {
            liveEvents.append(event)
        }

        if liveEvents.count > 50 {
            liveEvents.removeFirst(liveEvents.count - 50)
        }
    }

    private func apply(_ frame: AnalysisFrame) {
        guard recordingState != .idle else { return }

        // The clock never runs backwards, even if a frame is delivered late.
        elapsed = max(elapsed, frame.timestamp)
        frequency = frame.frequency
        note = frame.note
        octave = frame.octave
        cents = frame.cents
        stability = frame.stability
        strain = frame.strain
        pace = frame.syllableRate
        waveformLevel = frame.waveformLevel

        let reading = PitchReading(
            timestamp: frame.timestamp,
            frequency: frame.frequency ?? 0,
            midi: frame.midi ?? 0,
            note: frame.note ?? "",
            octave: frame.octave ?? 0,
            cents: frame.cents ?? 0,
            stability: frame.stability,
            strain: frame.strain,
            isVoiced: frame.isVoiced
        )

        // The contour is drawn in array order, so the readings are restored to
        // chronological order when a frame arrives late.
        if let last = pitchReadings.last, last.timestamp > reading.timestamp {
            pitchReadings.append(reading)
            pitchReadings.sort { $0.timestamp < $1.timestamp }
        } else {
            pitchReadings.append(reading)
        }

        let visibleStart = max(0, elapsed - 12)
        pitchReadings.removeAll { $0.timestamp < visibleStart }
    }
}
