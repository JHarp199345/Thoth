import CryptoKit
import Foundation

public struct DuplicateGroup: Codable, Identifiable, Sendable {
    public let id: UUID
    public let sha256: String
    public let byteCount: Int64
    public let paths: [String]

    public init(sha256: String, byteCount: Int64, paths: [String]) {
        self.id = UUID()
        self.sha256 = sha256
        self.byteCount = byteCount
        self.paths = paths.sorted()
    }
}

public struct DuplicateReport: Codable, Identifiable, Sendable {
    public let id: UUID
    public let createdAt: Date
    public let scannedFileCount: Int
    public let skippedFileCount: Int
    public let groups: [DuplicateGroup]

    public init(scannedFileCount: Int, skippedFileCount: Int, groups: [DuplicateGroup]) {
        self.id = UUID()
        self.createdAt = .now
        self.scannedFileCount = scannedFileCount
        self.skippedFileCount = skippedFileCount
        self.groups = groups
    }
}

public final class DuplicateFinder {
    public init() {}

    public func findExactDuplicates(in snapshot: InventorySnapshot) -> DuplicateReport {
        let eligible = snapshot.items.filter {
            $0.kind == .file && $0.safetyZone == .ordinary && ($0.byteCount ?? 0) > 0
        }
        let candidates = Dictionary(grouping: eligible, by: { $0.byteCount ?? 0 }).filter { $0.value.count > 1 }
        var hashes: [String: [(path: String, bytes: Int64)]] = [:]
        var scanned = 0
        var skipped = 0

        for (_, items) in candidates {
            for item in items {
                do {
                    let digest = try sha256(of: URL(fileURLWithPath: item.path))
                    hashes[digest, default: []].append((item.path, item.byteCount ?? 0))
                    scanned += 1
                } catch {
                    skipped += 1
                }
            }
        }

        let groups = hashes.compactMap { digest, entries -> DuplicateGroup? in
            guard entries.count > 1, let bytes = entries.first?.bytes else { return nil }
            return DuplicateGroup(sha256: digest, byteCount: bytes, paths: entries.map(\.path))
        }.sorted { $0.byteCount > $1.byteCount }
        return DuplicateReport(scannedFileCount: scanned, skippedFileCount: skipped, groups: groups)
    }

    private func sha256(of url: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var hasher = SHA256()
        while let chunk = try handle.read(upToCount: 1_048_576), !chunk.isEmpty {
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
