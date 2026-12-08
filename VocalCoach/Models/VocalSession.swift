import Foundation

/// A saved vocal take. The audio itself remains in the app's Documents directory.
struct VocalSession: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    let createdAt: Date
    var duration: TimeInterval
    let audioFileName: String
    var events: [VocalEvent]
    var metrics: SessionMetrics
    var waveform: [Float]

    init(
        id: UUID,
        name: String,
        createdAt: Date,
        duration: TimeInterval,
        audioFileName: String,
        events: [VocalEvent],
        metrics: SessionMetrics,
        waveform: [Float]
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.duration = duration
        self.audioFileName = audioFileName
        self.events = events.sorted { $0.timestamp < $1.timestamp }
        self.metrics = metrics
        self.waveform = waveform
    }

    var issueCount: Int {
        events.count
    }
}
