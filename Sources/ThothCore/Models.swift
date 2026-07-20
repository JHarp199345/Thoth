import Foundation

public enum ItemKind: String, Codable, Sendable {
    case file
    case directory
    case symbolicLink
    case other
}

public enum SafetyZone: String, Codable, Sendable {
    case ordinary
    case protectedSystem
    case applicationManaged
    case projectManaged
    case hiddenMetadata
}

public enum ProposalStatus: String, Codable, Sendable {
    case proposed
    case staged
    case approved
    case executed
    case rejected
    case ignored
}

public struct InventoryItem: Codable, Identifiable, Sendable {
    public let id: UUID
    public let path: String
    public let kind: ItemKind
    public let safetyZone: SafetyZone
    public let byteCount: Int64?
    public let createdAt: Date?
    public let modifiedAt: Date?
    public let fileIdentifier: String?
    public let projectMarkers: [String]

    public init(
        id: UUID = UUID(), path: String, kind: ItemKind, safetyZone: SafetyZone,
        byteCount: Int64?, createdAt: Date?, modifiedAt: Date?, fileIdentifier: String?,
        projectMarkers: [String]
    ) {
        self.id = id
        self.path = path
        self.kind = kind
        self.safetyZone = safetyZone
        self.byteCount = byteCount
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.fileIdentifier = fileIdentifier
        self.projectMarkers = projectMarkers
    }
}

public struct InventorySnapshot: Codable, Identifiable, Sendable {
    public let id: UUID
    public let createdAt: Date
    public let roots: [String]
    public let items: [InventoryItem]
    public let scannerVersion: String

    public init(id: UUID = UUID(), createdAt: Date = .now, roots: [String], items: [InventoryItem], scannerVersion: String = "0.1.0") {
        self.id = id
        self.createdAt = createdAt
        self.roots = roots
        self.items = items
        self.scannerVersion = scannerVersion
    }
}

public struct ReferenceFinding: Codable, Identifiable, Sendable {
    public let id: UUID
    public let path: String
    public let line: Int?
    public let kind: String
    public let confidence: String
    public let detail: String

    public init(path: String, line: Int? = nil, kind: String, confidence: String, detail: String) {
        self.id = UUID()
        self.path = path
        self.line = line
        self.kind = kind
        self.confidence = confidence
        self.detail = detail
    }
}

public struct MoveProposal: Codable, Identifiable, Sendable {
    public let id: UUID
    public let sourcePath: String
    public let destinationPath: String
    public let reason: String
    public let confidence: Int
    public var status: ProposalStatus
    public let referenceFindings: [ReferenceFinding]
    public let createdAt: Date

    public init(sourcePath: String, destinationPath: String, reason: String, confidence: Int, status: ProposalStatus = .proposed, referenceFindings: [ReferenceFinding] = []) {
        self.id = UUID()
        self.sourcePath = sourcePath
        self.destinationPath = destinationPath
        self.reason = reason
        self.confidence = confidence
        self.status = status
        self.referenceFindings = referenceFindings
        self.createdAt = .now
    }
}

public struct ChangeLedgerEntry: Codable, Identifiable, Sendable {
    public let id: UUID
    public let proposalID: UUID
    public let beforePath: String
    public let afterPath: String
    public let executedAt: Date
    public let verification: String

    public init(proposalID: UUID, beforePath: String, afterPath: String, verification: String) {
        self.id = UUID()
        self.proposalID = proposalID
        self.beforePath = beforePath
        self.afterPath = afterPath
        self.executedAt = .now
        self.verification = verification
    }
}
