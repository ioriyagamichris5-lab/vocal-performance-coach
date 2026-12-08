import Foundation
import Observation

enum SessionStoreError: Error {
    case missingAudio
    case encodingFailed
}

/// Persists session metadata beside the raw WAV files in the app's Documents folder.
@Observable
@MainActor
final class SessionStore {
    private(set) var sessions: [VocalSession] = []
    private let fileManager = FileManager.default

    init() {
        loadSessions()
    }

    func save(_ session: VocalSession) throws {
        let directory = try recordingsDirectory()
        let metadataURL = directory.appendingPathComponent("\(session.id.uuidString).json")
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        let data = try encoder.encode(session)
        try data.write(to: metadataURL, options: .atomic)
        sessions.removeAll { $0.id == session.id }
        sessions.insert(session, at: 0)
        sessions.sort { $0.createdAt > $1.createdAt }
    }

    func rename(sessionID: UUID, to newName: String) throws {
        guard let index = sessions.firstIndex(where: { $0.id == sessionID }) else {
            throw SessionStoreError.missingAudio
        }

        let trimmedName = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        sessions[index].name = trimmedName
        try persistMetadata(sessions[index])
    }

    func delete(sessionID: UUID) throws {
        guard let session = sessions.first(where: { $0.id == sessionID }) else { return }
        let directory = try recordingsDirectory()
        let audioURL = directory.appendingPathComponent(session.audioFileName)
        let metadataURL = directory.appendingPathComponent("\(session.id.uuidString).json")

        if fileManager.fileExists(atPath: audioURL.path) {
            try fileManager.removeItem(at: audioURL)
        }
        if fileManager.fileExists(atPath: metadataURL.path) {
            try fileManager.removeItem(at: metadataURL)
        }

        sessions.removeAll { $0.id == sessionID }
    }

    func audioURL(for session: VocalSession) throws -> URL {
        let url = try recordingsDirectory().appendingPathComponent(session.audioFileName)
        guard fileManager.fileExists(atPath: url.path) else {
            throw SessionStoreError.missingAudio
        }
        return url
    }

    func reload() {
        loadSessions()
    }

    private func loadSessions() {
        guard let directory = try? recordingsDirectory() else {
            sessions = []
            return
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let metadataURLs = (try? fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ))?.filter { $0.pathExtension == "json" } ?? []

        sessions = metadataURLs.compactMap { url in
            guard let data = try? Data(contentsOf: url) else { return nil }
            return try? decoder.decode(VocalSession.self, from: data)
        }
        .sorted { $0.createdAt > $1.createdAt }
    }

    private func persistMetadata(_ session: VocalSession) throws {
        let directory = try recordingsDirectory()
        let metadataURL = directory.appendingPathComponent("\(session.id.uuidString).json")
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(session)
        try data.write(to: metadataURL, options: .atomic)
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
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }
}
