import Foundation

/// A generation contains both the permanent journal and its resumable shift.
public final class CabinetVault: @unchecked Sendable {
    public enum ReadState: Equatable, Sendable { case ready, recovered, waitingForAccess, unreadable, newerVersion }
    public var state: ReadState { Self.writer.sync { readState } }
    public let directory: URL
    private var primary: URL { directory.appendingPathComponent("cabinet.json") }
    private var backup: URL { directory.appendingPathComponent("cabinet.backup.json") }

    // Serialize across instances as well. A second window can detect a stale
    // snapshot before touching either on-disk generation.
    private static let writer = DispatchQueue(label: "games.lumenworks.journal", qos: .utility)
    private var readState: ReadState = .ready
    private var hasObservedPrimary = false
    private var observedPrimary: Snapshot?
    private var observedBackup: Snapshot?

    private struct Snapshot {
        var bytes: Data
        var profile: CabinetProfile
    }
    private enum Record {
        case valid(Snapshot), missing, corrupt, accessDenied, unreadable, future
    }
    private struct Envelope: Codable {
        var version: Int
        var payload: Data
        var checksum: UInt64
    }
    private struct Version: Decodable { var version: Int }
    private struct Legacy: Decodable {
        var bestRoom: Int, totalRuns: Int, totalKills: Int, totalPollen: Int
    }
    private enum Failure: Error { case future, corrupt, accessDenied, protectedData, staleSnapshot }

    public init(directory: URL) { self.directory = directory }

    private func digest(_ data: Data) -> UInt64 {
        data.reduce(0xcbf29ce484222325) { ($0 ^ UInt64($1)) &* 0x100000001b3 }
    }

    private func decode(_ data: Data) throws -> CabinetProfile {
        let decoder = JSONDecoder()
        switch try decoder.decode(Version.self, from: data).version {
        case 1:
            let old = try decoder.decode(Legacy.self, from: data)
            return CabinetProfile(bestRoom: old.bestRoom, totalRuns: old.totalRuns,
                                  totalKills: old.totalKills, totalPollen: old.totalPollen)
        case 2, 3, 4:
            let envelope = try decoder.decode(Envelope.self, from: data)
            guard digest(envelope.payload) == envelope.checksum else { throw Failure.corrupt }
            return try decoder.decode(CabinetProfile.self, from: envelope.payload)
        case let version where version > 4: throw Failure.future
        default: throw Failure.corrupt
        }
    }

    private func read(_ url: URL, cached: Snapshot?) -> Record {
        let data: Data
        do { data = try Data(contentsOf: url) }
        catch let error as NSError {
            if error.domain == NSCocoaErrorDomain,
               error.code == NSFileReadNoSuchFileError || error.code == NSFileNoSuchFileError {
                return .missing
            }
            if error.domain == NSCocoaErrorDomain && error.code == NSFileReadNoPermissionError {
                return .accessDenied
            }
            return .unreadable
        }
        if let cached, cached.bytes == data { return .valid(cached) }
        do { return .valid(Snapshot(bytes: data, profile: try decode(data))) }
        catch Failure.future { return .future }
        catch { return .corrupt }
    }

    public func load() -> CabinetProfile {
        Self.writer.sync {
            let first = read(primary, cached: observedPrimary)
            let second = read(backup, cached: observedBackup)
            hasObservedPrimary = true
            observedPrimary = nil
            observedBackup = nil
            var available = CabinetProfile()
            if case let .valid(snapshot) = second {
                observedBackup = snapshot
                available = snapshot.profile
            }
            if case let .valid(snapshot) = first {
                observedPrimary = snapshot
                available = snapshot.profile
            }
            switch (first, second) {
            case (.future, _), (_, .future): readState = .newerVersion
            case (.accessDenied, _), (_, .accessDenied), (.unreadable, _), (_, .unreadable):
                readState = .unreadable
            case (.valid, _), (.missing, .missing): readState = .ready
            case (_, .valid): readState = .recovered
            default: readState = .unreadable
            }
            if let receipt = available.pendingResult { available.finish(receipt) }
            return available
        }
    }

