import Foundation

public enum SnapshotChangeKind: String, Codable, Sendable {
    case unchanged
    case added
    case moved
    case modified
    case missing
}

public struct SnapshotChange: Codable, Identifiable, Sendable {
    public let id: UUID
    public let kind: SnapshotChangeKind
    public let beforePath: String?
    public let afterPath: String?
    public let safetyZone: SafetyZone

    public init(kind: SnapshotChangeKind, beforePath: String?, afterPath: String?, safetyZone: SafetyZone) {
        self.id = UUID()
        self.kind = kind
        self.beforePath = beforePath
        self.afterPath = afterPath
        self.safetyZone = safetyZone
    }
}

public struct SnapshotComparisonReport: Codable, Identifiable, Sendable {
    public let id: UUID
    public let createdAt: Date
    public let beforeSnapshotID: UUID
    public let afterSnapshotID: UUID
    public let changes: [SnapshotChange]

    public init(before: InventorySnapshot, after: InventorySnapshot, changes: [SnapshotChange]) {
        self.id = UUID()
        self.createdAt = .now
        self.beforeSnapshotID = before.id
        self.afterSnapshotID = after.id
        self.changes = changes
    }

    public var counts: [SnapshotChangeKind: Int] {
        Dictionary(grouping: changes, by: \.kind).mapValues(\.count)
    }
}

public final class SnapshotComparator {
    public init() {}

    public func compare(before: InventorySnapshot, after: InventorySnapshot) -> SnapshotComparisonReport {
        let beforeByKey = Dictionary(grouping: before.items, by: key(for:))
        let afterByKey = Dictionary(grouping: after.items, by: key(for:))
        var changes: [SnapshotChange] = []
        var matchedBeforePaths = Set<String>()

        for (itemKey, afterItems) in afterByKey {
            for afterItem in afterItems {
                guard let candidates = beforeByKey[itemKey] else {
                    changes.append(SnapshotChange(kind: .added, beforePath: nil, afterPath: afterItem.path, safetyZone: afterItem.safetyZone))
                    continue
                }
                let beforeItem = candidates.first(where: { $0.path == afterItem.path && !matchedBeforePaths.contains($0.path) })
                    ?? candidates.first(where: { !matchedBeforePaths.contains($0.path) })
                guard let beforeItem else {
                    changes.append(SnapshotChange(kind: .added, beforePath: nil, afterPath: afterItem.path, safetyZone: afterItem.safetyZone))
                    continue
                }
                matchedBeforePaths.insert(beforeItem.path)
                if beforeItem.path != afterItem.path {
                    changes.append(SnapshotChange(kind: .moved, beforePath: beforeItem.path, afterPath: afterItem.path, safetyZone: afterItem.safetyZone))
                } else if beforeItem.modifiedAt != afterItem.modifiedAt || beforeItem.byteCount != afterItem.byteCount {
                    changes.append(SnapshotChange(kind: .modified, beforePath: beforeItem.path, afterPath: afterItem.path, safetyZone: afterItem.safetyZone))
                } else {
                    changes.append(SnapshotChange(kind: .unchanged, beforePath: beforeItem.path, afterPath: afterItem.path, safetyZone: afterItem.safetyZone))
                }
            }
        }

        for beforeItem in before.items where !matchedBeforePaths.contains(beforeItem.path) {
            changes.append(SnapshotChange(kind: .missing, beforePath: beforeItem.path, afterPath: nil, safetyZone: beforeItem.safetyZone))
        }
        return SnapshotComparisonReport(before: before, after: after, changes: changes)
    }

    private func key(for item: InventoryItem) -> String {
        if let identifier = item.fileIdentifier { return "id:\(identifier)" }
        return "path:\(item.path)"
    }
}
