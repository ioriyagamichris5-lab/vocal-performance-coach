import Foundation

/// Language-independent event keys. Raw values are persisted and must remain stable.
enum VocalEventType: String, Codable, CaseIterable, Identifiable {
    case pitchInstability = "pitch_instability"
    case highNoteStrain = "high_note_strain"
    case verseEndRushing = "verse_end_rushing"
    case shortBreathPause = "short_breath_pause"

    var id: String { rawValue }
}

/// One synchronized diagnostic marker in a recorded take.
struct VocalEvent: Identifiable, Codable, Equatable {
    let id: UUID
    let timestamp: TimeInterval
    let duration: TimeInterval
    let type: VocalEventType
    let severity: Double
    let metricValue: Double

    init(
        id: UUID = UUID(),
        timestamp: TimeInterval,
        duration: TimeInterval,
        type: VocalEventType,
        severity: Double,
        metricValue: Double
    ) {
        self.id = id
        self.timestamp = timestamp
        self.duration = duration
        self.type = type
        self.severity = severity.clamped(to: 0...1)
        self.metricValue = metricValue
    }
}

extension Double {
    func clamped(to range: ClosedRange<Double>) -> Double {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