    public func save(_ profile: CabinetProfile) throws {
        try Self.writer.sync { try write(profile) }
    }

    /// Both the written receipt and the sealed journal recover the same award.
    /// A retry uses the run ID, including when an older window tries to bank it.
    public func record(_ result: ShiftResult, in profile: CabinetProfile) throws -> CabinetProfile {
        do { return try bank(result, in: profile) }
        catch Failure.staleSnapshot, Failure.protectedData {
            let current = load()
            guard state == .ready || state == .recovered else { throw Failure.protectedData }
            if current.recent.contains(where: { $0.id == result.id }) { return current }
            guard current.activeID == result.id else { throw Failure.staleSnapshot }
            return try bank(result, in: current)
        }
    }

    private func bank(_ result: ShiftResult, in profile: CabinetProfile) throws -> CabinetProfile {
        try Self.writer.sync {
            guard profile.activeID == result.id else { return profile }
            if var latest = (observedPrimary ?? observedBackup)?.profile {
                if let pending = latest.pendingResult { latest.finish(pending) }
                // Reload before returning an existing seal. Another writer
                // may have since spent its pollen or opened a later run.
                guard latest.activeID == result.id else { throw Failure.staleSnapshot }
            }
            var receipt = profile
            receipt.pendingResult = result
            try write(receipt)
            receipt.finish(result)
            // The first write already guarantees recovery. A later checkpoint
            // can seal that receipt if this second atomic replacement fails.
            try? write(receipt)
            return receipt
        }
    }

    /// Submit in gameplay order. A later synchronous save waits for all submitted writes.
    public func scheduleSave(_ profile: CabinetProfile, completion: @escaping @MainActor @Sendable (Error?) -> Void) {
        Self.writer.async { [self] in
            let failure: Error?
            do {
                try write(profile)
                failure = nil
            } catch {
                failure = error
            }
            Task { @MainActor in completion(failure) }
        }
    }

    private func write(_ profile: CabinetProfile) throws {
        guard readState != .newerVersion, readState != .unreadable else { throw Failure.protectedData }
        let first = read(primary, cached: observedPrimary)
        let second = read(backup, cached: observedBackup)
        // Recheck actual files even after a successful load. An upgrade, restore or
        // data-protection change could otherwise discard permanent progress.
        switch (first, second) {
        case (.future, _), (_, .future):
            readState = .newerVersion
            throw Failure.future
        case (.unreadable, _), (_, .unreadable), (.corrupt, .corrupt), (.corrupt, .missing), (.missing, .corrupt):
            readState = .unreadable
            throw Failure.protectedData
        case (.accessDenied, _), (_, .accessDenied):
            // A previously opened journal can resume after protected data becomes
            // readable. Keep its observed bytes for the normal stale-writer check.
            readState = hasObservedPrimary ? .waitingForAccess : .unreadable
            throw Failure.accessDenied
        case let (.valid(current), _) where hasObservedPrimary && observedPrimary?.bytes != current.bytes:
            throw Failure.staleSnapshot
        case let (.corrupt, .valid(current)), let (.missing, .valid(current)):
            // The backup now supplies the authoritative generation. Another
            // window may have advanced it since our last successful read.
            if hasObservedPrimary, observedBackup?.bytes != current.bytes { throw Failure.staleSnapshot }
        default: break
        }

        let payload = try JSONEncoder().encode(profile)
        let envelope = Envelope(version: 4, payload: payload, checksum: digest(payload))
        let latest = Snapshot(bytes: try JSONEncoder().encode(envelope), profile: profile)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        if case let .valid(previous) = first {
            try previous.bytes.write(to: backup, options: .atomic)
            observedBackup = previous
        } else if case .missing = second {
            try latest.bytes.write(to: backup, options: .atomic)
            observedBackup = latest
        }
        try latest.bytes.write(to: primary, options: .atomic)
        observedPrimary = latest
        hasObservedPrimary = true
        readState = .ready
    }
}
