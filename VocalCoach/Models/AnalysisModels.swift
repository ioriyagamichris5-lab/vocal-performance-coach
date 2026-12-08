import Foundation

/// A single voiced pitch frame used by the live contour and its stability score.
struct PitchReading: Identifiable, Equatable {
    let id: UUID
    let timestamp: TimeInterval
    let frequency: Double
    let midi: Double
    let note: String
    let octave: Int
    let cents: Double
    let stability: Double
    let strain: Double
    let isVoiced: Bool

    init(
        id: UUID = UUID(),
        timestamp: TimeInterval,
        frequency: Double,
        midi: Double,
        note: String,
        octave: Int,
        cents: Double,
        stability: Double,
        strain: Double,
        isVoiced: Bool
    ) {
        self.id = id
        self.timestamp = timestamp
        self.frequency = frequency
        self.midi = midi
        self.note = note
        self.octave = octave
        self.cents = cents
        self.stability = stability
        self.strain = strain
        self.isVoiced = isVoiced
    }
}

/// Immutable output produced for each analysis frame.
struct AnalysisFrame: Equatable {
    let timestamp: TimeInterval
    let frequency: Double?
    let midi: Double?
    let note: String?
    let octave: Int?
    let cents: Double?
    let stability: Double
    let strain: Double
    let spectralTilt: Double
    let rmsDB: Double
    let syllableRate: Double
    let isVoiced: Bool
    let waveformLevel: Double
}

/// Stable, language-independent scorecard values persisted with a take.
struct SessionMetrics: Codable, Equatable {
    var pitchStability: Double
    var strainCount: Int
    var pacingConsistency: Double
    var averageBreathPause: Double
    var analyzedDuration: TimeInterval

    static let empty = SessionMetrics(
        pitchStability: 0,
        strainCount: 0,
        pacingConsistency: 0,
        averageBreathPause: 0,
        analyzedDuration: 0
    )
}

/// Coarse presentation grade derived from a numeric score.
enum PerformanceGrade: Equatable {
    case excellent
    case good
    case needsAttention
    case unavailable

    init(score: Double, hasData: Bool) {
        guard hasData else {
            self = .unavailable
            return
        }

        switch score {
        case 0.82...:
            self = .excellent
        case 0.62..<0.82:
            self = .good
        default:
            self = .needsAttention
        }
    }
}

/// The recording transport state shown by the live screen.
enum RecordingState: Equatable {
    case idle
    case recording
    case paused
}
